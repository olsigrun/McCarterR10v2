/* ronald 12/4/2023*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   Procedure [dbo].[procTmkCopyTrademark] (
	@OldTmkId int,
	@NewCaseNumber varchar(25),
	@NewSubCase varchar(8)='',
	@CountryIds as TVP_RecId readonly,							-- list of countries to copy
	@CopyCaseInfo bit,
	@CopyRemarks bit,
	@CopyAssignments bit,
	@CopyGoods bit,
	@CopyImages bit,
	@CopyKeywords bit,
	@CopyDesCountries bit,
	@CopyProducts bit=0,
	@CopyLicenses bit=0,
	@CopyRelatedCases bit=0,
	@CopyOwners bit=0,
	@CreatedBy varchar(20),
	@Relationship char(1),
	@AddedRecords varchar(max) OUTPUT,							-- list of copied records
	@ExistingRecords varchar(max) OUTPUT,						-- list of records already existing (not copied)
	@NoCLRecords varchar(max) OUTPUT,								-- list of records with no country law (not copied)
	@AddedRecordTmkIds varchar(max) OUTPUT				
)  
AS BEGIN
	Set NoCount On

	Declare @CaseType varchar(3), @RespOffice varchar(15)					-- added for the scenario where case info is not selected 
	Declare @TrademarkName nvarchar(100)									-- this is a required field; when case info is not selected this field is still needs to copy over 
	Declare @IsClientMatterOn bit

	Select @CaseType = OptionValue From tblPubOptions Where OptionKey='TMS' and OptionSubkey='DefaultCopyCaseType'
	if @CaseType is null
	   Select @CaseType = CaseType, @RespOffice = RespOffice, @TrademarkName = TrademarkName  
			From tblTmkTrademark Where TmkId = @OldTmkId

    If Exists(Select 1 from tblPubOptions Where OptionKey='TMS' and OptionSubkey='IsClientMatterOn' And OptionValue in('yes','true','1'))
     Begin
	       Declare @ClientCode nvarchar(10)
		   Declare @Separator varchar(5)
		   Declare @MatterNumber nvarchar(14)

		   Select @ClientCode = Client From tblClient Where ClientID in(Select ClientID From tblTmkTrademark Where TmkId = @OldTmkId)
		   Select @Separator = OptionValue from tblPubOptions Where OptionKey='TMS' and OptionSubkey='ClientMatter_Divider'
		   --Select @MatterNumber = MatterNumber From tblTmkTrademark Where TmkId = @OldTmkId
		   Set @MatterNumber = SUBSTRING(@NewCaseNumber, (CHARINDEX(@Separator,@NewCaseNumber)) + 1, LEN(@NewCaseNumber))  
		   Set @NewCaseNumber = isnull(@ClientCode,'') + case when @ClientCode is not null then @Separator else '' end + isnull(@MatterNumber,'')
		   Set @IsClientMatterOn=1
     End

	Create Table #tmpTmk (
			TmkId int, 
			CaseNumber varchar(25), 
			Country varchar(10), 
			SubCase varchar(8), 
			CaseType varchar(3), 
			IsExists bit, 
			IsValidCLaw bit,
			SourceRespOffice varchar(15), 
			SourceTrademarkName nvarchar(100),
			SingleClassApplication bit,
			TmkClassId int
	)

	     -- dump copy candidate trademark records to tmp
		 Insert Into #tmpTmk ( TmkId, CaseNumber, Country, SubCase, CaseType, IsExists, IsValidCLaw, SourceRespOffice, SourceTrademarkName,SingleClassApplication,TmkClassId)
			Select 0, @NewCaseNumber, ctry.Country, @NewSubCase, @CaseType, 0, 0, @RespOffice, @TrademarkName,isnull(ctry.SingleClassApplication,0),0 
			From @CountryIds tmpCtry Inner Join tblTmkCountry ctry On tmpCtry.Id = ctry.CountryID

         --for single class trademark application
	     If @CopyGoods = 1 Begin
			Insert Into #tmpTmk (TmkId, CaseNumber, Country, SubCase, CaseType, IsExists, IsValidCLaw, SourceRespOffice, SourceTrademarkName,SingleClassApplication,TmkClassId)
			Select tmp.TmkId, CaseNumber, Country, SubCase, CaseType, IsExists, IsValidCLaw, SourceRespOffice, SourceTrademarkName,SingleClassApplication,tc.TmkClassId
			From #tmpTmk tmp Cross Join (Select TmkClassId From tblTmkTrademarkClass Where TmkId=@OldTmkId) tc
			Where tmp.SingleClassApplication=1
			
			Delete tmp From #tmpTmk tmp Where tmp.SingleClassApplication=1 and tmp.TmkClassId=0 And Exists(Select 1 From tblTmkTrademarkClass Where TmkId=@OldTmkId)

			Update t1 Set t1.SubCase=t2.SubCase From #tmpTmk t1 Inner Join
            (Select casenumber,country,SubCase + cast(Row_Number() Over (Partition By CaseNumber,Country,SubCase Order By TmkClassId) as varchar) as SubCase,TmkClassId from #tmpTmk Where TmkClassId > 0 ) t2
		    on t1.TmkClassId=t2.TmkClassId Where t1.TmkClassId > 0 

		 End


	-- set IsExist flag if case number/ctry/subcase existing, don't copy such cases (don't mess up existing records)
	Update t set TmkId = tmk.TmkId, IsExists = 1		
		From #tmpTmk t Inner Join tblTmkTrademark tmk 
			On t.CaseNumber = tmk.CaseNumber And t.Country = tmk.Country And IsNull(t.SubCase,'') = IsNull(tmk.SubCase, '')
		
	-- mark records that have matching country law entry, and append only those, to avoid ref integrity error when appending
	Update t set IsValidCLaw = 1 
		From #tmpTmk t Inner Join tblTmkCountryLaw claw
			On t.Country = claw.Country And t.CaseType = claw.CaseType -- And t.IsExists = 0

    If Not Exists(Select 1 From tblTmkTrademarkCopySetting Where UserName=@CreatedBy)
	  Insert Into tblTmkTrademarkCopySetting(FieldDesc,FieldName,[Copy],UserName)
	  Select FieldDesc,FieldName,[Copy],UserName From tblTmkTrademarkCopySetting Where (UserName is null or UserName='')

	BEGIN TRANSACTION
		-- COPY case info
		If @CopyCaseInfo = 1 or @Relationship='C' Begin		-- copy case info
			-- copy only those that have not been previously added and have matching country entry (to avoid ref integrity)
			Declare @Sql as varchar(max)
			Declare @ToFields as varchar(max)
			Declare @FromFields as varchar(max)
			Declare @UserName varchar(50)
			
			Set @UserName = ',' + '''' +  @CreatedBy + '''' 
			Set @ToFields = '';
			Select @ToFields = concat(@ToFields, ',[', f.FieldName,']') from tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName <> 'OwnerID' And UserName=@CreatedBy
			Set @FromFields = @ToFields;
			

			If @Relationship='C'
			Begin
			   --Set @FromFields = replace(@FromFields,'[AppNumber]','null')
			   --Set @FromFields = replace(@FromFields,'[FilDate]','null')
			   --Set @FromFields = replace(@FromFields,'[ParentAppNumber]','[AppNumber]')
			   --Set @FromFields = replace(@FromFields,'[ParentFilDate]','[FilDate]')

			   --only copy the parent info
			   Set @ToFields = ',[TrademarkName],[ParentAppNumber],[ParentFilDate]'
			   Set @FromFields = ',[TrademarkName],[AppNumber],[FilDate]'
			End

			IF @IsClientMatterOn=1
			Begin
			   Set @ToFields = @ToFields + ',[MatterNumber]' + case when @ToFields not like '%ClientId%' then ',[ClientId]' else '' end
			   --Set @FromFields = @FromFields + ',[MatterNumber]' + case when @FromFields not like '%ClientId%' then ',[ClientId]' else '' end
			   Set @FromFields = @FromFields + ','''+  @MatterNumber + '''' + case when @FromFields not like '%ClientId%' then ',[ClientId]' else '' end
			End

			Set @Sql = concat('Insert Into tblTmkTrademark(CaseNumber, Country, SubCase, CaseType, ParentTmkId',@ToFields,',CreatedBy,UpdatedBy,DateCreated,LastUpdate',') ',
								  'Select t.CaseNumber, t.Country, t.SubCase, t.CaseType,' + case when @Relationship='C' then 'tmk.TmkId' else 'tmk.ParentTmkId' end,
								  @FromFields, @UserName,@UserName, ',getdate()',',getdate()',
								  ' From  tblTmkTrademark tmk Cross Join #tmpTmk t Where tmk.TmkId = ',@OldTmkID,' and t.IsExists = 0 And t.IsValidCLaw <> 0')
			Exec(@Sql)
		End
		Else Begin	-- don't copy case info
			-- copy only those that have NOT been previously added and have matching country entry (to avoid ref integrity)
			Insert Into tblTmkTrademark ( CaseNumber, Country, SubCase, CaseType, ClientId, Remarks, CreatedBy, UpdatedBy, RespOffice, TrademarkName, MatterNumber)
				Select t.CaseNumber, t.Country, t.SubCase, t.CaseType, tmk.ClientId, 
							Case When @CopyRemarks = 1  then Remarks Else '' End, @CreatedBy, @CreatedBy, t.SourceRespOffice, tmk.TrademarkName, MatterNumber 
					From tblTmkTrademark tmk Cross Join #tmpTmk t
					Where tmk.TmkId = @OldTmkID and t.IsExists = 0 And t.IsValidCLaw <> 0
		End

		-- update tmkid of tmptable for related table copy & action gen
		Update t set TmkId = tmk.TmkId
			From #tmpTmk t Inner Join tblTmkTrademark tmk 
				On t.CaseNumber = tmk.CaseNumber And t.Country = tmk.Country And IsNull(t.SubCase,'') = IsNull(tmk.SubCase, '')			
				Where t.IsExists = 0

       If Exists(Select 1 From tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName = 'OwnerID' And UserName=@CreatedBy)
	   Begin
		   Insert Into tblTmkOwner (TmkID, OwnerID, OrderOfEntry, Remarks, CreatedBy, UpdatedBy)
		   Select t.TmkId, OwnerID, OrderOfEntry, Remarks, @CreatedBy, @CreatedBy
	   				From tblTmkOwner tmkOwner With (NoLock) cross join #tmpTmk t
	   				Where tmkOwner.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
	   End

		-- COPY assignment
		If @CopyAssignments = 1 Begin
			Insert Into tblTmkAssignmentHistory (TmkID, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, CreatedBy, UpdatedBy)
	    		Select t.TmkId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, @CreatedBy, @CreatedBy
	   			From tblTmkAssignmentHistory tmkAssign With (NoLock) cross join #tmpTmk t
	   			Where tmkAssign.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
		End

		If @CopyGoods = 1 Begin
			Insert Into tblTmkTrademarkClass (TmkID, ClassID, Goods, IsStandardGoods, FirstUseDate,FirstUseInCommerce,CreatedBy, UpdatedBy)
				SELECT  t.TmkId, ClassID, Goods, IsStandardGoods, FirstUseDate,FirstUseInCommerce, @CreatedBy, @CreatedBy
				FROM tblTmkTrademarkClass tmkclass cross join #tmpTmk t
				WHERE tmkclass.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0 and (t.TmkClassId=0 or t.TmkClassId=tmkclass.TmkClassId)
		END

		If @CopyImages = 1 Begin
		    Declare @FolderIds as TVP_RecId

			Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
			Output inserted.FolderId Into @FolderIds  
					Select f.Author,f.SystemType,f.DataKey,t.TmkId,f.FolderName,f.ParentFolderId,f.Remarks,f.IsPrivate,f.ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
					From tblDocFolder f cross join #tmpTmk t
				WHERE t.IsExists = 0 And t.TmkId <> 0
					and f.SystemType='T' and f.DataKey='TmkId' and f.DataKeyValue=@OldTmkID
					and not exists(select 1 from tblDocFolder df where df.SystemType='T' and df.DataKey='TmkId' and df.DataKeyValue=t.TmkId)

			Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy,IsPrintOnReport)
			Select 	tmp.Id,d.Author,d.DocName,d.DocTypeId,d.DocUrl,d.FileId,d.Remarks,d.IsPrivate,@CreatedBy,getdate(),getdate(),@CreatedBy,d.LockedBy,d.IsPrintOnReport From tblDocDocument d
			cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
			Where FolderId in(Select FolderId From tblDocFolder Where SystemType='T' and DataKey='TmkId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and DataKeyValue=@OldTmkID)
		END

		If @CopyKeywords = 1 Begin
			Insert Into tblTmkKeyword (TmkID, Keyword, CreatedBy, UpdatedBy)
				SELECT t.TmkId, Keyword, @CreatedBy, @CreatedBy
				FROM tblTmkKeyword tmkKWord cross join #tmpTmk t
				WHERE tmkKWord.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
		END

		If @CopyDesCountries = 1 Begin
			-- add only designated countries to new trademarks that have same country/casetype as the original
			-- this restriction will prevent rejects due to ref integrity violation
			Insert Into tblTmkDesignatedCountry (TmkID, DesCountry, DesCaseType, GenCaseNumber, GenSubCase, CreatedBy, UpdatedBy)
				Select t.TmkId, DesCountry, DesCaseType, t.CaseNumber, t.SubCase, @CreatedBy, @CreatedBy
				From #tmpTmk t Inner Join tblTmkTrademark tmk On t.Country = tmk.Country And t.CaseType = tmk.CaseType
						Inner Join tblTmkDesignatedCountry desctry on tmk.TmkId = desctry.TmkId
				Where tmk.TmkId = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0 
			
		END

		If @CopyProducts=1
	    Begin
		  Insert Into tblTmkProduct(TmkId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
		  Select t.TmkId, prod.ProductId, prod.OrderOfEntry,@CreatedBy,@CreatedBy,getdate(),getdate()
		  From tblTmkProduct prod  cross join #tmpTmk t
				WHERE prod.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
	    End

		If @CopyLicenses=1
	    Begin
		   Insert Into tblTmkLicensee (TmkId, Licensee,Licensor,LicenseNo,LicenseStart,LicenseExpire,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	       Select t.TmkId, licensee.Licensee,licensee.Licensor,licensee.LicenseNo,licensee.LicenseStart,licensee.LicenseExpire,licensee.Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()
	       From tblTmkLicensee licensee cross join #tmpTmk t
				WHERE licensee.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
	    END

		If @CopyRelatedCases=1
		Begin
		   Insert Into tblTmkRelatedTrademark(TmkId,RelatedTmkId,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
		   Select t.TmkId, related.RelatedTmkId,@CreatedBy,@CreatedBy,getdate(),getdate()
	       From tblTmkRelatedTrademark related cross join #tmpTmk t
				WHERE related.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
		End

		If @CopyOwners=1 and not Exists(Select 1 From tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName = 'OwnerID' And UserName=@CreatedBy)
	    Begin		
		Insert Into tblTmkOwner ( TmkId, OwnerID, OrderOfEntry, [Percentage], CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select t.TmkId, owr.OwnerID, owr.OrderOfEntry, owr.[Percentage],@CreatedBy,@CreatedBy,getdate(),getdate()
	       From tblTmkOwner owr cross join #tmpTmk t
				WHERE owr.TmkID = @OldTmkID And t.IsExists = 0 And t.TmkId <> 0
	    END

	COMMIT TRANSACTION

	-- generate country law actions & update NextRenewalDate 
	If Exists(select * from #tmpTmk t Where t.TmkId <> 0) Begin
		Declare @TmkIds as TVP_TmkActGen;
		Insert Into @TmkIds (TmkId)
			Select tmp.TmkId From #tmpTmk tmp Where tmp.TmkId <> 0
		
		Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'Copy', @CreatedBy = @CreatedBy

		-- update next renewal date
		Declare @tmpRen table (TmkId int, RenDate datetime )
		Insert Into @tmpRen ( TmkId, RenDate )
			Select act.TmkId, MIN(due.DueDate) AS RenDate
				From #tmpTmk t Inner Join tblTmkActionDue AS act On t.TmkId = act.TmkId 
						Inner Join tblTmkDueDate AS due ON act.ActId = due.ActId
				Where (t.TmkId <> 0) And (act.ActionType = 'Renewal') AND (due.ActionDue LIKE '%Renewal') AND (due.DateTaken IS NULL)
				Group By act.TmkId
		Update tmk Set tmk.NextRenewalDate = t.RenDate
				From tblTmkTrademark tmk Inner Join @tmpRen t On tmk.TmkId = t.TmkId
	End
		
	-- summarize	
	Set @AddedRecords = ''; Set @ExistingRecords = ''; Set @NoCLRecords = ''; Set @AddedRecordTmkIds='';

	Select @AddedRecords = @AddedRecords + '; ' + CaseNumber + '/' + Country + case IsNull(SubCase, '') When '' Then '' Else '-' + [SubCase] End
							From #tmpTmk t Where t.TmkId <> 0 And t.IsExists = 0
	Select @AddedRecordTmkIds = @AddedRecordTmkIds + ';' + Cast(t.TmkId as varchar) From #tmpTmk t Where  t.TmkId<> 0 And t.IsExists = 0
							

	Select @ExistingRecords = @ExistingRecords + '; ' + CaseNumber + '/' + Country + case IsNull(SubCase, '') When '' Then '' Else '-' + [SubCase] End
							From #tmpTmk t Where t.IsExists <> 0

	Select @NoCLRecords = @NoCLRecords + '; ' + CaseNumber + '/' + Country + case IsNull(SubCase, '') When '' Then '' Else '-' + [SubCase] End
							From #tmpTmk t Where t.IsExists =  0 And t.IsValidCLaw = 0 

	If @AddedRecords > '' Set @AddedRecords = Substring(@AddedRecords, 3, len(@AddedRecords)-2)
	If @ExistingRecords > '' Set @ExistingRecords = Substring(@ExistingRecords, 3, len(@ExistingRecords)-2)
	If @NoCLRecords > '' Set @NoCLRecords = Substring(@NoCLRecords, 3, len(@NoCLRecords)-2)
	If @AddedRecordTmkIds > '' Set @AddedRecordTmkIds = Substring(@AddedRecordTmkIds, 2, len(@AddedRecordTmkIds)-1)

END
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[procPL_SaveUS_IFWV2]
  @PLAppId int,
  @FileName varchar(255),
  @ImageFileWrapper as TVP_RTSPAIRImageFileWrapper readonly
  
as
Begin

  Set NoCount On;

  if @FileName is null or @FileName = ''
     return;

  Update t1 Set t1.FileName=@FileName from tblPLSearchUSIFW t1 Inner Join @ImageFileWrapper t2 On t1.MailRoomDate=t2.MailRoomDate
    and t1.Description=t2.DocumentDescription Where t1.PLAppId=@PLAppID and	t1.HasDocument=1 And (t1.Filename is null or t1.FileName='')
  
  Update t1 Set t1.RecDownloaded=1 From tblPLSearchOutgoingCorrespondenceList t1 Inner Join tblPLSearchUSIFW t2 on t1.PLAppId=t2.PLAppId
  And t1.DescriptionText=t2.Description and t1.OfficialDate=t2.MailRoomDate Where t1.PlAppId=@PLAppId and t2.FileName > ''
  and datediff(day,listdownloaddate,getdate()) > 3 --ifws are added first in USPTO but transaction history is delayed 

 If @@RowCount=0
     return;

  Declare @FileId int
  Select @FileId = Cast(Substring(@Filename,1,Charindex('.',@FileName)-1) as int)

  -- auto add image 
  if exists(Select 1 From tblPubOptions Where OptionKey='RTS' and OptionSubKey='AutoCreateImageLink' And OptionValue in('yes','true','1'))   
  and not exists(Select 1 From tblPubOptions Where OptionKey='General' and OptionSubKey='IsSharePointIntegrationOn' And OptionValue in('yes','true','1'))   
  Begin
      Declare @UserId varchar(20)
	  Set @UserId='PO'  

	  -- compute remarks
	  Declare cur_DocDetail cursor forward_only for 
	  Select [Description],  MailRoomDate
	  From tblPLSearchUSIFW t1 
	  Where PLAppId = @PLAppId and HasDocument = 1 and [Filename] = @FileName
	  Order by MailRoomDate
	
	  Declare @Remarks varchar(5000), @counter tinyint
	  Set @Remarks = ''
	  Set @counter = 1
	  Declare @description varchar(255),  @MailRoomDate smalldatetime

	  Open cur_DocDetail
	  Fetch next from cur_DocDetail into @Description, @Mailroomdate
	  While (@@fetch_status = 0)
	  Begin
		Set @Remarks = @Remarks + char(10) + char(10) + convert(varchar(2), @counter) + '. ' + @Description + ' (' + convert(varchar(25), @Mailroomdate, 106) + ')'
		Set @counter = @counter + 1
		Fetch next from cur_DocDetail into @Description, @Mailroomdate
	  End
	  Close cur_DocDetail
	  Deallocate cur_DocDetail

	  
		Declare @FolderId int
		Declare @AppId int
		Declare @CreatedBy varchar(20)
		Declare @DocName varchar(500)
		Declare @DocTypeID int

		Select @AppID = PMSAppId From tblPLSearch Where PLAppId=@PLAppId
		Set @CreatedBy='PO';
		Set @DocName='IFW as of ' + convert(varchar(25), getdate(), 106) + ' - ' + convert(varchar(25), getdate(), 108);
		Select @DocTypeID = DocTypeId from tblDocType Where DocTypeName='File'
		Set @DocTypeID = isnull(@DocTypeID,0)
		Set @Remarks = 'Uploaded by Real-Time Patent System on ' + convert(varchar(25), getdate(), 106)  + ' containing: ' + @Remarks;

		Select @FolderId = FolderId From tblDocFolder Where SystemType='P' and DataKey='AppId' and DataKeyValue=@AppId And FolderName='IFW'
		If isnull(@FolderID,0) = 0
		Begin
			Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
					Values(@CreatedBy,'P','AppId',@AppID,'IFW',0,0,'CA',@CreatedBy,getdate(),getdate(),@CreatedBy)
			Set @FolderId=scope_identity()
		End
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,FileId,Remarks,IsPrivate,CreatedBy,DateCreated,LastUpdate,UpdatedBy,IsPrintOnReport)
 			Values(@FolderId,@CreatedBy,@DocName,@DocTypeID,@FileId,@Remarks,0,@CreatedBy,getdate(),getdate(),@CreatedBy,0)

   End
End
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
                       
ALTER PROCEDURE [dbo].[procTL_SaveImage]
  @TLTmkId int,
  @FileName varchar(255)
  
as
Begin

  Set NoCount On;

  Declare @FileId int
  Set @FileId = Cast(Substring(@Filename,1,Charindex('.',@FileName)-1) as int)

  Declare @FileExtension varchar(5)
  Set  @FileExtension= Substring(@FileName, Charindex('.',@FileName)+1,3) 

  Declare @ThumbnailFileName varchar(255)
  Set @ThumbnailFileName = cast(@FileId as varchar) + '_thumb' + '.' + @FileExtension

  Declare @UserFileName varchar(255)
  Declare @TrademarkName varchar(100)
  Select @TrademarkName=TrademarkName from tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
  if @TrademarkName is not null and @TrademarkName > ''
  Begin
	 Set @UserFileName =  @TrademarkName + '.' + @FileExtension
  End

  Delete From tblTLSearchImage Where TLTmkId=@TLTmkId
  Insert into tblTLSearchImage(TLTmkId,OrderOfEntry,OrigFileName,FileId,LastWebUpdate)
  Values(@TLTmkId,1,@FileName,@FileId,getdate())

  -- auto add image 
  if exists(Select 1 From tblPubOptions Where OptionKey='TL' and OptionSubKey='AutoCreateImageLink' And OptionValue in('yes','true','1'))   
  and not exists(Select 1 From tblPubOptions Where OptionKey='General' and OptionSubKey='IsSharePointIntegrationOn' And OptionValue in('yes','true','1'))   
  Begin

	  Declare @FolderId int
	  Declare @TmkId int
	  Declare @CreatedBy varchar(20)
	  Declare @DocName varchar(500)
	  Declare @DocTypeID int
	  Declare @Remarks varchar(max)
	  Declare @IsDefault bit

	  Select @TmkID = TMSTmkId From tblTLSearch Where TLTmkID=@TLTmkID
	  Set @DocName='Image from PTO'
	  Set @CreatedBy='PO'  

	  Select @DocTypeID = DocTypeId from tblDocType Where DocTypeName='Image'
	  Set @DocTypeID = isnull(@DocTypeID,0)
	  Set @Remarks = 'Uploaded by Trademark Links on ' + convert(varchar(25), getdate(), 106)
	  Set @IsDefault=0

	  Select @FolderId = FolderId From tblDocFolder Where SystemType='T' and DataKey='TmkId' and DataKeyValue=@TmkId And FolderName='Documents'
	  If isnull(@FolderID,0) = 0
	  Begin
	     Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,IsPrivate,IsFixed,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		            Values(@CreatedBy,'T','TmkId',@TmkId,'Documents',0,0,1,'Tmk',@CreatedBy,getdate(),getdate(),@CreatedBy)
         Set @FolderId=scope_identity()
	  End
	  If not exists(Select 1 From tblDocDocument Where FolderId=@FolderId and IsDefault=1)
	     Set @IsDefault=1

	  Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,FileId,Remarks,IsPrivate,IsDefault,CreatedBy,DateCreated,LastUpdate,UpdatedBy,IsPrintOnReport)
 		   Values(@FolderId,@CreatedBy,@DocName,@DocTypeID,@FileId,@Remarks,0,@IsDefault, @CreatedBy,getdate(),getdate(),@CreatedBy,0)

  End


End
go


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocName' AND Object_ID = Object_ID(N'dbo.tblPLSearchUSIFW'))
BEGIN
    ALTER TABLE tblPLSearchUSIFW
	ADD  DocName varchar(255)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocName' AND Object_ID = Object_ID(N'dbo.tblTLSearchDocuments'))
BEGIN
    ALTER TABLE tblTLSearchDocuments
	ADD  DocName varchar(255)
END
go

/* ronald 12/4/2023 end*/

/* ronald 12/7/2023*/

ALTER PROCEDURE [dbo].[procPLPTO_USIFW]
	@PLAppId int
AS
	Set Nocount On
	Select ifw.PLAppID, 
		ifw.OrderOfEntry, 
		ifw.MailRoomDate, 
		ifw.[Description], 
		ifw.NoPages, 
		IsNull(ifw.PageStart, 0) as PageStart,
		IsNull(ifw.HasDocument, 0) as HasDocument,
		ifw.[Filename],ifw.[DocName],
		s.PMSCaseNumber as CaseNumber,s.PMSCountry as Country,s.PMSSubCase as SubCase
	From tblPLSearchUSIFW ifw Inner Join tblPLSearch s on s.PLAppId=ifw.PLAppId	Where @PLAppID=0 OR ifw.PLAppID = @PLAppID Order By ifw.OrderOfEntry
go


ALTER PROCEDURE [dbo].[procTLPTO_Docs]
	@TLTmkId int
AS

	set nocount on
	
	SELECT d.[TLTmkID]
      ,d.[MailDate]
      ,d.[Description]
      ,d.[Target]
      ,IsNull(d.[FileName],'') as FileName
	  ,d.[DocName]
	  ,s.TMSCaseNumber as CaseNumber,s.TMSCountry as Country,s.TMSSubCase as SubCase
  FROM tblTLSearchDocuments d  Inner Join tblTLSearch s on s.TLTmkId=d.TLTmkId
  WHERE d.TLTmkID=@TLTmkID
  Order by MailDate desc
go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
   @InvId int=0,
   @CopyIDS bit=1,
   @Ids as TVP_AppInvId readonly,
   
   @CreatedBy nvarchar(20)
)
As	
Begin
    Declare @Priorities as Table(InvId int,Country varchar(5),AppNumber nvarchar(20),FilDate datetime2(7))
	Declare @Tmp as Table(AppId int,RelatedAppId int, RelatedCaseNumber varchar(25), RelatedCountry varchar(5),RelatedSubCase nvarchar(8), 
	       RelatedPatNumber nvarchar(20),RelatedPubNumber nvarchar(20),RelatedActiveSwitch bit, ActiveSwitch bit,RelatedCaseType varchar(3),CaseType varchar(3),Country varchar(5),
		   ApplicationStatus nvarchar(15))

    Declare @CurrentDate datetime,@BaseDate datetime
	Declare @ActionRemarks as nvarchar(1000)
	Declare @IDSRemarks as nvarchar(1000)

	Set @ActionRemarks = 'This action was auto-added as a result of family record creation - {CaseNumber} {Country} {Subcase}'
	Set @IDSRemarks = 'This reference was auto-added as a result of family record creation'

	Set @CurrentDate = getdate()
	Set @BaseDate = Cast(@CurrentDate AS Date) 

    --add newly added family member to existing records (based on casenumber or family number)
	If (@InvId=0)
	Begin
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus 
		from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
		Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber,ca2.PubNumber, ca2.CaseType, i2.FamilyNumber, i2.CaseNumber,rst.ActiveSwitch From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
		    Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
			Inner Join  @Ids i3 on i3.AppId=ca2.AppId and i3.InvId=ca2.InvId
			Where (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> f.AppId
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
		
		Insert Into @Priorities(InvId,Country,AppNumber,FilDate)
        Select  InvId,Country,AppNumber,FilDate From tblPatPriority Where InvID In(Select InvId From @Ids)

    End
	Else
	Begin
	   Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
       Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus   
	          from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
			  Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
         Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.PubNumber,ca2.CaseType,i2.FamilyNumber, i2.CaseNumber,rst.ActiveSwitch From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
		   Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
	       Where (ca2.InvId=@InvId) And (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> f.AppId
        And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
        And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)

		Insert Into @Priorities(InvId,Country,AppNumber,FilDate)
        Select  InvId,Country,AppNumber,FilDate From tblPatPriority Where InvID=@InvId
    End

    Declare @Continue bit=1
    While (@Continue=1)
    Begin
      Insert Into @Priorities(InvId,Country,AppNumber,FilDate) 
	  Select p2.InvId,p2.Country,p2.AppNumber,p2.FilDate  From tblPatPriority p2
		  Inner Join 
	      (Select p1.InvId From tblPatPriority p1 
		  Inner Join @Priorities prio On p1.Country=prio.Country and p1.AppNumber=prio.AppNumber 
		  Where  (p1.FilDate=prio.FilDate or (p1.FilDate is null and prio.FilDate is null)) and 
		  not exists(Select 1 From @Priorities prio2 Where prio2.InvId=p1.InvId)) c2
		  On p2.InvId=c2.InvId 

       If @@ROWCOUNT=0
	    Set @Continue=0
     End

	--add newly added family member to existing records (based on priority)
	If (@InvId=0)
		Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus   
		from tblPatCountryApplication ca Inner Join tblPatInvention i on i.invid=ca.InvId
		Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.PubNumber,ca2.CaseType,ca2.CaseNumber,rst.ActiveSwitch From @Priorities i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId
				 Inner Join  @Ids i3 on i3.AppId=ca2.AppId and i3.InvId=ca2.InvId
				 Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
			Where  exists(Select 1 From @Priorities p Where p.InvId=i.InvId)) f Where ca.AppId <> f.AppId
				 And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
				 And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
 				 And Not Exists(Select 1 From tblPatAppRelatedCases rc3 Where  rc3.AppId=ca.AppId and rc3.RelatedAppId=f.AppId)

	Else
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus   
		from tblPatCountryApplication ca Inner Join tblPatInvention i on i.invid=ca.InvId
		Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.PubNumber,ca2.CaseType,ca2.CaseNumber,rst.ActiveSwitch From @Priorities i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId
		    Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
			Where ca2.InvId=@InvId
			And exists(Select 1 From @Priorities p Where p.InvId=i.InvId)) f Where ca.AppId <> f.AppId
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc3 Where  rc3.AppId=ca.AppId and rc3.RelatedAppId=f.AppId)

	Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	Select Distinct AppId, RelatedAppId, RelatedCaseNumber, RelatedCountry, RelatedSubcase, RelatedPatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() From @Tmp
	
	If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1')) 
	Begin
		Select * Into #tmp From @Tmp Where Country='US' and RelatedCountry='US' and CaseType <> 'PRO' and RelatedCaseType <> 'PRO' And ActiveSwitch=1 and RelatedActiveSwitch=1 and ApplicationStatus not in('Issued','Granted')
		If Exists(Select 1 From #Tmp )
		Begin
		   --US Related Case workflow 
		   Select Distinct t1.AppId,wf.ActionTypeID, wf.ActionType  Into #tmp2
		   From #tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId Inner Join tblPatInvention inv on ca.InvId=inv.InvId
		   Cross Apply(Select t3.ActionTypeID, t3.ActionType from tblPatWorkflow t1 Inner Join tblPatWorkflowAction t2 on t1.WrkId=t2.WrkId Inner join tblPatActionType t3 on t2.ActionValueId=t3.ActionTypeID
			Where t2.ActionTypeid=1 And t1.TriggerTypeId=8 and t1.ActiveSwitch=1 and 
			(t1.ClientFilter is null or t1.ClientFilter='' or t1.ClientFilter like '|' + cast(inv.ClientId as varchar) + '|') and
			(t1.AttorneyFilter is null or t1.AttorneyFilter='' or t1.AttorneyFilter like '|' + cast(inv.Attorney1ID as varchar) + '|'
  			   or t1.AttorneyFilter like '|' + cast(inv.Attorney2ID as varchar) + '|' or t1.AttorneyFilter like '|' + cast(inv.Attorney3ID as varchar) + '|'
			   or t1.AttorneyFilter like '|' + cast(inv.Attorney4ID as varchar) + '|' or t1.AttorneyFilter like '|' + cast(inv.Attorney5ID as varchar) + '|')  and
	 		(t1.CountryFilter is null or t1.CountryFilter='' or t1.CountryFilter like '|' + ca.Country + '|') and
			(t1.CaseTypeFilter is null or t1.CaseTypeFilter='' or t1.CaseTypeFilter like '|' + ca.CaseType + '|') and
			(t1.RespOfficeFilter is null or t1.RespOfficeFilter='' or t1.RespOfficeFilter like '|' + ca.RespOffice + '|') 
			) wf

			Declare @ActIds as TVP_RecId
            Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks) Output inserted.ActId Into @ActIds          
            Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,tmp.ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
			replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp2.RelatedCaseNumber),'{Country}',tmp2.RelatedCountry),'{SubCase}',tmp2.RelatedSubCase)
	        From #tmp2 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			Cross Apply(Select Top 1 RelatedCaseNumber,RelatedCountry,RelatedSubCase From #tmp Where #tmp.AppId=tmp.AppId) tmp2
			Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=tmp.ActionType and hdr.BaseDate=@BaseDate) 
	
	        IF @@RowCount > 0
			Begin
			   Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
				Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
				p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From @ActIds hdr
				Inner Join  #tmp2 tmp on tmp.AppId=hdr.Id 
				Cross apply (Select * From tblPatActionParameter ap Where ap.ActionTypeId=tmp.ActionTypeId) p
			End
				
		End
	End

    If @CopyIDS=1 and Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSMassCopyOn' And OptionValue in ('yes','true','1')) 
    Begin
          Select t1.AppId, rc.RelatedAppId, related.CaseNumber, related.Country,related.SubCase,'Cited' as MatchTypeUsed,related.PatNumber, related.IssDate,
		  related.PubNumber, related.PubDate,invtr.Inventor Into #tmp3 From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId 
		  Inner Join tblPatCountryApplication related on related.AppId=rc.RelatedAppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus Inner Join 
		  tblPatApplicationStatus st2 on st2.ApplicationStatus=related.ApplicationStatus
		  Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=related.AppId Order By invtrApp.OrderOfEntry) invtr
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted')
		  and related.Country='US' and related.CaseType <> 'PRO' and st2.ActiveSwitch=1 and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedAppId=rc.RelatedAppId)
         
		  Insert Into #tmp3(AppId,RelatedAppId,CaseNumber,Country, SubCase,MatchTypeUsed,PatNumber)
          Select t1.AppId, rc.RelatedAppId, rc.RelatedCaseNumber, rc.RelatedCountry,rc.RelatedSubCase,'Cited' as MatchTypeUsed,rc.RelatedPatNumber
		  From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus 
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted') and (rc.RelatedAppId is null or rc.RelatedAppId=0)
		  and rc.RelatedCountry='US' and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedCountry=rc.RelatedCountry and ids.RelatedPatNumber=rc.RelatedPatNumber)

		  If Exists(Select 1 From #tmp3)
		  Begin
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select Distinct AppId, RelatedAppId, CaseNumber, Country,SubCase,MatchTypeUsed, PatNumber,IssDate,PubNumber, PubDate,Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3
			
			--other side
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select Distinct tmp.RelatedAppId, ca.AppId, ca.CaseNumber, ca.Country,ca.SubCase,MatchTypeUsed, ca.PatNumber,ca.IssDate,ca.PubNumber, ca.PubDate,invtr.Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
				 Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=tmp.RelatedAppId Order By invtrApp.OrderOfEntry) invtr

		     --in case no File IDS action was added above (workflow)
		     If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1'))  
		     Begin
				Declare @ActionType varchar(60)
				Select @ActionType = OptionValue from tblpuboptions where OptionKey='PMS' and OptionSubkey='IDSCopyActionToGenerate'
				If @ActionType is null or @ActionType=''
				  Set @ActionType = 'File IDS'

                Declare @ActIds2 as TVP_RecId
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks) Output inserted.ActId Into @ActIds2          
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From @ActIds2 hdr
					Inner Join  #tmp3 tmp on tmp.AppId=hdr.Id 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p

                --other side
				Declare @ActIds3 as TVP_RecId
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks) Output inserted.ActId Into @ActIds3          
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.RelatedAppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From @ActIds3 hdr
					Inner Join  #tmp3 tmp on tmp.RelatedAppId=hdr.Id --and hdr.ActionType=@ActionType And hdr.BaseDate=@BaseDate 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p
             End 
		   End

    End
   --add existing members to newly added (not necessary because of the relationship? -  appid and relatedappid (will display double on screen))

End
go

/* ronald 12/7/2023 end*/

/* jay 12/8/2023 begin */
DECLARE @ReleaseDate varchar(10) = '2023-12-08'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 12/8/2023 end */