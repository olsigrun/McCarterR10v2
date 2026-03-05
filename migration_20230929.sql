/* jay 9/26/2023 begin */
UPDATE tblPubOptions
SET OptionValue='https://cpibulletin.cpisystems.com/api/message'
WHERE OptionSubKey='LoginMessageApiUrl'

UPDATE tblPubOptions
SET OptionValue='https://cpibulletin.cpisystems.com/api/notifications'
WHERE OptionSubKey='NotificationsApiUrl'

GO
/* jay 9/26/2023 end */

/* ronald 09262023*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procPatAppCopy] (
	@OldAppId int, 
	@NewAppId int, 
	@CreatedBy varchar(20),
	@CopyImages bit,
	@CopyAssignments bit,
	@CopyInventors bit,
	@CopyLicenses bit,
	@CopyOwners bit,
	@CopyCosts bit,
	@CopyIDS bit,
	@CopyRelatedCases bit,
	@CopyRelatedTrademarks bit,
	@CopyInventorAward bit,
	@CopyProducts bit=0,
	@CopyTerminalDisclaimer bit=0
	)
AS

Set NoCount On

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

Begin Try
	Begin Transaction

	If @CopyAssignments=1
	Begin
		Insert Into tblPatAssignmentHistory ( AppID, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatAssignmentHistory WHERE (AppId=@OldAppId)
	END
	If @CopyImages=1
	Begin
	    Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewAppId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder Where SystemType='P' and DataKey='AppId' and DataKeyValue=@OldAppId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport, @CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder Where SystemType='P' and DataKey='AppId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and DataKeyValue=@OldAppId)
	END
 
	If @CopyInventors=1
	Begin
		Delete From tblPatInventorApp Where AppID=@NewAppId --auto added from invention during ctry app save
		Insert Into tblPatInventorApp ( AppID, InventorID, OrderOfEntry, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewAppId, InventorID, OrderOfEntry, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatInventorApp WHERE (AppId=@OldAppId)
	END

	If @CopyLicenses=1
	Begin
		Insert Into tblPatLicensee (AppId, Licensee,Licensor,LicenseNo,LicenseStart,LicenseExpire,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	    Select @NewAppId, licensee.Licensee,licensee.Licensor,licensee.LicenseNo,licensee.LicenseStart,licensee.LicenseExpire,licensee.Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()
	    From tblPatLicensee licensee WHERE (AppId=@OldAppId)
	END

	If @CopyOwners=1
	Begin
	   Delete From tblPatOwnerApp Where AppID=@NewAppId --auto added from invention during ctry app save
	   Insert Into tblPatOwnerApp ( AppId, OwnerID, OrderOfEntry, [Percentage], IsApplicant,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, [owner].OwnerID, [owner].OrderOfEntry, [Percentage], IsApplicant, [owner].Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()	From tblPatOwnerApp [owner] WHERE (AppId=@OldAppId)
	END
	
	If @CopyCosts=1
	Begin
		Insert Into tblPatCostTracking(AppId,CaseNumber,Country,SubCase,CostType,InvoiceDate,InvoiceNumber,InvoiceAmount,PayDate,CurrencyType,ExchangeRate,EuroRate,EuroCost,AgentID,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, ca.CaseNumber,ca.Country,ca.SubCase,ct.CostType,ct.InvoiceDate,ct.InvoiceNumber,ct.InvoiceAmount,ct.PayDate,ct.CurrencyType,ct.ExchangeRate,ct.EuroRate,ct.EuroCost,ct.AgentID,ct.Remarks,@CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatCostTracking ct Cross Apply (Select CaseNumber,Country,SubCase From tblPatCountryApplication ca Where ca.AppId=@NewAppId) ca 
		WHERE (ct.AppId=@OldAppId)
	END
	
	If @CopyIDS=1
	Begin
	    Delete tblPatIDSRelatedCasesInfo Where AppId=@NewAppId
	    Insert Into tblPatIDSRelatedCasesInfo(AppId,GroupArtUnit,Examiner,AttorneyDocketNo,CustomerNo,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, GroupArtUnit,Examiner,AttorneyDocketNo,CustomerNo, @CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatIDSRelatedCasesInfo WHERE (AppId=@OldAppId)

		Insert Into tblPatIDSRelatedCases(AppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate,FileId,DocFilePath,DataSource)           
        Select @NewAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,@CreatedBy,@CreatedBy,getdate(),getdate(),FileId,DocFilePath,DataSource
	    From tblPatIDSRelatedCases WHERE (AppId=@OldAppId)
           
        Insert Into tblPatAppNonPatLiterature(AppId,NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,CreatedBy,UpdatedBy,DateCreated,LastUpdate,DataSource)
        Select @NewAppId, NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,@CreatedBy, @CreatedBy,getdate(),getdate(),DataSource
	   	From tblPatAppNonPatLiterature WHERE (AppId=@OldAppId)           
	END

	If @CopyRelatedCases=1
	Begin
	   Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, rc.RelatedAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatAppRelatedCases rc WHERE (AppId=@OldAppId)
	END
	
	If @CopyRelatedTrademarks=1
	Begin
		 
	   Insert Into tblPatRelatedTrademark (AppId, TmkId, CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, related.TmkId,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatRelatedTrademark related  WHERE (AppId=@OldAppId)
	END

	If @CopyInventorAward=1
	Begin
		 
	   Insert Into tblPatInventorAppAward(AppId,InventorId,Amount,AwardType,AwardDate,Remarks,AwardCriteriaId,PaymentDate, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select @NewAppId, award.InventorId,award.Amount,award.AwardType,award.AwardDate,award.Remarks,AwardCriteriaId, PaymentDate,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatInventorAppAward award  WHERE (AppId=@OldAppId)
	END

	If @CopyProducts=1
	Begin
	  Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
      Select @NewAppId, prod.ProductId, prod.OrderOfEntry,@CreatedBy,@CreatedBy,getdate(),getdate()
	  From tblPatProduct prod  WHERE (AppId=@OldAppId)
	End

	if @CopyTerminalDisclaimer=1
	Begin
	  Insert Into tblPatTerminalDisclaimer(AppId,TerminalDisclaimerAppId,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
      Select @NewAppId,TerminalDisclaimerAppId,@CreatedBy,@CreatedBy,getdate(),getdate()
      From tblPatTerminalDisclaimer  WHERE (AppId=@OldAppId)           
	End

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go

DROP PROC IF EXISTS [procPatRelatedCasesMassCopyFamily] 
GO

IF (TYPE_ID(N'TVP_AppInvId') IS NOT NULL)
BEGIN
	DROP TYPE [dbo].[TVP_AppInvId]
END
GO

CREATE TYPE [dbo].[TVP_AppInvId] AS TABLE(
	[AppId] [int] NULL,
	[InvId] [int] NULL
)
GO



SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
   @InvId int=0,
   @Ids as TVP_AppInvId readonly,
   @CreatedBy nvarchar(20)
)
As	
Begin
    Declare @Priorities as Table(InvId int,Country varchar(5),AppNumber nvarchar(20),FilDate datetime2(7))

    --add newly added family member to existing records (based on casenumber or family number)
	If (@InvId=0)
	Begin
		Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() 
		from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, i2.FamilyNumber, i2.CaseNumber From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
			Inner Join  @Ids i3 on i3.AppId=ca2.AppId and i3.InvId=ca2.InvId
			Where (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> f.AppId
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
		
		Insert Into @Priorities(InvId,Country,AppNumber,FilDate)
        Select  InvId,Country,AppNumber,FilDate From tblPatPriority Where InvID In(Select InvId From @Ids)

    End
	Else
	Begin
	   Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
       Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() 
	          from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
         Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, i2.FamilyNumber, i2.CaseNumber From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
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
		Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() 
		from tblPatCountryApplication ca Inner Join tblPatInvention i on i.invid=ca.InvId
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.CaseNumber From @Priorities i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId
				 Inner Join  @Ids i3 on i3.AppId=ca2.AppId and i3.InvId=ca2.InvId
			Where  exists(Select 1 From @Priorities p Where p.InvId=i.InvId)) f Where ca.AppId <> f.AppId
				 And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
				 And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)

	Else
		Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() 
		from tblPatCountryApplication ca Inner Join tblPatInvention i on i.invid=ca.InvId
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.CaseNumber From @Priorities i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId
			Where ca2.InvId=@InvId
			And exists(Select 1 From @Priorities p Where p.InvId=i.InvId)) f Where ca.AppId <> f.AppId
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)

   --add existing members to newly added (not necessary because of the relationship? -  appid and relatedappid (will display double on screen))

End
go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procPatDesCtry_Gen_Apps] (
	@AppID int,
	@DesCountries varchar(max), 
	@UpdatedBy varchar(20)
)  AS
Set NoCount On

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

--Unitary Patent start (auto add UPC fields if missing)
Insert into tblPatDesCaseTypeFields(DesCaseType,FromField,ToField,InUse,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
   Select t1.DesCaseType,'UPCStatus','UPCStatus',1,'CPI','CPI',getdate(),getdate() From
   (Select Distinct DesCaseType From tblPatDesCaseType Where IntlCode='EP') t1
   Where Not Exists(select 1 from tblPatDesCaseTypeFields where descasetype=t1.DesCaseType and fromfield='UPCStatus')

Insert into tblPatDesCaseTypeFields(DesCaseType,FromField,ToField,InUse,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
   Select t1.DesCaseType,'UPCStatusDate','UPCStatusDate',1,'CPI','CPI',getdate(),getdate() From
   (Select Distinct DesCaseType From tblPatDesCaseType Where IntlCode='EP') t1
   Where Not Exists(select 1 from tblPatDesCaseTypeFields where descasetype=t1.DesCaseType and fromfield='UPCStatusDate')
--Unitary Patent end

Select  ca_parent.*, dc.GenCaseNumber, dc.DesCountry As GenCountry, dc.GenSubCase, dc.DesCaseType AS GenCaseType Into #tmpPatDesCountry
	From dbo.tblPatCountryApplication ca_parent Inner Join
		tblPatDesignatedCountry dc On	ca_parent.AppId = dc.AppId Left Join
		tblPatCountryApplication ca On dc.DesCountry = ca.Country 
								And dc.GenCaseNumber = ca.CaseNumber 
								And dc.GenSubCase = ca.SubCase
								And dc.DesCaseType = ca.CaseType
Where (dc.GenApp = 1) And ca_parent.AppId=@AppID and ca.AppId Is Null 
and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'

-- map existing application
update dc set dc.GenAppId = ca.AppId
	From dbo.tblPatCountryApplication ca_parent Inner Join
		tblPatDesignatedCountry dc On	ca_parent.AppId = dc.AppId Inner Join
		tblPatCountryApplication ca On dc.DesCountry = ca.Country 
								And dc.GenCaseNumber = ca.CaseNumber 
								And dc.GenSubCase = ca.SubCase
								And dc.DesCaseType = ca.CaseType
Where (dc.GenApp = 1) And ca_parent.AppId=@AppID 
and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'


If not Exists(Select 1 From #tmpPatDesCountry)
begin
   return
end

-- Update stamp fields
Update #tmpPatDesCountry Set DateCreated = getdate(), LastUpdate=getdate(), CreatedBy = @UpdatedBy, UpdatedBy = @UpdatedBy

Declare @Sql as varchar(max);
Declare @ToFields as varchar(max);
Declare @FromFields as varchar(max);


Declare @DesCaseType varchar(3);
Declare desCaseTypeCursor Cursor Local Fast_Forward For Select Distinct GenCaseType From  #tmpPatDesCountry;

Begin Try

	Begin Transaction

	Open desCaseTypeCursor 
	Fetch desCaseTypeCursor INTO @DesCaseType
	While @@FETCH_STATUS = 0 
	Begin
		Set @ToFields = '';
		Set @FromFields = '';

		Select @ToFields = concat(@ToFields, '[', f.ToField,'],'),
			   @FromFields = concat(@FromFields, '[', f.FromField,'],')  from tblPatDesCaseTypeFields f Where f.DesCaseType=@DesCaseType And f.InUse=1 And f.FromField <> 'OwnerId'

		If Len(@ToFields) > 0
		Begin
			Set @ToFields = Substring(@ToFields,1,len(@ToFields)-1)
			Set @FromFields = Substring(@FromFields,1,len(@FromFields)-1)

			Set @Sql = concat('Insert Into tblPatCountryApplication(CaseNumber, Country, SubCase, CaseType, ParentAppId, RespOffice,PMSID,',@ToFields,') ',
							  'Select GenCaseNumber, GenCountry, GenSubCase, GenCaseType,AppId,RespOffice,[dbo].[fnDefaultCPiID](getdate(), CAST(RAND(CAST(NEWID() AS VARBINARY))*50652 AS INT),1),',@FromFields, ' From  #tmpPatDesCountry Where GenCaseType=''' + @DesCaseType + '''')
			exec(@Sql)

			If @@Error=0
			Begin
			   Update tmp Set tmp.ParentAppId=tmp.AppId, tmp.AppId = ca.AppId From tblPatCountryApplication ca Inner Join #tmpPatDesCountry tmp On ca.CaseNumber = tmp.GenCaseNumber AND ca.Country = tmp.GenCountry AND ca.SubCase = tmp.GenSubCase
				      Where tmp.GenCaseType=@DesCaseType

			   Update desctry Set desctry.GenDate = getdate(),GenAppId=tmp.AppId From tblPatDesignatedCountry desctry 
				      Inner Join #tmpPatDesCountry tmp On desctry.GenCaseNumber = tmp.GenCaseNumber AND desctry.DesCountry = tmp.GenCountry AND desctry.GenSubCase = tmp.GenSubCase Where tmp.GenCaseType=@DesCaseType

			End

		End
		Fetch desCaseTypeCursor INTO @DesCaseType
	End
	Close desCaseTypeCursor
	DeAllocate desCaseTypeCursor

	Declare @AppIds as TVP_RecId;
	Insert Into @AppIds(Id)  Select AppId From #tmpPatDesCountry tmp

	exec procPatCL_CalcActions @AppIds=@AppIds,
		 @IsChgCaseType=1, @IsChgFilDate=1, @IsChgPubDate=1, @IsChgIssDate=1,
		 @IsChgParentFilDate=1, @IsChgParentIssDate=1, @IsChgPCTDate=1, @IsChgPriorityDate=1, @UpdatedBy = @UpdatedBy;

	exec procPatCL_CalcExpiration @AppIds=@AppIds, @AutoUpdate=1

	If Exists(Select 1 from tblPubOptions Where OptionKey='PMS' and OptionSubkey='IsTaxStartCalc_ON' and OptionValue='yes')
	   exec procPatCL_CalcTaxStart	@AppIds=@AppIds, @AutoUpdate=1

	---Populate related information
	Insert Into tblPatAssignmentHistory ( AppId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus,Remarks, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select tmp.AppId, assignH.AssignmentFrom, assignH.AssignmentTo, assignH.AssignmentDate, assignH.Reel,assignH.Frame, assignH.AssignmentStatus,assignH.Remarks, tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate
			From tblPatAssignmentHistory assignH Inner Join #tmpPatDesCountry tmp ON assignH.AppID = tmp.ParentAppID

	Delete From tblPatInventorApp where Appid in(select appid From #tmpPatDesCountry) --added from trigger
	Insert Into tblPatInventorApp ( AppId, InventorID, OrderOfEntry, Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	  Select tmp.AppId, invtr.InventorID, invtr.OrderOfEntry, invtr.Remarks,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatInventorApp invtr Inner Join 
					#tmpPatDesCountry tmp ON invtr.AppID = tmp.ParentAppID

	Delete From tblPatOwnerApp where Appid in(select appid From #tmpPatDesCountry) --added from trigger
	Insert Into tblPatOwnerApp ( AppId, OwnerID, OrderOfEntry, Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	  Select tmp.AppId, [owner].OwnerID, [owner].OrderOfEntry, [owner].Remarks,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatOwnerApp [owner] Inner Join 
					#tmpPatDesCountry tmp ON [owner].AppID = tmp.ParentAppID

    Declare @FolderIds as TVP_RecId
	Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
					Select f.Author,f.SystemType,f.DataKey,tmp.AppId,f.FolderName,f.ParentFolderId,f.Remarks,f.IsPrivate,f.ScreenCode,@UpdatedBy,getdate(),getdate(),@UpdatedBy
					From tblDocFolder f inner join #tmpPatDesCountry tmp ON f.DataKeyValue = tmp.ParentAppID
		WHERE  f.SystemType='P' and f.DataKey='AppId' 

	Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsDefault,LockedBy,IsPrintOnReport,Tags,IsVerified,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
			Select 	tmp.Id,d.Author,d.DocName,d.DocTypeId,d.DocUrl,d.FileId,d.Remarks,d.IsPrivate,
			d.IsDefault,d.LockedBy,d.IsPrintOnReport,d.Tags,d.IsVerified,
			@UpdatedBy,getdate(),getdate(),@UpdatedBy From tblDocDocument d
			cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
			Where FolderId in(Select FolderId From tblDocFolder Where SystemType='P' and DataKey='AppId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and 
			                  DataKeyValue In(Select ParentAppID From #tmpPatDesCountry))

    Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
       Select tmp.AppId, prod.ProductId, prod.OrderOfEntry,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatProduct [prod] Inner Join 
					#tmpPatDesCountry tmp ON [prod].AppID = tmp.ParentAppID
   
    Insert Into tblPatLicensee(AppId,Licensee,Licensor,LicenseNo,LicenseStart,LicenseExpire,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
       Select tmp.AppId, lic.Licensee,lic.Licensor,lic.LicenseNo,lic.LicenseStart,lic.LicenseExpire,lic.Remarks,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatLicensee [lic] Inner Join 
					#tmpPatDesCountry tmp ON [lic].AppID = tmp.ParentAppID           

    Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select tmp.AppId, rc.RelatedAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate
	   From tblPatAppRelatedCases rc Inner Join #tmpPatDesCountry tmp ON [rc].AppID = tmp.ParentAppID           

    --add newly added family members to existing records
    If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsRelatedCasesMassCopyOn' And OptionValue in ('yes','true','1')) 
    Begin
          Declare @Ids as TVP_AppInvId
          Insert into @Ids(Appid,Invid) Select ca.AppId,ca.InvId From tblPatCountryApplication ca Inner Join #tmpPatDesCountry tmp ON ca.AppID = tmp.AppId
		  Exec  procPatRelatedCasesMassCopyFamily @InvId=0,  @CreatedBy='rsilawan',  @Ids=@Ids
    End

	--generate designated country for the newly generated app
	Declare desCountryGenCursor Cursor Local Fast_Forward For Select tmp.AppId 
		From  #tmpPatDesCountry tmp Inner Join
				tblPatDesCaseType ON tmp.GenCaseType = tblPatDesCaseType.CaseType AND tmp.GenCountry = tblPatDesCaseType.IntlCode  Inner Join
				tblPatCountryLaw ON tmp.GenCountry = tblPatCountryLaw.Country AND tmp.GenCaseType = tblPatCountryLaw.CaseType Left Join
				tblPatDesignatedCountry ON tmp.AppId = tblPatDesignatedCountry.AppId
		Where (tblPatDesignatedCountry.AppId IS NULL) AND (tblPatDesCaseType.GenApp <> 0) AND (tblPatCountryLaw.AutoGenDesCtry <> 0)

	Declare @tmpAppId as int
	Open desCountryGenCursor 
	Fetch desCountryGenCursor INTO @tmpAppId
	While @@FETCH_STATUS = 0 
	Begin
		Exec procPatDesCtry_Gen @tmpAppId, 1,@UpdatedBy
		Fetch desCountryGenCursor INTO @tmpAppId
	End
	Close desCountryGenCursor
	DeAllocate desCountryGenCursor


	Commit Transaction

End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		RaisError (@error,12,1)
  End Catch
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER TRIGGER [dbo].[tblPatCountryApplication_IU_Trig]
ON [dbo].[tblPatCountryApplication]
FOR INSERT,UPDATE AS
Begin	

    Set Nocount On;

    --auto add priority data 
	Declare @ValidCaseTypes varchar(max)
	Select @ValidCaseTypes = '|' + OptionValue + '|' From tblPubOptions where OptionKey='PMS' and OptionSubKey='PrioCaseType_AutoPopulate'

	Declare @CurrentDate datetime
	Set @CurrentDate = getdate()
	
	Delete prio From tblPatPriority prio Inner Join inserted on prio.InvId=inserted.InvId and prio.ParentAppId=inserted.AppId
	Insert into tblPatPriority (InvId, Country, CaseType, AppNumber, FilDate, ParentAppid, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	Select InvId, Country, CaseType, AppNumber, FilDate, Appid, CreatedBy, UpdatedBy, DateCreated, LastUpdate From 
	(Select inserted.InvId,inserted.Country,inserted.CaseType,inserted.AppNumber,inserted.FilDate,inserted.AppId,inserted.CreatedBy,inserted.UpdatedBy,@CurrentDate as DateCreated,
	  @CurrentDate as LastUpdate,  row_number() over(partition by invid, country,casetype, appnumber,fildate order by appid) as rowno
	   From inserted Where @ValidCaseTypes like '%|' + inserted.CaseType + '|%' and inserted.AppNumber is not null and inserted.AppNumber <> '' and inserted.FilDate is not null
			And Not Exists(Select 1 from tblPatPriority prio where prio.InvId=inserted.InvId and prio.AppNumber = inserted.AppNumber and prio.FilDate = inserted.FilDate 
			                             And prio.CaseType=inserted.CaseType And prio.Country=inserted.Country)) t1 Where rowno=1

	If @@ROWCOUNT > 0 and Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsRelatedCasesMassCopyOn' And OptionValue in ('yes','true','1')) 
     begin
	      Declare @Ids as TVP_AppInvId
          Insert into @Ids(Appid,Invid) Select AppId,InvId From inserted
		  Exec  procPatRelatedCasesMassCopyFamily @InvId=0,  @CreatedBy='rsilawan',  @Ids=@Ids
     end

    --compute status and  date
	Update ca Set ca.ApplicationStatus = Case 
				When (inserted.IssDate Is Not Null Or (inserted.PatNumber Is Not Null and inserted.PatNumber <> '')) Then 'Granted'
				When inserted.ApplicationStatus = 'Allowed' Then 'Allowed'
				When (inserted.PubDate Is Not Null Or (inserted.PubNumber Is Not Null and inserted.PubNumber <> '')) Then 'Published'
				When (inserted.FilDate Is Not Null Or (inserted.AppNumber Is Not Null and inserted.AppNumber <> '')) Then 'Pending'
				Else 'Unfiled' End,
				ca.UpdatedBy = case when ca.UpdatedBy is null then ca.CreatedBy else ca.UpdatedBy end 
    From tblPatCountryApplication ca Inner Join inserted on ca.AppId=inserted.AppId
	Where inserted.ApplicationStatus is null or inserted.ApplicationStatus='' or Exists(Select 1 From tblPatApplicationStatus Where ApplicationStatus = inserted.ApplicationStatus And CPiAppStatus = 1)

	Update ca Set ca.ApplicationStatusDate=case when ca.ApplicationStatus = 'Granted' and inserted.IssDate Is Not Null then inserted.IssDate
	                                when ca.ApplicationStatus = 'Published' and inserted.PubDate Is Not Null then inserted.PubDate
	                                when ca.ApplicationStatus = 'Pending' and inserted.FilDate Is Not Null then inserted.FilDate

                                    --status is modified, use current date if new status date is not supplied
									Else case when deleted.AppId is not null and (
									      (inserted.ApplicationStatusDate is not null and deleted.ApplicationStatusDate is not null
									      and inserted.ApplicationStatusDate=deleted.ApplicationStatusDate)
									      or inserted.ApplicationStatusDate is null) then [dbo].[fnGetDate](getdate(),1) else  ca.ApplicationStatusDate end end     
	                                
	From tblPatCountryApplication ca Inner Join inserted on ca.AppId=inserted.AppId
	Left Join deleted on deleted.AppId=inserted.AppId
	Where deleted.AppId is null or deleted.ApplicationStatus <> ca.ApplicationStatus

	Update tblPatInvention Set DisclosureStatus = 'Filed' From tblPatInvention Inner Join Inserted ON tblPatInvention.InvID = Inserted.InvID
					Where Inserted.FilDate IS NOT NULL	AND tblPatInvention.DisclosureStatus = 'Open'

	Update ca Set ca.UPCStatusDate=[dbo].[fnGetDate](getdate(),1)
	From tblPatCountryApplication ca Inner Join inserted on ca.AppId=inserted.AppId Where inserted.UPCStatus is not null and inserted.UPCStatus <> '' and inserted.UPCStatusDate is null
         

End

/* ronald 09262023 end*/

GO

/* Yi 09262023 */
If(NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsInventionCostTrackingOn'))
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('PMS', 'IsInventionCostTrackingOn', 'yes', 'yes/no? has invention level Cost Tracking?')
END
GO

DROP TABLE IF EXISTS [dbo].[tblPatCostTrackingInv]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatCostTrackingInv](
	[CostTrackInvId] [int] IDENTITY(1,1) NOT NULL,
	[InvId] [int] NOT NULL,
	[CaseNumber] [nvarchar](25) NOT NULL,	
	[CostType] [nvarchar](30) NOT NULL,
	[InvoiceDate] [datetime2](7) NOT NULL,
	[InvoiceNumber] [nvarchar](50) NOT NULL,
	[InvoiceAmount] [money] NULL,
	[PayDate] [datetime2](7) NULL,
	[CurrencyType] [nvarchar](3) NULL,
	[ExchangeRate] [float] NULL,
	[NetCost]  AS (isnull([ExchangeRate],(1))*[InvoiceAmount]),
	[EuroRate] [float] NULL,
	[EuroCost] [money] NULL,
	[AgentID] [int] NULL,
	[Remarks] [nvarchar](max) NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[BillingAttorneyId] [int] NULL,
	[HourlyRate] [decimal](18, 0) NULL,
 CONSTRAINT [a_tblPatCostTrackingInv_PK] PRIMARY KEY NONCLUSTERED 
(
	[CostTrackInvId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblPatCostTrackingInv_ID] UNIQUE CLUSTERED 
(
	[InvId] ASC,
	[CostType] ASC,
	[InvoiceDate] ASC,
	[InvoiceNumber] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblPatCostTrackingInv_Case] UNIQUE NONCLUSTERED 
(
	[CaseNumber] ASC,	
	[CostType] ASC,
	[InvoiceNumber] ASC,
	[InvoiceDate] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] ADD  CONSTRAINT [DF_tblPatCostTrackingInv_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] ADD  CONSTRAINT [DF_tblPatCostTrackingInv_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatCostTrackingInv_tblAgent] FOREIGN KEY([AgentID])
REFERENCES [dbo].[tblAgent] ([AgentID])
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] CHECK CONSTRAINT [FK_tblPatCostTrackingInv_tblAgent]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatCostTrackingInv_tblCurrencyType] FOREIGN KEY([CurrencyType])
REFERENCES [dbo].[tblCurrencyType] ([CurrencyType])
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] CHECK CONSTRAINT [FK_tblPatCostTrackingInv_tblCurrencyType]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv]  WITH NOCHECK ADD  CONSTRAINT [FK_tblPatCostTrackingInv_tblPatCostType] FOREIGN KEY([CostType])
REFERENCES [dbo].[tblPatCostType] ([CostType])
ON UPDATE CASCADE
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] CHECK CONSTRAINT [FK_tblPatCostTrackingInv_tblPatCostType]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv]  WITH NOCHECK ADD  CONSTRAINT [FK_tblPatCostTrackingInv_tblPatInvention] FOREIGN KEY([InvId])
REFERENCES [dbo].[tblPatInvention] ([InvId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] CHECK CONSTRAINT [FK_tblPatCostTrackingInv_tblPatInvention]
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatCostTrackingInv_tblPatInvention1] FOREIGN KEY([CaseNumber])
REFERENCES [dbo].[tblPatInvention] ([CaseNumber])
ON UPDATE CASCADE
GO

ALTER TABLE [dbo].[tblPatCostTrackingInv] CHECK CONSTRAINT [FK_tblPatCostTrackingInv_tblPatInvention1]
GO

IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE SystemType = 'P' AND FeatureType = 'QE' and ScreenCode = 'CostInv-QEmail')
BEGIN 
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'QE', 'CostInv-QEmail', 'Invention Cost Tracking', 'yxia', 'yxia', GETDATE(), GETDATE())
END
GO

IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE SystemType = 'P' AND FeatureType = 'Let' and ScreenCode = 'CostInv-Letter')
BEGIN 
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Let', 'CostInv-Letter', 'Patent Invention Cost', 'yxia', 'yxia', GETDATE(), GETDATE())
END
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE OR ALTER View [dbo].[vwQE_Pat_CostTrackingInv]
AS
SELECT     TOP (100) PERCENT costrack.InvId, ISNULL(costrack.CostTrackInvId, 0) AS CostTrackInvId, costrack.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, inv.InvTitle,
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3,
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, tblClient.Client,
                      dbo.tblClient.ClientName, inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
					  costrack.PayDate, costrack.CostType, costrack.InvoiceNumber, costrack.InvoiceDate, costrack.InvoiceAmount, costrack.CurrencyType, 
					  costrack.ExchangeRate, costrack.NetCost, costrack.Remarks, 
					  costrack.CreatedBy, costrack.UpdatedBy, costrack.DateCreated, costrack.LastUpdate, 
					  CONVERT(nvarchar(50), DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday
FROM         dbo.tblPatCostTrackingInv AS costrack WITH (NoLock) INNER JOIN                      
                      dbo.tblPatInvention AS inv WITH (NoLock) ON inv.InvId = costrack.InvId LEFT OUTER JOIN                      
                      dbo.tblAgent ON costrack.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                        (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID

GO


IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE SystemType = 'P' AND DataSourceName = 'Invention Cost Tracking')
BEGIN
	INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Invention Cost Tracking', 'vwQE_Pat_CostTrackingInv', 'vwPatImageCostInv', 'CostTrackInvId', 'InvoiceDate', 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
END
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER     view [dbo].[vwPatImageCostInv]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	  ,doc.[IncludeInWorkflow]
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='P' and folder.DataKey='CostTrackInvId'   


GO

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DataKey'
          AND Object_ID = Object_ID(N'dbo.tblQELog'))
BEGIN
    ALTER TABLE tblQELog
	ALTER COLUMN [DataKey] [varchar](25) NULL
END
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER                   PROCEDURE [dbo].[procWebPatInvCostTrackingPrintScreen]
	(	@IDs varchar(max) = null
		, @PrintRemarks bit = 0
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @PrintGenDocs bit = 1
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
	  )
AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
	Declare @RecordDelimiter varchar(max) 
	Declare @FieldDelimiter varchar(max) 

	If @ReportFormat = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END
	
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	DECLARE @t TABLE([Id] int)
	
	INSERT INTO @t
	SELECT distinct [t].[Id]
	FROM [dbo].[tblPatCostTrackingInv] [i] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[CostTrackInvId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [CaseNumber], [CostType], [PayDate], [InvoiceNumber]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY MainTable.[CaseNumber], MainTable.[CostType], MainTable.[PayDate], MainTable.[InvoiceNumber] ORDER BY 
				MainTable.[CaseNumber], MainTable.[CostType], MainTable.[PayDate], MainTable.[InvoiceNumber]
				, Gen_Id desc, Img_LinkId desc
				, Gen_OrderOfEntry, Img_LineNumber) AS DATA_OrderOfEntry, *
	FROM
	-- 0 CostTracking
	(SELECT TOP 100 PERCENT [ct].[CostTrackInvId] AS [CostTrackId]
		, [ct].[CaseNumber]		
        , [cl].[Client], [cl].[ClientName]
        , [att].[Attorney] AS Attorney1 
        , [ct].[CostType], [ct].[PayDate]
        , [ct].[InvoiceAmount]
		, [ct].[InvoiceDate]
        , [ct].[ExchangeRate]
        , [ct].[CurrencyType]
        , [ct].[NetCost]
        , [ct].[InvoiceNumber]
        , [i].[RespOffice]
        , [a].[Agent]
        , [a].[AgentName]
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ReportFormat=1, left(ISNULL([ct].[Remarks],''), 32767),[ct].[Remarks]) ELSE '' END AS [Remarks]
        , [ct].[CreatedBy]
        , [ct].[DateCreated]
        , [ct].[UpdatedBy]
        , [ct].[LastUpdate]
        , [i].InvId
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								--Select [t].Id As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								--From @t [t]
								--INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].Id
								--INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId  And (logMain.DataKey = 'CostTrackId')
								--LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								--Where (logMain.SystemType = 'P') 
								--Union
								Select [t].Id As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'CostTrackInvId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.ScreenId = logLookup.CodeId
								Where (logMain.SystemType = 'P') 
								--Union
								--Select [t].Id As Gen_Id, 'Electronic Forms' As Gen_DocType,
								--Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								--logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								--From @t [t]
								--INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'CostTrackId')
								--LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								--Where (logMain.SystemType = 'P') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [ct].[CostTrackInvId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[Id] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='CostTrackInvId' AND fd.DataKeyValue=t.Id
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ct.[CostTrackInvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [dbo].[tblPatCostTrackingInv] AS [ct] WITH (NOLOCK) ON [ct].[CostTrackInvId] = [t].[Id]	
	INNER JOIN [dbo].[tblPatInvention] AS [i] WITH (NOLOCK) ON [ct].[InvId] = [i].[InvId]	
	LEFT JOIN [dbo].[tblClient] AS [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
	LEFT JOIN [dbo].[tblAgent] AS [a] WITH (NOLOCK) ON [ct].[AgentID] = [a].[AgentID]
	LEFT JOIN [dbo].[tblAttorney] AS [att] WITH (NOLOCK) ON [i].[Attorney1ID] = [att].[AttorneyID]
	) AS MainTable

	LEFT JOIN
	(select DATA_CostTrackID = CASE WHEN Gen_Id IS NOT null THEN Gen_Id
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * from

	-- 2 Images
		(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		(
		SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		FROM
		(
		SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='CostTrackInvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageFile)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS ImageTable
		INNER JOIN 
		(
		SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		FROM
		(
		SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='CostTrackInvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageTitle)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		) AS Images
	FULL OUTER JOIN
	(
	SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_Id ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM

	--3 GenDoc  
	--(Select [t].Id As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
	--	From @t [t]
	--	INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].Id
	--	INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId  And (logMain.DataKey = 'CostTrackId')
	--	LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
	--		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ReportFormat<>1
	--Union
	(Select [t].Id As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'CostTrackInvId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.ScreenId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ReportFormat<>1
	--Union
	--Select [t].Id As Gen_Id, 'Electronic Forms' As Gen_DocType,
	--	Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
	--	logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
	--	From @t [t]
	--	INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'CostTrackId')
	--	LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
	--	Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ReportFormat<>1 
	--	AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0

	) AS SubTable
	ON MainTable.[CostTrackID] = SubTable.DATA_CostTrackID
	) AS DataTable





GO



IF NOT EXISTS (SELECT 1 FROM tblCPiMenuPages WHERE [Name] = 'Invention Cost Tracking')
BEGIN
	DECLARE @PageId int = 0
	
	INSERT INTO tblCPiMenuPages ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES ('Invention Cost Tracking', 'CostTrackingInv', 'Search', '{"area":"Patent"}', 'CanAccessPatentCostTracking')

	SELECT @PageId = SCOPE_IDENTITY()

	INSERT INTO tblCPiMenuItems (ParentId, [Title], [PageId], [Url], [SortOrder], [IsEnabled], [Policy], [OpenInNewWindow], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES ('9928AC7C-6840-4EAA-B118-E9EAB1C885F3', 'Invention Cost Tracking', @PageId, null, 40, 0, 'CanAccessPatentCostTracking', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
END
GO

ALTER   PROCEDURE [dbo].[procPatInvCopy] (
	@OldInvId int, 
	@NewInvId int, 
	@CreatedBy varchar(20),
	@CopyCaseInfo bit,
	@CopyOwners bit,
	@CopyInventors bit,
	@CopyPriorities bit,
	@CopyAbstract bit,	
	@CopyKeywords bit,
	@CopyImages bit,
	@CopyRelatedInventions bit,
	@CopyProducts bit,
	@CopyCosts bit
	)
AS

Set NoCount On

Begin Try
	Begin Transaction

	If @CopyInventors=1
	Begin		
		Insert Into tblPatInventorInv ( InvId, InventorID, [Percentage], OrderOfEntry, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewInvId, InventorID, [Percentage], OrderOfEntry, @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatInventorInv WHERE (InvId=@OldInvId)
	END

	If @CopyOwners=1
	Begin		
		Insert Into tblPatOwnerInv ( InvId, OwnerID, OrderOfEntry, [Percentage], IsApplicant, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewInvId, OwnerID, OrderOfEntry, [Percentage], [IsApplicant], @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatOwnerInv WHERE (InvId=@OldInvId)
	END

	If @CopyPriorities=1
	Begin		
		Insert Into tblPatPriority ( InvId, AppNumber, CaseType, Country, FilDate, ParentAppId, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewInvId, AppNumber, CaseType, Country, FilDate, ParentAppId, @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatPriority WHERE (InvId=@OldInvId)
	END

	If @CopyAbstract=1
	Begin		
		Insert Into tblPatAbstract ( InvId, Abstract, IsDefault, OrderOfEntry, [Language], CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewInvId, Abstract, IsDefault, OrderOfEntry, [Language], @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatAbstract WHERE (InvId=@OldInvId)
	END

	If @CopyKeywords=1
	Begin		
		Insert Into tblPatKeyword ( InvId, Keyword, OrderOfEntry, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewInvId, Keyword, OrderOfEntry, @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatKeyword WHERE (InvId=@OldInvId)
	END

	If @CopyImages=1
	Begin
	    Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewInvId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder Where SystemType='P' and DataKey='InvId' and DataKeyValue=@OldInvId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,@CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder Where SystemType='P' and DataKey='InvId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and DataKeyValue=@OldInvId)

	END 

	If @CopyRelatedInventions=1
	Begin
		Insert Into tblPatInventionRelatedInvention ( InvId, RelatedInvId, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
   		Select @NewInvId, RelatedInvId, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblPatInventionRelatedInvention WHERE (InvId=@OldInvId)
	END 

	IF @CopyProducts = 1 AND EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsInventionProductOn' AND OptionValue = 'yes')
	BEGIN 
		INSERT INTO tblPatProductInv (InvId, ProductId, OrderOfEntry, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT @NewInvId, ProductId, OrderOfEntry, @CreatedBy, @CreatedBy, GETDATE(), GETDATE()
		FROM tblPatProductInv WHERE (InvId = @OldInvId)
	END

	If @CopyCosts=1 AND EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsInventionCostTrackingOn' AND OptionValue = 'yes')
	Begin
		Insert Into tblPatCostTrackingInv(InvId,CaseNumber,CostType,InvoiceDate,InvoiceNumber,InvoiceAmount,PayDate,CurrencyType,ExchangeRate,EuroRate,EuroCost,AgentID,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewInvId, inv.CaseNumber,ct.CostType,ct.InvoiceDate,ct.InvoiceNumber,ct.InvoiceAmount,ct.PayDate,ct.CurrencyType,ct.ExchangeRate,ct.EuroRate,ct.EuroCost,ct.AgentID,ct.Remarks,@CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatCostTrackingInv ct Cross Apply (Select CaseNumber From tblPatInvention inv Where inv.InvId=@NewInvId) inv 
		WHERE (ct.InvId=@OldInvId)
	END

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch

GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_doc_root_pat_cost_inv]
AS
SELECT        'CostTrackInvId' AS DataKey, ct.CostTrackInvId AS DataKeyValue, i.CaseNumber + N' - ' + ct.CostType + N' (' + REPLACE(CONVERT(varchar, ct.InvoiceDate, 106), ' ', '-') + N')' AS Text
FROM            dbo.tblPatInvention AS i WITH (NoLock) INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct WITH (NoLock) ON i.InvId = ct.InvId
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER    VIEW [dbo].[_doc_root_pat_cost_inv_group]
AS
SELECT        'CostTrackInvId' AS DataKey, ct.CostTrackInvId AS DataKeyValue, i.CaseNumber + N' - ' + ct.CostType + N' (' + REPLACE(CONVERT(varchar, ct.InvoiceDate, 106), ' ', '-') + N')' AS Text,
						 i.InvId as GroupId
FROM            dbo.tblPatInvention AS i WITH (NoLock) INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct WITH (NoLock) ON i.InvId = ct.InvId
Where Exists(Select 1 From tblDocFolder folder WITH (NoLock) Inner Join tblDocDocument doc WITH (NoLock) On doc.FolderId=folder.FolderId 
Where folder.SystemType='P' and folder.DataKey='CostTrackInvId' and folder.DataKeyValue=ct.CostTrackInvId)
GO

IF NOT EXISTS (SELECT 1 FROM tblDocControlMatterTree WHERE ScreenCode = 'CostInv')
INSERT INTO tblDocControlMatterTree (SystemType, ScreenCode, ScreenName, DataKey, ParentScreenCode, ParentLinkFields, EntryOrder, InUse, RootSqlView, SearchTabView, SearchResultView, DetailFolderAction, DetailDocumentAction, RootFolderAction, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
SELECT 'P', 'CostInv', 'Patent Invention Cost Tracking', 'CostTrackInvId', 'Inv', '', MAX(EntryOrder) + 1, 1, '_doc_root_pat_cost_inv', '_SearchTabPatCostInv', '_SearchResultsPatCostInv', 'UserFolderDetail', 'UserDocumentDetail', 'PatCostInvDetail', 'yxia', 'yxia', GETDATE(), GETDATE()
FROM tblDocControlMatterTree
GO
--USE [SQL_R10v2]
--GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_agent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_agent]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
				dbo.tblPatCountryApplication AS ca ON ca.InvId = inv.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct ON inv.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ca.AgentID AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_agent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----- agent
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_agent]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_agent f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId


GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_agent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_agent_RO]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
				dbo.tblPatCountryApplication AS ca ON ca.InvId = inv.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct ON inv.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ca.AgentID AS varchar) + '|%') 
				AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_agent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----- agent RO
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_agent_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_agent_RO f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_client]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_client]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct ON inv.InvId = ct.InvId
WHERE        (inv.ClientID IS NOT NULL) AND (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.ClientID AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_client]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----- client
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_client]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_client f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId
GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_client_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_client_RO]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct ON inv.InvId = ct.InvId
WHERE        (inv.ClientID IS NOT NULL) AND (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.ClientID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_client_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----- client RO
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_client_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_client_RO f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId
GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_inventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_inventor]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInventorInv invtr INNER JOIN
                         tblPatCostTrackingInv ct on invtr.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(invtr.InventorID AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_inventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----- inventor
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_inventor]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_inventor f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_inventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_inventor_RO]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInventorInv invtr INNER JOIN
                         tblPatInvention inv ON invtr.InvId = inv.InvId  Inner Join 
						 tblPatCostTrackingInv ct on inv.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(invtr.InventorID AS varchar) + '|%') 
				AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_inventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----- inventor RO
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_inventor_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_inventor_RO f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_owner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_owner]
AS
SELECT        CostTrackInvId
FROM            dbo.tblPatOwnerInv ow INNER JOIN
                         tblPatCostTrackingInv ct On ow.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ow.OwnerID AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_owner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----- owner
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_owner]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_owner f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_owner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_owner_RO]
AS
SELECT        CostTrackInvId
FROM            tblPatInvention inv INNER JOIN
                         dbo.tblPatOwnerInv ow ON ow.InvId = inv.InvId  Inner Join 
						 tblPatCostTrackingInv ct On inv.InvId = ct.InvId

WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ow.OwnerID AS varchar) + '|%') 
				AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_owner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----- owner RO
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_owner_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_owner_RO f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_RO]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct ON inv.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----- RO only
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, cost.CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) INNER JOIN 
			 _filter_pat_costtrackinv_RO f ON cost.CostTrackInvId = f.CostTrackInvId LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_attorney]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_attorney]
AS
SELECT        dbo.tblPatCostTrackingInv.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatCostTrackingInv ON inv.InvId = dbo.tblPatCostTrackingInv.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney1ID AS varchar) + '|%') AND (inv.Attorney1ID IS NOT NULL) OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney2ID AS varchar) + '|%') AND (inv.Attorney2ID IS NOT NULL) OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney3ID AS varchar) + '|%') AND (inv.Attorney3ID IS NOT NULL) OR
						 (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney4ID AS varchar) + '|%') AND (inv.Attorney4ID IS NOT NULL) OR
						 (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney5ID AS varchar) + '|%') AND (inv.Attorney5ID IS NOT NULL)
GO
/****** Object:  View [dbo].[_filter_pat_costtrackinv_attorney_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_filter_pat_costtrackinv_attorney_RO]
AS
SELECT        ct.CostTrackInvId
FROM            dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatCostTrackingInv AS ct ON inv.InvId = ct.InvId
WHERE        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney1ID AS varchar) + '|%') AND (inv.Attorney1ID IS NOT NULL) AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney2ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND 
                         (inv.Attorney2ID IS NOT NULL) OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney3ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND 
                         (inv.Attorney3ID IS NOT NULL) or
						                        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney4ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND 
                         (inv.Attorney4ID IS NOT NULL) or
						                        (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney5ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND 
                         (inv.Attorney5ID IS NOT NULL)
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_detail]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat cost - DETAIL

----- no filter
CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_detail]
As
SELECT        cost.CostTrackInvId,  cost.InvId, cost.CaseNumber, cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,atty.Attorney AS BillingAttorney, atty.AttorneyName AS BillingAttorneyName, 
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 
                         dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID]
FROM            dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) LEFT JOIN
                dbo.tblAttorney AS atty WITH (NoLock) ON cost.BillingAttorneyId = atty.AttorneyID LEFT JOIN
				dbo.tblAgent AS ag WITH (NoLock) ON cost.AgentId = ag.AgentId

GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER VIEW [dbo].[_let_pat_costtrackinv_ToAgent]
AS
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_agent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_agent]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
						 dbo._filter_inv_agent f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_agent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_agent_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile

FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
						 dbo._filter_inv_agent_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_client]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_client]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_client_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_client_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_inventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_inventor]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_inv_inventor f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_inventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_inventor_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_inv_inventor_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_owner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_owner]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_inv_owner f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_owner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToAgent_owner_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_inv_owner_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToAgent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_costtrackinv_ToAgent_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, ctry.CountryName, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile 
						 FROM dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_inv_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_sys_AgentPat AS recipient ON ca.AgentID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action - to CLIENT

CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblPatDisclosureStatus AS stat WITH (NOLOCK) ON inv.DisclosureStatus = stat.DisclosureStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_agent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_agent]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_agent f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_agent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_agent_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_agent_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_client]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_client]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_client_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_client_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_inventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_inventor]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_inventor f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_inventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_inventor_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_inventor_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_owner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_owner]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_owner f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_owner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_owner_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_owner_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToClient_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToClient_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action -  to INVENTOR

CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_agent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_agent]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_agent f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_agent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_agent_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_agent_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_client]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_client]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_client_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_client_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_inventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_inventor]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_inventor f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_inventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_inventor_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_inventor_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_owner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_owner]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_owner f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_owner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_owner_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_owner_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToInventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToInventor_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_costtrackinv_ToOwner]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_agent]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_agent]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_agent f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_agent_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_agent_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_agent_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_client]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_client]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_client_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_client_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_inventor]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_inventor]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_inventor f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_inventor_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_inventor_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_inventor_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_owner]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_owner]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_owner f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_owner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_owner_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_owner_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_costtrackinv_ToOwner_RO]    Script Date: 9/25/2023 11:58:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER View [dbo].[_let_pat_costtrackinv_ToOwner_RO]
As
SELECT        cost.CostTrackInvId,  cost.InvId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackInvId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCostTrackingInv AS cost WITH (NOLOCK) ON inv.InvId = cost.InvId INNER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvId LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON inv.InvId = defImg.ParentId
GO

IF NOT EXISTS (SELECT 1 FROM tblLetDataSource WHERE DataSourceDescDtl = 'Patent Inveniton Cost Tracking')
BEGIN 
	INSERT INTO tblLetDataSource (SystemType, DataSourceDescMain, DataSourceDescDtl, DataSourceMain, DataSourceDtl, DataSourceEntity, DataKey, SourceAlias, DefaultOrderBy, ScreenPreviewFields, ContactFields, EntityTrigger, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Patent Invention Cost Tracking - To Client', 'Patent Inveniton Cost Tracking', '_let_pat_CostTrackInv_ToClient', '_let_pat_CostTrackInv_detail', '_let_sys_ClientPat', 'CostTrackInvId', 'patcostinv', 'CaseNumber,InvoiceDate', 'CostTrackInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,InvoiceNumber,InvoiceDate_Formatted As InvoiceDate', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress', '1|2|3|4|5|RO', 'yxia', 'yxia', GETDATE(), GETDATE())

	INSERT INTO tblLetDataSource (SystemType, DataSourceDescMain, DataSourceDescDtl, DataSourceMain, DataSourceDtl, DataSourceEntity, DataKey, SourceAlias, DefaultOrderBy, ScreenPreviewFields, ContactFields, EntityTrigger, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Patent Invention Cost Tracking - To Owner', 'Patent Inveniton Cost Tracking', '_let_pat_CostTrackInv_ToOwner', '_let_pat_CostTrackInv_detail', '_let_sys_OwnerPat', 'CostTrackInvId', 'patcostinv', 'CaseNumber,InvoiceDate', 'CostTrackInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,InvoiceNumber,InvoiceDate_Formatted As InvoiceDate', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress', '1|2|3|4|5|RO', 'yxia', 'yxia', GETDATE(), GETDATE())

	INSERT INTO tblLetDataSource (SystemType, DataSourceDescMain, DataSourceDescDtl, DataSourceMain, DataSourceDtl, DataSourceEntity, DataKey, SourceAlias, DefaultOrderBy, ScreenPreviewFields, ContactFields, EntityTrigger, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Patent Invention Cost Tracking - To Inventor', 'Patent Inveniton Cost Tracking', '_let_pat_CostTrackInv_ToInventor', '_let_pat_CostTrackInv_detail', '_let_sys_InventorPat', 'CostTrackInvId', 'patcostinv', 'CaseNumber,InvoiceDate', 'CostTrackInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,InvoiceNumber,InvoiceDate_Formatted As InvoiceDate', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress', '1|2|3|4|5|RO', 'yxia', 'yxia', GETDATE(), GETDATE())

	INSERT INTO tblLetDataSource (SystemType, DataSourceDescMain, DataSourceDescDtl, DataSourceMain, DataSourceDtl, DataSourceEntity, DataKey, SourceAlias, DefaultOrderBy, ScreenPreviewFields, ContactFields, EntityTrigger, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Patent Invention Cost Tracking - To Inventor', 'Patent Inveniton Cost Tracking', '_let_pat_CostTrackInv_ToAgent', '_let_pat_CostTrackInv_detail', '_let_sys_AgentPat', 'CostTrackInvId', 'patcostinv', 'CaseNumber,InvoiceDate', 'CostTrackInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,InvoiceNumber,InvoiceDate_Formatted As InvoiceDate', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress', '1|2|3|4|5|RO', 'yxia', 'yxia', GETDATE(), GETDATE())
END
GO
/* Yi 09262023 end */

/* ronald 09272023*/
If(NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsIDSActionMassAddOn'))
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('PMS', 'IsIDSActionMassAddOn', 'yes', 'yes/no? has IDS Action mass add from related cases/IDS mass copy?')
END
GO


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
   @InvId int=0,
   @Ids as TVP_AppInvId readonly,
   @CreatedBy nvarchar(20)
)
As	
Begin
    Declare @Priorities as Table(InvId int,Country varchar(5),AppNumber nvarchar(20),FilDate datetime2(7))
	Declare @Tmp as Table(AppId int,RelatedAppId int, RelatedCaseNumber varchar(25), RelatedCountry varchar(5),RelatedSubCase nvarchar(8), 
	       RelatedPatNumber nvarchar(20),RelatedPubNumber nvarchar(20),RelatedActiveSwitch bit, ActiveSwitch bit,RelatedCaseType varchar(3),CaseType varchar(3),Country varchar(5))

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
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country 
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
	   Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
       Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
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
		Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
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
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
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
		Select * Into #tmp From @Tmp Where Country='US' and RelatedCountry='US' and CaseType <> 'PRO' and RelatedCaseType <> 'PRO' And ActiveSwitch=1 and RelatedActiveSwitch=1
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

            Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
            Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,tmp.ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
			replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp2.RelatedCaseNumber),'{Country}',tmp2.RelatedCountry),'{SubCase}',tmp2.RelatedSubCase)
	        From #tmp2 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			Cross Apply(Select Top 1 RelatedCaseNumber,RelatedCountry,RelatedSubCase From #tmp Where #tmp.AppId=tmp.AppId) tmp2
			Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=tmp.ActionType and hdr.BaseDate=@BaseDate) 
	
	        IF @@RowCount > 0
				Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
				Select Distinct hdr.ActId, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
				p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
				Inner Join  #tmp2 tmp on tmp.AppId=hdr.AppId and tmp.ActionType=hdr.ActionType
				Cross apply (Select * From tblPatActionParameter ap Where ap.ActionTypeId=tmp.ActionTypeId) p
				Where  hdr.BaseDate=@BaseDate 
		End
	End

    If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSMassCopyOn' And OptionValue in ('yes','true','1')) 
    Begin
          Select t1.AppId, rc.RelatedAppId, related.CaseNumber, related.Country,related.SubCase,'Cited' as MatchTypeUsed,related.PatNumber, related.IssDate,
		  related.PubNumber, related.PubDate,invtr.Inventor Into #tmp3 From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId 
		  Inner Join tblPatCountryApplication related on related.AppId=rc.RelatedAppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus Inner Join 
		  tblPatApplicationStatus st2 on st2.ApplicationStatus=related.ApplicationStatus
		  Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=related.AppId Order By invtrApp.OrderOfEntry) invtr
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1
		  and related.Country='US' and related.CaseType <> 'PRO' and st2.ActiveSwitch=1 and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedAppId=rc.RelatedAppId)
         
		  Insert Into #tmp3(AppId,RelatedAppId,CaseNumber,Country, SubCase,MatchTypeUsed,PatNumber)
          Select t1.AppId, rc.RelatedAppId, rc.RelatedCaseNumber, rc.RelatedCountry,rc.RelatedSubCase,'Cited' as MatchTypeUsed,rc.RelatedPatNumber
		  From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus 
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and (rc.RelatedAppId is null or rc.RelatedAppId=0)
		  and rc.RelatedCountry='US' and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedCountry=rc.RelatedCountry and ids.RelatedPatNumber=rc.RelatedPatNumber)

		  If Exists(Select 1 From #tmp3)
		  Begin
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select AppId, RelatedAppId, CaseNumber, Country,SubCase,MatchTypeUsed, PatNumber,IssDate,PubNumber, PubDate,Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3
			
			--other side
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select tmp.RelatedAppId, ca.AppId, ca.CaseNumber, ca.Country,ca.SubCase,MatchTypeUsed, ca.PatNumber,ca.IssDate,ca.PubNumber, ca.PubDate,invtr.Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
				 Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=tmp.RelatedAppId Order By invtrApp.OrderOfEntry) invtr

		     --in case no File IDS action was added above (workflow)
		     If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1'))  
		     Begin
				Declare @ActionType varchar(60)
				Select @ActionType = OptionValue from tblpuboptions where OptionKey='PMS' and OptionSubkey='IDSCopyActionToGenerate'
				If @ActionType is null or @ActionType=''
				  Set @ActionType = 'File IDS'

				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.ActId, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
					Inner Join  #tmp3 tmp on tmp.AppId=hdr.AppId and hdr.ActionType=@ActionType And hdr.BaseDate=@BaseDate 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p

                --other side
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.RelatedAppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.ActId, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
					Inner Join  #tmp3 tmp on tmp.RelatedAppId=hdr.AppId and hdr.ActionType=@ActionType And hdr.BaseDate=@BaseDate 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p
             End 
		   End

    End
   --add existing members to newly added (not necessary because of the relationship? -  appid and relatedappid (will display double on screen))

End
go
/* ronald 09272023 end */

/* jack 09282023 start */
CREATE OR ALTER                                                     PROCEDURE [dbo].[procWebPatCountryApplicationPrintScreen]
	(	 
		@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @PrintInventors bit = 1
		, @PrintAssignments bit = 1
		, @PrintPriorities bit = 1
		, @PrintGenDocs bit = 1
		, @PrintCosts bit = 1
		, @PrintDesCountries bit = 1
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @PrintActions bit = 1
		, @PrintActionsAll bit = 0
		, @PrintDueDateRemarks bit=0
		, @PrintRelatedMatter bit = 1
		, @PrintRelatedTrademark bit = 1
		, @PrintProducts bit = 0
		, @PrintSubjectMatters bit = 0
		, @PrintRelatedCases bit = 0
		, @PrintIDS bit = 0
		, @PrintLicensee bit = 0
		, @PrintTerminalDisclamer bit = 0
		, @PrintMap bit = 0
		, @PrintCustomFields bit = 0
	    , @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
		)
AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
	Declare @SettingCurrencyFormat varchar(max) 
	Declare @RecordDelimiter varchar(max) 
	Declare @FieldDelimiter varchar(max) 

	If @ReportFormat = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @SettingCurrencyFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportCurrencyFormat')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @ExportControl bit
	SELECT @ExportControl = CONVERT(bit, COALESCE(JSON_VALUE([t0].[Settings], '$.RestrictExportControl'), 'True'))
	FROM [tblCPiUsers] AS [t] 
	LEFT JOIN ( 
	SELECT [UserId], [Settings] 
	FROM [tblCPiUserSettings] [t1] 
	LEFT JOIN [tblCPiSettings] AS [t2] ON [t1].[SettingId] = [t2].[Id] 
	WHERE ([t2].[Name] = N'UserAccountSettings') 
	) AS [t0] ON [t].[Id] = [t0].[UserId]
	Where [t].[Id] = @UserID

	if exists(SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='IsExportControlOn' And OptionValue='no')
	Begin 
		set @ExportControl = 0
	End

	--Begin
	--	Set @ExportControl = Case When Exists(
	--	SELECT 1 FROM
	--	(SELECT id, name, value FROM dbo.fnSplitJson2(
	--	(SELECT [Settings] = ISNULL(REPLACE([Settings],'-','_'),'')
	--	FROM [tblCPiUserSettings] [t1] 
	--	INNER JOIN [tblCPiSettings] [t2] on t1.SettingId=t2.Id
	--	WHERE ([t2].[Name] = N'UserAccountSettings') AND [t1].UserId = @UserID) ,NULL)) AS setting where name='RestrictExportControl' and value = 'true')
	--	Then 1 Else 0 End
	--End

	Declare @RespOfficeP_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	SET @RespOfficeP_IsOn = 0
	ELSE
	Select @RespOfficeP_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Patent'

    Declare @RespOfficeFilterP table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeP_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterP Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent'
	End	
	
	Declare @IsLimitedUserP bit

	if @RespOfficeP_IsOn = 0
	set @IsLimitedUserP = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserP = 0

	Declare @IndicatorColorEnabled bit

	Set @IndicatorColorEnabled = Case When Exists(
	SELECT 1 FROM
	(SELECT id, name, value FROM dbo.fnSplitJson2(
	(SELECT [Settings] = REPLACE([Settings],'-','_')	
	FROM [tblCPiSystemSettings] [t1] 
	INNER JOIN [tblCPiSettings] [t2] on t1.SettingId=t2.Id
	WHERE ([t2].[Name] = N'ActionIndicator')) ,NULL)) AS setting where name='Enabled' and value = 'true')
	Then 1 Else 0 End

	SELECT id, name, value 
	INTO #TempIndicatorColor
	FROM dbo.fnSplitJson2(
	(SELECT value From
	(SELECT id, name, value FROM dbo.fnSplitJson2(
	(SELECT [Settings] = REPLACE([Settings],'-','_')	
	FROM [tblCPiSystemSettings] [t1] 
	INNER JOIN [tblCPiSettings] [t2] on t1.SettingId=t2.Id
	WHERE ([t2].[Name] = N'ActionIndicator')) ,NULL)) AS setting
	Where name='Colors'
	), null
	) where @IndicatorColorEnabled = 1

	DECLARE @t TABLE ([AppId] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([AppId])
	SELECT DISTINCT [ca].[AppId]
	FROM [tblPatCountryApplication] [ca] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ca].[AppId] = [t].[Id] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY CA_CaseNumber, CA_CountryName, CA_SubCase) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY CA_CaseNumber, CA_CountryName, CA_SubCase ORDER BY 
				MainTable.CA_CaseNumber, MainTable.CA_CountryName, MainTable.CA_SubCase
				, TD_AppID desc, Pri_AppID desc, Act_AppID desc, Cost_AppID desc, [Rel_AppID] desc, Rt_AppId desc, RelMat_AppID desc, Lic_AppID desc, Ass_AppID desc, IDS_AppID desc, Npl_AppID desc, Gen_AppID desc, Cf_AppId desc, Img_LinkId desc, Map_AppId  desc
				, TD_OrderOfEntry, Pri_OrderOfEntry, Act_OrderOfEntry, Cost_OrderOfEntry, Rel_OrderOfEntry, Rt_OrderOfEntry, RelMat_OrderOfEntry, Lic_OrderOfEntry, Ass_OrderOfEntry, IDS_OrderOfEntry, Npl_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Img_OrderOfEntry, Map_Country) AS DATA_OrderOfEntry, *
	FROM
	(-- 0 CountryApplication
	SELECT DISTINCT [ca].[InvId] AS CA_InvID, [ca].[AppId] AS CA_AppID, [ca].[CaseNumber] AS CA_CaseNumber, [ca].[Country] AS CA_Country, [c].[CountryName] AS CA_CountryName, [ca].[SubCase] AS CA_SubCase
		, [ca].[OldCaseNumber] AS CA_OldCaseNumber, [ca].[CaseType] AS CA_CaseType
		, [ca].[ApplicationStatus] AS CA_ApplicationStatus, [ca].[ApplicationStatusDate] AS CA_ApplicationStatusDate
		, [ca].[AppNumber] AS CA_AppNumber, [ca].[FilDate] AS CA_FilDate
		, [ca].[PubNumber] AS CA_PubNumber, [ca].[PubDate] AS CA_PubDate
		, [ca].[PatNumber] AS CA_PatNumber, [ca].[IssDate] AS CA_IssDate
		, [ca].[ExpDate] AS CA_ExpDate, [ca].[TaxStartDate] AS CA_TaxStartDate
		, [ca].[ParentAppNumber] AS CA_ParentAppNumber, [ca].[ParentFilDate] AS CA_ParentFilDate
		, [ca].[ParentPatNumber] AS CA_ParentPatNumber, [ca].[ParentIssDate] AS CA_ParentIssDate
		, [ca].[PctNumber] AS CA_PCTNumber, [ca].[PctDate] AS CA_PCTDate
		, [a].[Agent] AS CA_Agent, [a].[AgentName] AS CA_AgentName, [ca].[AgentRef] AS CA_AgentRef
		, [CA_OwnerNames] = 
						   STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
                           WHERE [oa].[AppID] = [ca].[AppID]
                           ORDER BY [oa].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
		, [ca].[AppClientRef] AS CA_AppClientRef
		, [ca].[AppTitle] AS CA_AppTitle
		, [ca].[ParentAppId] AS CA_ParentAppID
		, CASE	WHEN @PrintRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ReportFormat=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],'')) 
		  END AS [CA_Remarks]				
		, [ca].[ConfirmationNumber] AS CA_ConfirmationNumber, [ca].[PatentTermAdj] AS CA_PatentTermAdj, [ca].[TaxSchedule] AS CA_TaxSchedule, [ca].Claim AS CA_Claim
		, [ca].PatNationalNumber AS CA_NationalNumber
		, [ca].[CreatedBy] AS CA_CreatedBy, [ca].[DateCreated] AS CA_DateCreated, [ca].[UpdatedBy] AS CA_UpdatedBy, [ca].[LastUpdate] AS CA_LastUpdate
		
		, [cli].[Client] AS CA_Client, [cli].[Clientname] AS CA_ClientName
		, [i].[FamilyNumber] AS CA_FamilyNumber, [i].[ClientRef] AS CA_ClientRef
		, [ct].[LockPatRecord] AS CA_LockPatRecord
		, [as].[ActiveSwitch] AS CA_ActiveSwitch
		, [cl].[LabelTaxSched] AS [CA_LabelTaxSched]
		, ca.RespOffice AS CA_RespOffice
		, ca.ExportControl AS CA_ExportControl
		, [xa].[isLimitedUser] AS CA_IsLimitedUser
		, [a1].Attorney AS CA_Attorney1,[a2].Attorney AS CA_Attorney2,[a3].Attorney AS CA_Attorney3,[a4].Attorney AS CA_Attorney4,[a5].Attorney AS CA_Attorney5
		, [CA_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, [ca].BillingNumber AS CA_BillingNumber,[ca].Storage AS CA_Storage
		,[ca].TerminalDisclaimer AS CA_TerminalDisclaimer
		--, CA_TerminalDisclaimerNumber = [disclaimer].CaseNumber+'/'+[disclaimer].Country+
		--Case When [disclaimer].SubCase=null Or [disclaimer].SubCase='' Then '' Else '/'+[disclaimer].SubCase End
		--+ '/' + [disclaimer].CaseType
		--, [disclaimer].PatNumber AS CA_DisclaimerPatentNumber
		, CA_PatentScore = ca.PatentScore
		, ca.TrackOne AS CA_TrackOne
		, ca.OtherReferenceNumber AS CA_OtherReferenceNumber 
		, ca.[UnitaryEffectRegDate] AS CA_UnitaryEffectRegDate
        , ca.[UnitaryEffectReqDate] AS CA_UnitaryEffectReqDate
        , ca.[UPCStatus] AS CA_UPCStatus
        , ca.[UPCStatusDate] AS CA_UPCStatusDate
		, CA_ShowUnitaryEffectFields = dbo.fnPatShowUnitaryPatentFields(1, ca.Country, ca.CaseType)
		, CA_ShowUPCStatusFields = dbo. fnPatShowUnitaryPatentFields(2, ca.Country, ca.CaseType)
		, [CA_AppInventors] = CASE WHEN @PrintInventors <> 0 THEN
						   STUFF((SELECT ( '; ' + [ir].[Inventor] )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[AppId] = [ca].[AppId]
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
                          ELSE '' END
		, [CA_Products] = CASE WHEN @PrintProducts <> 0 THEN
								LEFT(STUFF((SELECT ( '; ' + [pp].[ProductName] )
								FROM [tblPatProduct] [p] WITH (NOLOCK)
								INNER JOIN tblPrdProduct pp WITH (NOLOCK) ON p.ProductId = pp.ProductId
								WHERE [p].[AppId] = [ca].[AppId]
        						ORDER BY [p].[OrderOfEntry]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_SubjectMatters] = CASE WHEN @PrintSubjectMatters <> 0 THEN
								LEFT(STUFF((SELECT ( '; ' + [sm].[SubjectMatter] )
								FROM [tblPatSubjectMatter] [sm] WITH (NOLOCK)
								WHERE [sm].[AppId] = [ca].[AppId]
        						ORDER BY [sm].[SubjectMatter]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_DesignatedCountries] = CASE WHEN @PrintDesCountries <> 0 THEN 
							LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
									FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
									WHERE [d].[AppId] = [ca].[AppId]
									ORDER BY [d].[DesCountry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_DefaultImage] = CASE When exists(SELECT [fd].DataKeyValue FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='AppId' AND fd.DataKeyValue=ca.AppId AND [doc].IsDefault=1) THEN 
		(SELECT TOP 1 [fl].DocFileName FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='AppId' AND fd.DataKeyValue=ca.AppId AND [doc].IsDefault=1) Else null END
		, [CA_Priorities] = CASE WHEN @PrintPriorities <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([pri].[Pri_CountryName],'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_AppNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(pri.Pri_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT DISTINCT TOP 100 PERCENT [ca].[AppId] AS Pri_AppID, [i].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, [i].[CaseType] AS Pri_CaseType, [i].[AppNumber] AS Pri_AppNumber, [i].[FilDate] AS Pri_FilDate
								FROM @t [t] 
								INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatPriority] [i] WITH (NOLOCK) ON [i].[InvId] = [ca].[InvId]
								LEFT OUTER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [i].[Country] = [c].[Country]
								) AS pri 
								WHERE [pri].[Pri_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_RelatedCases] = CASE WHEN @PrintRelatedCases <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rc].[Rel_CaseNumber],'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_Country],'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_SubCase],'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_CaseType],'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_ApplicationStatus],'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_PatNumber],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(rc.[Rel_IssDate],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_RelationshipType],'')
								+@FieldDelimiter+' '+ISNULL(rc.[Rel_Remarks],'')
								)
								FROM ( 
								SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [t].[AppId] AS [Rel_AppID]
								, [r].[RelatedCaseNumber] AS [Rel_CaseNumber]
								, [RelatedCountry] AS [Rel_Country]
								, [r].[RelatedSubCase] AS [Rel_SubCase]
								, [r].[RelatedCaseType] AS [Rel_CaseType]
								, [r].[RelatedStatus] AS [Rel_ApplicationStatus]
								, [r].[RelatedPatNumber] AS [Rel_PatNumber]
								, [r].[RelatedIssDate] AS [Rel_IssDate]
								, [r].[RelationshipType] AS [Rel_RelationshipType]
								, [r].[Remarks] AS [Rel_Remarks]
								FROM @t [t]
								INNER JOIN vwPatRelatedCasesUnion r WITH (NOLOCK) ON [r].[AppIDConnect] = [t].[AppId]
								) AS rc 
								WHERE [rc].[Rel_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Actions] = CASE WHEN @PrintActions <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([act].[Act_ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(act.Act_DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_DueDateAttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(act.Act_DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([act].[Act_Remarks],'') END
								)
								FROM ( 
								SELECT     TOP 100 PERCENT [a].[ActId] AS Act_ActID, [a].[AppId] AS Act_AppID, [a].[CaseNumber] AS Act_CaseNumber, [a].[Country] AS Act_Country, [a].[SubCase] AS Act_SubCase
								, [a].[ActionType] AS Act_ActionType, [a].[BaseDate] AS Act_BaseDate, [d].[DueDate] AS Act_DueDate
								, [d].[ActionDue] AS Act_ActionDue, [d].[Indicator] AS Act_Indicator, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName
								, [d].[DateTaken] AS Act_DateTaken, [a].[ResponseDate] AS Act_ResponseDate
								, [att].[Attorney] AS Act_Responsible, [d].[Remarks] AS Act_Remarks, [d].[DDId] AS Act_DDID, [d].[LastUpdate] AS Act_LastUpdate
								FROM  @t [t]
								INNER JOIN [dbo].[tblPatActionDue] [a] WITH (NOLOCK) ON [a].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatDueDate] [d] WITH (NOLOCK) ON [a].[ActId] = [d].[ActId]
								LEFT JOIN [tblAttorney] [att] WITH (NOLOCK) ON [a].ResponsibleID=[att].AttorneyID
								left join tblAttorney atty WITH (NOLOCK) on d.AttorneyID=atty.AttorneyID
								WHERE ((@PrintActions <> 0 AND [d].[DateTaken] IS NULL) OR @PrintActionsAll <> 0)
								ORDER BY [d].[DueDate], [d].[ActionDue]
								) AS act 
								WHERE [act].[Act_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_TerminalDisclamer] = CASE WHEN @PrintTerminalDisclamer <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([td].[TD_CaseNumber],'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_Country,'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_PatNumber,'')
								+ @FieldDelimiter+' '+ISNULL(FORMAT([td].TD_ExpDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT     TOP 100 PERCENT [t].[AppId] AS TD_AppID, [td].[TerminalDisclaimerAppId] AS TD_TerminalDisclaimerAppId
								, [tca].[CaseNumber] AS TD_CaseNumber, [tca].[Country] AS TD_Country, [tca].[SubCase] AS TD_SubCase
								, [tca].[CaseType] AS TD_CaseType, [tca].[PatNumber] AS TD_PatNumber, [tca].[ExpDate] AS TD_ExpDate
								, ROW_NUMBER() OVER(PARTITION BY [t].[AppId] ORDER BY [tca].[CaseNumber], [tca].[Country], [tca].[SubCase]) AS TD_OrderOfEntry
								FROM  @t [t]
								INNER JOIN [dbo].[tblPatTerminalDisclaimer] [td] WITH (NOLOCK) ON [td].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatCountryApplication] [tca] WITH (NOLOCK) ON [td].[TerminalDisclaimerAppId] = [tca].[AppId]
								) AS td 
								WHERE [td].[TD_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Assignments] = CASE WHEN @PrintAssignments <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ass].[Ass_AssignmentFrom],'') 
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_AssignmentTo,'')
								+ ISNULL(FORMAT(ass.Ass_AssignmentDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_AssignmentStatus,'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_Reel,'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_Frame,'')
								)
								FROM ( 
								SELECT TOP 100 PERCENT [h].[AppId] AS Ass_AppID
								, [h].[AssignmentFrom]  AS Ass_AssignmentFrom, [h].[AssignmentTo] AS Ass_AssignmentTo, [h].[AssignmentDate] AS Ass_AssignmentDate
								, [h].[Reel]  AS Ass_Reel, [h].[Frame] AS Ass_Frame, [h].[AssignmentStatus] AS Ass_AssignmentStatus
								FROM @t [t]
								INNER JOIN [dbo].[tblPatAssignmentHistory] [h] WITH (NOLOCK) ON [h].[AppId] = [t].[AppId]
								WHERE (@PrintAssignments <> 0) 
									ORDER BY [h].[AssignmentDate], [h].[AssignmentFrom], [h].[AssignmentTo]
								) AS ass 
								WHERE [ass].[Ass_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_CostTrackings] = CASE WHEN @PrintCosts <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ct].[Cost_CostType],'')
								+@FieldDelimiter+' '+ ISNULL([ct].[Cost_InvoiceNumber],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT([ct].[Cost_InvoiceDate],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_PayDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_NetCost,@SettingCurrencyFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT [ct].[AppId] As Cost_AppID, [ct].[CostTrackID] As Cost_CostTractID, [ct].[CostType] As Cost_CostType, [ct].[PayDate] As Cost_PayDate
								, [ct].InvoiceNumber AS Cost_InvoiceNumber
								, [ct].[InvoiceDate] As Cost_InvoiceDate, ([ct].[InvoiceAmount] * [ct].[ExchangeRate]) AS [Cost_NetCost]
								FROM @t [t]
								INNER JOIN [dbo].[tblPatCostTracking] [ct] WITH (NOLOCK) ON [ct].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ct].[AppId] = [ca].[AppId]
								cross apply ( values(
								cast(case when @IsLimitedUserP=1 Then 1
										when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
								) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
								WHERE (@PrintCosts <> 0) and ([xa].[isLimitedUser] = 0) 
								) AS ct
								WHERE ct.[Cost_AppID] = [ca].[AppId]
        						Order by ct.Cost_PayDate, ct.Cost_CostType
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rm].[RelMat_CaseNumberSubCase],'') 
								+@FieldDelimiter+' '+ ISNULL(rm.RelMat_MatterType,'')
								+@FieldDelimiter+' '+ ISNULL(rm.RelMat_MatterTitle,'')
								)
								FROM ( 
								SELECT TOP 100 PERCENT 
								CASE [m].[SubCase] 
								WHEN '' THEN [m].[CaseNumber] 
								ELSE [m].[CaseNumber] + '/' + [m].[SubCase] 
								END AS [RelMat_CaseNumberSubCase]
								, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID
								, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
								FROM @t [t] 
								INNER JOIN [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK) ON [mp].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
								ORDER BY [m].[CaseNumber], [m].[SubCase]
								) AS rm 
								WHERE [rm].[RelMat_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_RelatedTrademarks] = CASE WHEN @PrintRelatedTrademark <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(rt.Rt_CaseNumber,'') 
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_Country,'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_TrademarkName,'')
								)
								FROM ( 
								Select [t].AppId AS Rt_AppId, [tmk].CaseNumber AS Rt_CaseNumber, [tmk].Country AS Rt_Country, [tmk].SubCase AS Rt_SubCase
								, [tmk].CaseType AS Rt_CaseType, [tmk].TrademarkName AS Rt_TrademarkName
								from @t [t]
								Inner join dbo.tblPatRelatedTrademark [rt] WITH (NOLOCK) ON [rt].[AppId] = [t].[AppId]
								Inner join dbo.tblTmkTrademark [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
								) AS rt 
								WHERE rt.Rt_AppId = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_IDS] = CASE WHEN @PrintIDS <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ids].IDS_ReferenceType,'') 
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_RelatedCaseNumber,'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_Country,'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_RelatedPubNumber,'')
								+ ISNULL(FORMAT([ids].IDS_RelatedPubDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_RelatedPatNumber,'')
								+ ISNULL(FORMAT([ids].IDS_RelatedIssDate,@SettingDateFormat,@SettingLanguageCode),'')
								+ ISNULL(FORMAT([ids].IDS_RelatedFilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+ ISNULL(FORMAT([ids].IDS_ReferenceDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								select vwRel.RelatedCasesId AS IDS_RelatedCasesID, vwRel.AppIDConnect As IDS_AppID, Ca.CaseNumber AS IDS_CaseNumber, CA.Country AS IDS_Country, CA.SubCase AS IDS_SubCase, vwRel.RelatedAppID AS IDS_RelatedAppID, 
								vwRel.ActiveSwitch AS IDS_ActiveSwitch,
								vwRel.MatchTypeUsed AS IDS_MatchTypeUsed,
								vwRel.RelatedCaseNumber AS IDS_RelatedCaseNumber, vwRel.RelatedCountry AS IDS_RelatedCountries, vwRel.RelCaseType AS IDS_RelatedCaseType, vwRel.RelatedSubCase AS IDS_RelatedSubCases , 
								vwRel.RelatedAppNumber AS IDS_RelatedAppNumber, vwRel.RelatedFilDate AS IDS_RelatedFilDate, vwRel.RelatedPubNumber AS IDS_RelatedPubNumber, vwRel.RelatedPubDate AS IDS_RelatedPubDate, 
								vwRel.RelatedPatNumber AS IDS_RelatedPatNumber, vwRel.RelatedIssDate AS IDS_RelatedIssDate, 
								vwRel.ReferenceSrc AS IDS_ReferenceSrc, vwRel.ReferenceDate AS IDS_ReferenceDate, vwRel.ReliedUpon AS IDS_ReliedUpon, 
								vwRel.RelatedFirstNamedInventor AS IDS_RelatedFirstNamedInventor, ISNULL(vwRel.Remarks,'') AS IDS_Remarks, 
								vwRel.RelatedDateFiled AS IDS_RelatedDateFiled, vwRel.DocURL AS IDS_DocURL, vwRel.DocTitle AS IDS_DocTitle, 
								vwRel.CreatedBy AS IDS_CreateBy, vwRel.UpdatedBy AS IDS_UpdatedBy, vwRel.DateCreated AS IDS_DateCreated, vwRel.LastUpdate AS IDS_LastUpdate, vwRel.tStamp AS IDS_tStamp,
								CA.CaseType AS IDS_CaseType, CA.ApplicationStatus AS IDS_ApplicationStatus, CA.RespOffice AS IDS_RespOffice, 
								vwRel.RelatedCountry + '-' + IsNull(vwRel.RelatedSubCase, '') AS IDS_CountrySub , CA.InvID AS IDS_InvID, Null AS IDS_ForeignDate	   
								, 0 As IDS_CopyToFamily ----------------------------------14:54
								, CASE MatchTypeUsed
								WHEN 'Cited' THEN 'Reference Cited'			--'lblReferenceCited'
								WHEN 'By' THEN 'Referenced By'				--'lblReferencedBy'
								ELSE 'Related To'						--'lblRelatedTo'
								END AS [IDS_ReferenceType]
								from   @t [t]
								INNER JOIN dbo.tblPatCountryApplication AS CA WITH (NOLOCK) ON [CA].[AppId] = [t].[AppId]
								INNER JOIN dbo.vwPatIDSRelatedCasesUnion AS vwRel WITH (NOLOCK) ON vwRel.AppIDConnect = CA.AppId 
								) AS ids 
								WHERE [ids].[IDS_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_NonPatLiteratureInfo] = CASE WHEN @PrintIDS <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(npl.Npl_NonPatLiteratureInfo,'') 
								+ ISNULL(FORMAT(npl.Npl_RelatedDateFiled,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								select t1.AppId AS Npl_AppID, NonPatLiteratureID AS Npl_NonPatLiteratureID, NonPatLiteratureInfo AS Npl_NonPatLiteratureInfo, DocFilePath AS Npl_DocFilePath, 
								RelatedDateFiled AS Npl_RelatedDateFiled, ReferenceSrc AS Npl_ReferenceSrc, ReferenceDate AS Npl_ReferenceDate, ActiveSwitch AS Npl_ActiveSwitch, 
								Cast(t1.tStamp as Money)  AS Npl_tStamp, fl.FileID AS Npl_FileName
								from @t [t]
								INNER JOIN tblPatAppNonPatLiterature t1 WITH (NOLOCK) ON [t1].[AppId] = [t].[AppId]
								LEFT OUTER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
								LEFT OUTER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								LEFT OUTER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								) AS npl 
								WHERE npl.[Npl_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select logDtl.DataKeyValue As Gen_AppID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[AppId] 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'AppId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'P')
								Union
								Select logMain.DataKeyValue As Gen_AppID, 'Quick Email'  As Gen_DocType, logMain.TemplateName  As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[AppId] And (logMain.DataKey = 'AppId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'P')
								Union
								Select [t].AppId As Gen_AppID, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].AppId And (logMain.DataKey = 'AppId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'P') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE gd.Gen_AppID = [ca].[AppId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Licenses] = CASE WHEN @PrintLicensee <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(lic.Lic_Licensor,'')
								+@FieldDelimiter+' '+ ISNULL(lic.Lic_Licensee,'')
								+@FieldDelimiter+' '+ ISNULL(lic.Lic_LicenseNo,'')
								+ ISNULL(FORMAT(lic.Lic_LincenseStart,@SettingDateFormat,@SettingLanguageCode),'')
								+ ISNULL(FORMAT(lic.Lic_LicenseExpire,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(lic.Lic_LicenseType,'')
								)
								FROM ( 
								select [l].[LicenseeId] AS Lic_LicenseeID
								,[l].[AppId] AS Lic_AppID
								,[l].[Licensee] AS Lic_Licensee
								,[l].[Licensor] AS Lic_Licensor
								,[l].[LicenseNo] AS Lic_LicenseNo
								,[l].[LicenseStart] AS Lic_LincenseStart
								,[l].[LicenseExpire] AS Lic_LicenseExpire
								,[l].[LicenseType] AS Lic_LicenseType
								, [Lic_LicensorLicensee] = isnull([l].[Licensor],'') + '/' + isnull([l].[Licensee],'')
								from @t [t]
								inner join [dbo].[tblPatLicensee] [l] WITH (NOLOCK) ON [l].[AppId] = [t].[AppId]
								) AS lic 
								WHERE lic.Lic_AppID = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[AppId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ca.[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_CustomFieldsLabel] = CASE WHEN @PrintCustomFields <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([ColumnLabel],''))
								FROM [dbo].[tblSysCustomFieldSetting] [i] WITH (NOLOCK) 
								WHERE TableName = 'tblPatCountryApplication' AND [Visible] = 1
								Order by OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_CustomFields] = CASE WHEN @PrintCustomFields <> 0 AND @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + 
								CASE WHEN Cf_DataType = 'String' THEN 
								ISNULL([cfs].[Cf_ColumnValue],'')
									WHEN Cf_DataType = 'Date' THEN ISNULL(FORMAT(convert(datetime2, [cfs].[Cf_ColumnValue]),@SettingDateFormat,@SettingLanguageCode),'')
									WHEN Cf_DataType = 'Boolean' THEN IIF(ISNULL(convert(bit ,[cfs].[Cf_ColumnValue]),'') <> 0, 'Yes','No')
									END
								)
								FROM ( 
								SELECT unpvt.AppId AS Cf_AppId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
								, ROW_NUMBER() OVER(PARTITION BY [unpvt].[AppId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
								[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
								INNER JOIN
								(SELECT AppId, [ColumnName], [ColumnValue]  
								FROM   
								(SELECT AppId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
								, convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
								FROM [tblPatCountryApplication] WITH (NOLOCK) WHERE AppId in (SELECT AppId FROM @t)) p  
								UNPIVOT  
								([ColumnValue] FOR [ColumnName] IN   
								(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6)  
								)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatCountryApplication' AND Visible = 1 AND @PrintCustomFields = 1
								) AS cfs
								WHERE cfs.[Cf_AppId] = [ca].[AppId]
								Order by cfs.Cf_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [vwPatCountryApplicationWithScore] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
	INNER JOIN  [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	INNER JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
	INNER JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	--LEFT JOIN [tblPatCountryApplication] [disclaimer] WITH (NOLOCK) ON [ca].[TerminalDisclaimerAppId] = [disclaimer].[AppId]
	LEFT JOIN [tblPatCaseType] [ct] WITH (NOLOCK) ON [ca].[CaseType] = [ct].[CaseType]
	LEFT JOIN [tblPatCountryLaw] [cl] WITH (NOLOCK) ON [ca].[CaseType] = [cl].[CaseType] AND [ca].[Country] = [cl].[Country]
	LEFT JOIN [tblClient] [cli] WITH (NOLOCK) ON [i].[ClientID] = [cli].[ClientID]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ca].[AgentID] = [a].[AgentID]
	LEFT JOIN [tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)
		) AS MainTable

	LEFT JOIN
	(select DATA_AppID = CASE WHEN [Rel_AppID] IS NOT null THEN [Rel_AppID]
								WHEN Act_AppID IS NOT null THEN Act_AppID
								WHEN TD_AppID IS NOT null THEN TD_AppID
								WHEN Ass_AppID IS NOT null THEN Ass_AppID
								WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
								WHEN Pri_AppID IS NOT null THEN Pri_AppID
								WHEN Gen_AppID IS NOT null THEN Gen_AppID
								WHEN Cost_AppID IS NOT null THEN Cost_AppID
								WHEN RelMat_AppID IS NOT null THEN RelMat_AppID
								WHEN IDS_AppID IS NOT null THEN IDS_AppID
								WHEN Npl_AppID IS NOT null THEN Npl_AppID
								WHEN Lic_AppID IS NOT null THEN Lic_AppID
								WHEN Rt_AppId IS NOT null THEN Rt_AppId
								WHEN Map_AppId IS NOT null THEN Map_AppId
								WHEN Cf_AppId IS NOT null THEN Cf_AppId
					 END
	, * from
	(--2 RelatedCases
	SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [t].[AppId] AS [Rel_AppID]
		, [r].[RelatedCaseNumber] AS [Rel_CaseNumber]
		, [RelatedCountry] AS [Rel_Country]
		, [r].[RelatedSubCase] AS [Rel_SubCase]
		, [r].[RelatedCaseType] AS [Rel_CaseType]
		, [r].[RelatedStatus] AS [Rel_ApplicationStatus]
		, [r].[RelatedPatNumber] AS [Rel_PatNumber]
		, [r].[RelatedIssDate] AS [Rel_IssDate]
		, [r].[RelationshipType] AS [Rel_RelationshipType]
		, [r].[Remarks] AS [Rel_Remarks]
		, ROW_NUMBER() OVER(PARTITION BY [t].[AppId] ORDER BY [r].[RelatedCaseNumber], [RelatedCountry], [r].[RelatedSubCase]) AS Rel_OrderOfEntry
	FROM @t [t]
	INNER JOIN vwPatRelatedCasesUnion r WITH (NOLOCK) ON [r].[AppIDConnect] = [t].[AppId]
	WHERE @PrintRelatedCases <> 0   AND @ReportFormat<>1
	) AS RelatedCases

		FULL OUTER JOIN
	
	(--3 ActionsDue
	SELECT     TOP 100 PERCENT [a].[ActId] AS Act_ActID, [a].[AppId] AS Act_AppID, [a].[CaseNumber] AS Act_CaseNumber, [a].[Country] AS Act_Country, [a].[SubCase] AS Act_SubCase
		, [a].[ActionType] AS Act_ActionType, [a].[BaseDate] AS Act_BaseDate, [d].[DueDate] AS Act_DueDate
		, [d].[ActionDue] AS Act_ActionDue, [d].[Indicator] AS Act_Indicator, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName
		, [d].[DateTaken] AS Act_DateTaken, [a].[ResponseDate] AS Act_ResponseDate
		, [att].[Attorney] AS Act_Responsible, [d].[Remarks] AS Act_Remarks, [d].[DDId] AS Act_DDID, [d].[LastUpdate] AS Act_LastUpdate
		, ISNULL(ic.value, '#ffffff') AS Act_IndicatorColor
		, ROW_NUMBER() OVER(PARTITION BY [a].[AppId] ORDER BY [d].[DueDate] ASC, [d].[ActionDue]) AS Act_OrderOfEntry
	FROM  @t [t]
	INNER JOIN [dbo].[tblPatActionDue] [a] WITH (NOLOCK) ON [a].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatDueDate] [d] WITH (NOLOCK) ON [a].[ActId] = [d].[ActId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(d.Indicator, substring(d.Indicator, patindex('%[^a-zA-Z0-9]%', d.Indicator), 1), '_')
	LEFT JOIN [tblAttorney] [att] WITH (NOLOCK) ON [a].ResponsibleID=[att].AttorneyID
	left join tblAttorney atty WITH (NOLOCK) on d.AttorneyID=atty.AttorneyID
	WHERE ((@PrintActions <> 0 AND [d].[DateTaken] IS NULL) OR @PrintActionsAll <> 0) AND @ReportFormat<>1
	ORDER BY [d].[DueDate], [d].[ActionDue]
	) AS ActionDue

		ON 1=0

		FULL OUTER JOIN
	
	(--3 TerminalDisclamer
	SELECT     TOP 100 PERCENT [t].[AppId] AS TD_AppID, [td].[TerminalDisclaimerAppId] AS TD_TerminalDisclaimerAppId
	    , [tca].[CaseNumber] AS TD_CaseNumber, [tca].[Country] AS TD_Country, [tca].[SubCase] AS TD_SubCase
		, [tca].[CaseType] AS TD_CaseType, [tca].[PatNumber] AS TD_PatNumber, [tca].[ExpDate] AS TD_ExpDate
		, ROW_NUMBER() OVER(PARTITION BY [t].[AppId] ORDER BY [tca].[CaseNumber], [tca].[Country], [tca].[SubCase]) AS TD_OrderOfEntry
	FROM  @t [t]
	INNER JOIN [dbo].[tblPatTerminalDisclaimer] [td] WITH (NOLOCK) ON [td].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatCountryApplication] [tca] WITH (NOLOCK) ON [td].[TerminalDisclaimerAppId] = [tca].[AppId]
	WHERE @PrintTerminalDisclamer <> 0 AND @ReportFormat<>1
	) AS TerminalDisclamer

		ON 1=0
		FULL OUTER JOIN


	--4 AssignmentHistory [dbo].[vwPatCtryApp_AssignHistory]    
	(SELECT TOP 100 PERCENT [h].[AppId] AS Ass_AppID
		, [h].[AssignmentFrom]  AS Ass_AssignmentFrom, [h].[AssignmentTo] AS Ass_AssignmentTo, [h].[AssignmentDate] AS Ass_AssignmentDate
		, [h].[Reel]  AS Ass_Reel, [h].[Frame] AS Ass_Frame, [h].[AssignmentStatus] AS Ass_AssignmentStatus
		, ROW_NUMBER() OVER(PARTITION BY [h].[AppId] ORDER BY [h].[AssignmentDate], [h].[AssignmentFrom], [h].[AssignmentTo], [h].[Reel], [h].[Frame]) AS Ass_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblPatAssignmentHistory] [h] WITH (NOLOCK) ON [h].[AppId] = [t].[AppId]
	WHERE (@PrintAssignments <> 0)  AND @ReportFormat<>1
	ORDER BY [h].[AssignmentDate], [h].[AssignmentFrom], [h].[AssignmentTo]) AS Assignment

		ON 1=0
		FULL OUTER JOIN


	--5 ImagesApp [dbo].[vwPatImageApp]    
	--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.AppId order by fl.FileId) as RowNumber, t.AppId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
	--	INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	--	INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	--	WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
	--	) AS SourceTable
	--	) AS T3
	--	PIVOT
	--	(
	--	max(ImageFile)
	--	FOR RowNumber IN ([0],[1],[2],[3],[4])
	--	) AS PivotTable
	--	) AS ImageTable
	--	INNER JOIN 
	--	(
	--	SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
	--	FROM
	--	(
	--	SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageTitle = doc.DocName
	--	, ROW_NUMBER() over (partition by t.AppId order by fl.FileId) as RowNumber, t.AppId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
	--	INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	--	INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	--	WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
	--	) AS SourceTable
	--	) AS T3
	--	PIVOT
	--	(
	--	max(ImageTitle)
	--	FOR RowNumber IN ([0],[1],[2],[3],[4])
	--	) AS PivotTable
	--	) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
	--	) AS Images

		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.AppId order by fl.FileId) - 1 as Img_OrderOfEntry, t.AppId AS Img_LinkId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

		ON 1=0
		FULL OUTER JOIN

	(--7 PriorityCountry  [dbo].[vwPatInvPriorityCountry]    
	SELECT DISTINCT TOP 100 PERCENT [ca].[AppId] AS Pri_AppID, [i].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, [i].[CaseType] AS Pri_CaseType, [i].[AppNumber] AS Pri_AppNumber, [i].[FilDate] AS Pri_FilDate
	, ROW_NUMBER() OVER(PARTITION BY [ca].[AppId] ORDER BY [i].[FilDate], [c].[CountryName], [i].[CaseType]) AS Pri_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatPriority] [i] WITH (NOLOCK) ON [i].[InvId] = [ca].[InvId]
	LEFT OUTER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [i].[Country] = [c].[Country]
	WHERE (@PrintPriorities <> 0) AND @ReportFormat<>1
	) AS PriorityCountry
	ON 1=0
		FULL OUTER JOIN
	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_AppID ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(--8 GenDoc  
	Select logDtl.DataKeyValue As Gen_AppID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[AppId] 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'AppId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ReportFormat<>1
	Union
	Select logMain.DataKeyValue As Gen_AppID, 'Quick Email'  As Gen_DocType, logMain.TemplateName  As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[AppId] And (logMain.DataKey = 'AppId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ReportFormat<>1
	Union
	Select [t].AppId As Gen_AppID, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].AppId And (logMain.DataKey = 'AppId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ReportFormat<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GenDoc
	) AS GenDocTable
	ON 1=0
		FULL OUTER JOIN
	

	(SELECT *, MAX(Cost_OrderOfEntry) OVER(PARTITION BY Cost_AppID) AS Cost_MaxOrderOfEntry
		, SUM([Cost_NetCost]) OVER(PARTITION BY Cost_AppID) AS Cost_SumNetCost
	FROM
	(--9 CostTracking  [dbo].[vwPatCtryApp_CostTracking]    
	SELECT [ct].[AppId] As Cost_AppID, [ct].[CostTrackID] As Cost_CostTractID, [ct].[CostType] As Cost_CostType, [ct].[PayDate] As Cost_PayDate
		, [ct].InvoiceNumber AS Cost_InvoiceNumber
		, [ct].[InvoiceDate] As Cost_InvoiceDate, ([ct].[InvoiceAmount] * [ct].[ExchangeRate]) AS [Cost_NetCost]
		, ROW_NUMBER() OVER(PARTITION BY [ct].[AppId] ORDER BY [ct].[PayDate], [ct].[CostType]) AS Cost_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblPatCostTracking] [ct] WITH (NOLOCK) ON [ct].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ct].[AppId] = [ca].[AppId]
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
	WHERE (@PrintCosts <> 0) and ([xa].[isLimitedUser] = 0)  AND @ReportFormat<>1
	) AS CostTracking
	) AS CostTrackingTable
	ON 1=0
		FULL OUTER JOIN

	
	(--10 RelatedMatter [dbo].[vwPatMatter]    
	SELECT TOP 100 PERCENT 
		CASE [m].[SubCase] 
			WHEN '' THEN [m].[CaseNumber] 
			ELSE [m].[CaseNumber] + '/' + [m].[SubCase] 
		END AS [RelMat_CaseNumberSubCase]
		, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID
		, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
		, ROW_NUMBER() OVER(PARTITION BY [mp].[AppID] ORDER BY [mp].[CaseNumber], [mp].[Country], [mp].[SubCase]) AS RelMat_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK) ON [mp].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
	WHERE (@PrintRelatedMatter <> 0) AND @ReportFormat<>1
	ORDER BY [m].[CaseNumber], [m].[SubCase]) AS RelatedMatter

	ON 1=0
		FULL OUTER JOIN


	(--11 IDS
	select vwRel.RelatedCasesId AS IDS_RelatedCasesID, vwRel.AppIDConnect As IDS_AppID, Ca.CaseNumber AS IDS_CaseNumber, CA.Country AS IDS_Country, CA.SubCase AS IDS_SubCase, vwRel.RelatedAppID AS IDS_RelatedAppID, 
	vwRel.ActiveSwitch AS IDS_ActiveSwitch,  ----------------------------------
	   vwRel.MatchTypeUsed AS IDS_MatchTypeUsed, --------------------------------------
	   vwRel.RelatedCaseNumber AS IDS_RelatedCaseNumber, vwRel.RelatedCountry AS IDS_RelatedCountries, vwRel.RelCaseType AS IDS_RelatedCaseType, vwRel.RelatedSubCase AS IDS_RelatedSubCases , 
	   vwRel.RelatedAppNumber AS IDS_RelatedAppNumber, vwRel.RelatedFilDate AS IDS_RelatedFilDate, vwRel.RelatedPubNumber AS IDS_RelatedPubNumber, vwRel.RelatedPubDate AS IDS_RelatedPubDate, 
	   vwRel.RelatedPatNumber AS IDS_RelatedPatNumber, vwRel.RelatedIssDate AS IDS_RelatedIssDate, 
	   vwRel.ReferenceSrc AS IDS_ReferenceSrc, vwRel.ReferenceDate AS IDS_ReferenceDate, vwRel.ReliedUpon AS IDS_ReliedUpon, --------------------------------------
	   vwRel.RelatedFirstNamedInventor AS IDS_RelatedFirstNamedInventor, ISNULL(vwRel.Remarks,'') AS IDS_Remarks, 
	   vwRel.RelatedDateFiled AS IDS_RelatedDateFiled, vwRel.DocURL AS IDS_DocURL, vwRel.DocTitle AS IDS_DocTitle,  -------------------------------------------
	   vwRel.CreatedBy AS IDS_CreateBy, vwRel.UpdatedBy AS IDS_UpdatedBy, vwRel.DateCreated AS IDS_DateCreated, vwRel.LastUpdate AS IDS_LastUpdate, vwRel.tStamp AS IDS_tStamp,
	   CA.CaseType AS IDS_CaseType, CA.ApplicationStatus AS IDS_ApplicationStatus, CA.RespOffice AS IDS_RespOffice, 
	   vwRel.RelatedCountry + '-' + IsNull(vwRel.RelatedSubCase, '') AS IDS_CountrySub , CA.InvID AS IDS_InvID, Null AS IDS_ForeignDate	   
	   , 0 As IDS_CopyToFamily ----------------------------------14:54
	   , CASE MatchTypeUsed
			WHEN 'Cited' THEN 'Reference Cited'			--'lblReferenceCited'
			WHEN 'By' THEN 'Referenced By'				--'lblReferencedBy'
			ELSE 'Related To'						--'lblRelatedTo'
		END AS [IDS_ReferenceType]
		, ROW_NUMBER() OVER(PARTITION BY vwRel.AppIDConnect ORDER BY vwRel.RelatedCaseNumber, vwRel.RelatedCountry, vwRel.RelatedSubCase) AS IDS_OrderOfEntry
	from   @t [t]
	INNER JOIN dbo.tblPatCountryApplication AS CA WITH (NOLOCK) ON [CA].[AppId] = [t].[AppId]
	INNER JOIN dbo.vwPatIDSRelatedCasesUnion AS vwRel WITH (NOLOCK) ON vwRel.AppIDConnect = CA.AppId 
	WHERE (@PrintIDS <> 0) AND @ReportFormat<>1
	) AS IDS

	ON 1=0
		FULL OUTER JOIN
			
	(--12 NonPatLiterature			
	select t1.AppId AS Npl_AppID, NonPatLiteratureID AS Npl_NonPatLiteratureID, NonPatLiteratureInfo AS Npl_NonPatLiteratureInfo, DocFilePath AS Npl_DocFilePath, 
		RelatedDateFiled AS Npl_RelatedDateFiled, ReferenceSrc AS Npl_ReferenceSrc, ReferenceDate AS Npl_ReferenceDate, ActiveSwitch AS Npl_ActiveSwitch, 
		Cast(t1.tStamp as Money)  AS Npl_tStamp, fl.FileID AS Npl_FileName
		, ROW_NUMBER() OVER(PARTITION BY t1.AppId ORDER BY NonPatLiteratureInfo) AS Npl_OrderOfEntry
	from @t [t]
	INNER JOIN tblPatAppNonPatLiterature t1 WITH (NOLOCK) ON [t1].[AppId] = [t].[AppId]
	LEFT OUTER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
	LEFT OUTER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	LEFT OUTER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	WHERE (@PrintIDS <> 0) AND @ReportFormat<>1
	) AS NonPatLiterature

	ON 1=0
		FULL OUTER JOIN			


	(-- 13 Licensee
	select [l].[LicenseeId] AS Lic_LicenseeID
		  ,[l].[AppId] AS Lic_AppID
		  ,[l].[Licensee] AS Lic_Licensee
		  ,[l].[Licensor] AS Lic_Licensor
		  ,[l].[LicenseNo] AS Lic_LicenseNo
		  ,[l].[LicenseStart] AS Lic_LincenseStart
		  ,[l].[LicenseExpire] AS Lic_LicenseExpire
		  ,[l].[LicenseType] AS Lic_LicenseType
		  , [Lic_LicensorLicensee] = isnull([l].[Licensor],'') + '/' + isnull([l].[Licensee],'')
		  , ROW_NUMBER() OVER(PARTITION BY [l].[AppId] ORDER BY [l].[LicenseExpire], [l].[Licensee]) AS Lic_OrderOfEntry
	from @t [t]
	inner join [dbo].[tblPatLicensee] [l] WITH (NOLOCK) ON [l].[AppId] = [t].[AppId]
	where (@PrintLicensee <> 0)	 AND @ReportFormat<>1
	) AS Licensee
	
	ON 1=0
	FULL OUTER JOIN	(

	-- 14 Related Trademarks
	Select [t].AppId AS Rt_AppId, [tmk].CaseNumber AS Rt_CaseNumber, [tmk].Country AS Rt_Country, [tmk].SubCase AS Rt_SubCase
	, [tmk].CaseType AS Rt_CaseType, [tmk].TrademarkName AS Rt_TrademarkName
	, ROW_NUMBER() OVER(PARTITION BY [t].AppId ORDER BY [tmk].CaseNumber, [tmk].Country, [tmk].SubCase) AS Rt_OrderOfEntry
	from @t [t]
	Inner join dbo.tblPatRelatedTrademark [rt] WITH (NOLOCK) ON [rt].[AppId] = [t].[AppId]
	Inner join dbo.tblTmkTrademark [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
	where (@PrintRelatedTrademark <> 0) AND @ReportFormat<>1
	) AS RelatedTrademark
	
	ON 1=0
	FULL OUTER JOIN

	(Select AppId AS Map_AppId, Country AS Map_Country
	, Count(Country) AS Map_Count
	FROM
	(
	SELECT [app].AppId, Left(appmap.Country,2) AS Country
	FROM @t [t]
	INNER JOIN dbo.tblPatCountryApplication app WITH (NOLOCK) ON [app].[AppId] = [t].[AppId]
	INNER JOIN dbo.tblPatInvention inv WITH (NOLOCK) ON [app].[InvId]=[inv].[InvId]
	INNER JOIN dbo.tblPatInvention invmap WITH (NOLOCK) ON [inv].[InvId]=[invmap].[InvId] OR [inv].[FamilyNumber]=[invmap].[FamilyNumber]
	INNER JOIN dbo.tblPatCountryApplication appmap WITH (NOLOCK) ON [appmap].[InvId] = [invmap].[InvId]
	WHERE (@PrintMap <> 0) AND @ReportFormat<>1
	) AS MapTable
	Group By AppId, Country
	) AS ApplicationMap

	ON 1=0
	FULL OUTER JOIN


	--5 Custom Fields
	(SELECT unpvt.AppId AS Cf_AppId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
, ROW_NUMBER() OVER(PARTITION BY [unpvt].[AppId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
INNER JOIN
(SELECT AppId, [ColumnName], [ColumnValue]  
FROM   
   (SELECT AppId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
   , convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
   FROM [tblPatCountryApplication] WITH (NOLOCK) WHERE AppId in (SELECT AppId FROM @t)) p  
UNPIVOT  
   ([ColumnValue] FOR [ColumnName] IN   
      (CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6)  
)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatCountryApplication' AND Visible = 1 AND @PrintCustomFields = 1 AND @ReportFormat<>1 
) AS CustomFields

		ON 1=0
	) AS SubTable
	ON MainTable.CA_AppID = SubTable.DATA_AppID
	) AS DataTable
GO



/* jack 09282023 end */

/* ronald 09292023*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

create or ALTER   PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
   @InvId int=0,
   @CopyIDS bit=1,
   @Ids as TVP_AppInvId readonly,
   
   @CreatedBy nvarchar(20)
)
As	
Begin
    Declare @Priorities as Table(InvId int,Country varchar(5),AppNumber nvarchar(20),FilDate datetime2(7))
	Declare @Tmp as Table(AppId int,RelatedAppId int, RelatedCaseNumber varchar(25), RelatedCountry varchar(5),RelatedSubCase nvarchar(8), 
	       RelatedPatNumber nvarchar(20),RelatedPubNumber nvarchar(20),RelatedActiveSwitch bit, ActiveSwitch bit,RelatedCaseType varchar(3),CaseType varchar(3),Country varchar(5))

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
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country 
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
	   Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
       Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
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
		Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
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
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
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
		Select * Into #tmp From @Tmp Where Country='US' and RelatedCountry='US' and CaseType <> 'PRO' and RelatedCaseType <> 'PRO' And ActiveSwitch=1 and RelatedActiveSwitch=1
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

            Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
            Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,tmp.ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
			replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp2.RelatedCaseNumber),'{Country}',tmp2.RelatedCountry),'{SubCase}',tmp2.RelatedSubCase)
	        From #tmp2 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			Cross Apply(Select Top 1 RelatedCaseNumber,RelatedCountry,RelatedSubCase From #tmp Where #tmp.AppId=tmp.AppId) tmp2
			Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=tmp.ActionType and hdr.BaseDate=@BaseDate) 
	
	        IF @@RowCount > 0
				Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
				Select Distinct hdr.ActId, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
				p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
				Inner Join  #tmp2 tmp on tmp.AppId=hdr.AppId and tmp.ActionType=hdr.ActionType
				Cross apply (Select * From tblPatActionParameter ap Where ap.ActionTypeId=tmp.ActionTypeId) p
				Where  hdr.BaseDate=@BaseDate 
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
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1
		  and related.Country='US' and related.CaseType <> 'PRO' and st2.ActiveSwitch=1 and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedAppId=rc.RelatedAppId)
         
		  Insert Into #tmp3(AppId,RelatedAppId,CaseNumber,Country, SubCase,MatchTypeUsed,PatNumber)
          Select t1.AppId, rc.RelatedAppId, rc.RelatedCaseNumber, rc.RelatedCountry,rc.RelatedSubCase,'Cited' as MatchTypeUsed,rc.RelatedPatNumber
		  From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus 
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and (rc.RelatedAppId is null or rc.RelatedAppId=0)
		  and rc.RelatedCountry='US' and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedCountry=rc.RelatedCountry and ids.RelatedPatNumber=rc.RelatedPatNumber)

		  If Exists(Select 1 From #tmp3)
		  Begin
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select AppId, RelatedAppId, CaseNumber, Country,SubCase,MatchTypeUsed, PatNumber,IssDate,PubNumber, PubDate,Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3
			
			--other side
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select tmp.RelatedAppId, ca.AppId, ca.CaseNumber, ca.Country,ca.SubCase,MatchTypeUsed, ca.PatNumber,ca.IssDate,ca.PubNumber, ca.PubDate,invtr.Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
				 Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=tmp.RelatedAppId Order By invtrApp.OrderOfEntry) invtr

		     --in case no File IDS action was added above (workflow)
		     If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1'))  
		     Begin
				Declare @ActionType varchar(60)
				Select @ActionType = OptionValue from tblpuboptions where OptionKey='PMS' and OptionSubkey='IDSCopyActionToGenerate'
				If @ActionType is null or @ActionType=''
				  Set @ActionType = 'File IDS'

				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.ActId, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
					Inner Join  #tmp3 tmp on tmp.AppId=hdr.AppId and hdr.ActionType=@ActionType And hdr.BaseDate=@BaseDate 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p

                --other side
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.RelatedAppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.ActId, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
					Inner Join  #tmp3 tmp on tmp.RelatedAppId=hdr.AppId and hdr.ActionType=@ActionType And hdr.BaseDate=@BaseDate 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p
             End 
		   End

    End
   --add existing members to newly added (not necessary because of the relationship? -  appid and relatedappid (will display double on screen))

End
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procPatAppCopy] (
	@OldAppId int, 
	@NewAppId int, 
	@CreatedBy varchar(20),
	@CopyImages bit,
	@CopyAssignments bit,
	@CopyInventors bit,
	@CopyLicenses bit,
	@CopyOwners bit,
	@CopyCosts bit,
	@CopyIDS bit,
	@CopyRelatedCases bit,
	@CopyRelatedTrademarks bit,
	@CopyInventorAward bit,
	@CopyProducts bit=0,
	@CopyTerminalDisclaimer bit=0
	)
AS

Set NoCount On

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

Begin Try
	Begin Transaction

	If @CopyAssignments=1
	Begin
		Insert Into tblPatAssignmentHistory ( AppID, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatAssignmentHistory WHERE (AppId=@OldAppId)
	END
	If @CopyImages=1
	Begin
	    Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewAppId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder Where SystemType='P' and DataKey='AppId' and DataKeyValue=@OldAppId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport, @CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder Where SystemType='P' and DataKey='AppId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and DataKeyValue=@OldAppId)
	END
 
	If @CopyInventors=1
	Begin
		Delete From tblPatInventorApp Where AppID=@NewAppId --auto added from invention during ctry app save
		Insert Into tblPatInventorApp ( AppID, InventorID, OrderOfEntry, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewAppId, InventorID, OrderOfEntry, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatInventorApp WHERE (AppId=@OldAppId)
	END

	If @CopyLicenses=1
	Begin
		Insert Into tblPatLicensee (AppId, Licensee,Licensor,LicenseNo,LicenseStart,LicenseExpire,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	    Select @NewAppId, licensee.Licensee,licensee.Licensor,licensee.LicenseNo,licensee.LicenseStart,licensee.LicenseExpire,licensee.Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()
	    From tblPatLicensee licensee WHERE (AppId=@OldAppId)
	END

	If @CopyOwners=1
	Begin
	   Delete From tblPatOwnerApp Where AppID=@NewAppId --auto added from invention during ctry app save
	   Insert Into tblPatOwnerApp ( AppId, OwnerID, OrderOfEntry, [Percentage], IsApplicant,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, [owner].OwnerID, [owner].OrderOfEntry, [Percentage], IsApplicant, [owner].Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()	From tblPatOwnerApp [owner] WHERE (AppId=@OldAppId)
	END
	
	If @CopyCosts=1
	Begin
		Insert Into tblPatCostTracking(AppId,CaseNumber,Country,SubCase,CostType,InvoiceDate,InvoiceNumber,InvoiceAmount,PayDate,CurrencyType,ExchangeRate,EuroRate,EuroCost,AgentID,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, ca.CaseNumber,ca.Country,ca.SubCase,ct.CostType,ct.InvoiceDate,ct.InvoiceNumber,ct.InvoiceAmount,ct.PayDate,ct.CurrencyType,ct.ExchangeRate,ct.EuroRate,ct.EuroCost,ct.AgentID,ct.Remarks,@CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatCostTracking ct Cross Apply (Select CaseNumber,Country,SubCase From tblPatCountryApplication ca Where ca.AppId=@NewAppId) ca 
		WHERE (ct.AppId=@OldAppId)
	END
	
	--consider the mass related cases copy from family that was triggered first
	If @CopyIDS=1
	Begin
	    Delete tblPatIDSRelatedCasesInfo Where AppId=@NewAppId
	    Insert Into tblPatIDSRelatedCasesInfo(AppId,GroupArtUnit,Examiner,AttorneyDocketNo,CustomerNo,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, GroupArtUnit,Examiner,AttorneyDocketNo,CustomerNo, @CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatIDSRelatedCasesInfo WHERE (AppId=@OldAppId)

		Insert Into tblPatIDSRelatedCases(AppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate,FileId,DocFilePath,DataSource)           
        Select @NewAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,@CreatedBy,@CreatedBy,getdate(),getdate(),FileId,DocFilePath,DataSource
	    From tblPatIDSRelatedCases ids WHERE (AppId=@OldAppId)
        And not exists(Select 1 From tblPatIDSRelatedCases ids2 Where ids2.AppId=@NewAppId and ids2.RelatedAppId=ids.RelatedAppId and ids2.RelatedCountry=ids.RelatedCountry and 
		 isnull(ids2.RelatedPatNumber,'')=isnull(ids.RelatedPatNumber,'') and isnull(ids2.RelatedPubNumber,'')=isnull(ids.RelatedPubNumber,''))

        Insert Into tblPatAppNonPatLiterature(AppId,NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,CreatedBy,UpdatedBy,DateCreated,LastUpdate,DataSource)
        Select @NewAppId, NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,@CreatedBy, @CreatedBy,getdate(),getdate(),DataSource
	   	From tblPatAppNonPatLiterature i WHERE (AppId=@OldAppId)           
		And Not Exists(Select 1 From tblPatAppNonPatLiterature e Where e.AppId=@NewAppId And e.NonPatLiteratureInfo = i.NonPatLiteratureInfo)

	END

	--consider the mass related cases copy from family that was triggered first
	If @CopyRelatedCases=1
	Begin
	   Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, rc.RelatedAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatAppRelatedCases rc WHERE (AppId=@OldAppId) And rc.RelatedAppId <> @NewAppId
       and not exists(select 1 From tblPatAppRelatedCases rc2 Where rc2.AppId=@NewAppId and isnull(rc2.RelatedAppId,0)=isnull(rc.RelatedAppId,0) and
	   rc2.RelatedCountry=rc.RelatedCountry and isnull(rc2.RelatedPatNumber,'')=isnull(rc.RelatedPatNumber,''))
	   And not exists(select 1 From tblPatAppRelatedCases rc2 Where rc2.AppId=rc.RelatedAppId and rc2.RelatedAppId=@NewAppId and rc2.RelatedAppId > 0)
	END
	
	If @CopyRelatedTrademarks=1
	Begin
		 
	   Insert Into tblPatRelatedTrademark (AppId, TmkId, CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, related.TmkId,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatRelatedTrademark related  WHERE (AppId=@OldAppId)
	END

	If @CopyInventorAward=1
	Begin
		 
	   Insert Into tblPatInventorAppAward(AppId,InventorId,Amount,AwardType,AwardDate,Remarks,AwardCriteriaId,PaymentDate, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select @NewAppId, award.InventorId,award.Amount,award.AwardType,award.AwardDate,award.Remarks,AwardCriteriaId, PaymentDate,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatInventorAppAward award  WHERE (AppId=@OldAppId)
	END

	If @CopyProducts=1
	Begin
	  Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
      Select @NewAppId, prod.ProductId, prod.OrderOfEntry,@CreatedBy,@CreatedBy,getdate(),getdate()
	  From tblPatProduct prod  WHERE (AppId=@OldAppId)
	End

	if @CopyTerminalDisclaimer=1
	Begin
	  Insert Into tblPatTerminalDisclaimer(AppId,TerminalDisclaimerAppId,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
      Select @NewAppId,TerminalDisclaimerAppId,@CreatedBy,@CreatedBy,getdate(),getdate()
      From tblPatTerminalDisclaimer  WHERE (AppId=@OldAppId)           
	End

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'AutoDocketWorkflowStatus' AND Object_ID = Object_ID(N'dbo.tblPatActionDue'))
BEGIN
    ALTER TABLE tblPatActionDue
	ADD  AutoDocketWorkflowStatus varchar(1)
END

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'AutoDocketWorkflowStatus' AND Object_ID = Object_ID(N'dbo.tblTmkActionDue'))
BEGIN
    ALTER TABLE tblTmkActionDue
	ADD  AutoDocketWorkflowStatus varchar(1)
END
go

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER VIEW [dbo].[vwPLPMSDueDate]
as
SELECT t1.AppId,
	t2.ActId,
	t1.CaseNumber,
	t1.Country,
	t1.SubCase,
	t1.ActionType,
	t1.BaseDate,
	t2.ActionDue,
	t2.DueDate,
	t2.Indicator,
	t2.DateTaken,
	t1.ResponseDate,
	t1.AutoDocketWorkflowStatus
FROM tblPatActionDue t1 
	INNER JOIN tblPatDueDate t2 ON t1.ActId = t2.ActId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[procPL_UpdatePMS_Data]
  @JobId int
AS
BEGIN

  Declare @LastUpdate datetime
  Set @LastUpdate = getdate()

  Declare @UserId varchar(20)
  Set @UserId = 'PO'

  Select  pto.AppId AS PMSAppID,
			pto.PLAppID,
			OrderOfEntry,
			pto.CaseNumber,
			pto.SubCase,
			pto.SearchAction,
			pto.ActionType AS PMSActionType,
			pto.ActionDue AS PMSActionDue,
			pto.PMSIndicator,
			pto.Country,
			pto.CaseType,
			pto.BaseDate,
			pto.PTODueDate AS DueDate,
			pto.DateCompleted,
			case when IsNull(pto.Remarks, '') like '' then '' else 'Patent Links Remarks: ' + convert(varchar(1900), pto.Remarks) end as Remarks,
			@JobId as JobId,
			1 as UpdateOK into #tmpPLUpdAction
            From vwPLActionPTO_duedate pto
			Left Join vwPLActionPMS_duedate pms ON (pto.AppId = pms.AppId) 
				AND (pto.ActionType = pms.ActionType) 
				AND (pto.ActionDue = pms.ActionDue)
				AND (pto.BaseDate = pms.BaseDate)
			Inner Join tblPLDLoadJobDataSourceHistory t1 on pto.PLAppId = t1.PLAppId
		Where (t1.JobId = @JobId Or t1.JobId In(Select top 10 JobId From tblPLJob order by JobId desc))
			and t1.Processed = 1 
			and pms.AppId Is Null
			and pto.IncludeUpdate = 1
	
  If Exists(Select 1 From tblPubOptions Where OptionKey='RTS' and OptionSubkey='AutoAddUnMapAIActions' And (OptionValue in ('yes', 'true', '1', '-1')))
  Begin
     Declare @Term int
     Select @Term = cast(OptionValue as int) From tblPubOptions Where OptionKey = 'RTS' And OptionSubKey = 'AutoAddUnMapAIActionsTermMonth'
     Set @Term = IsNull(@Term, 3)

	 Insert Into #tmpPLUpdAction(PMSAppID, pto.PLAppID, OrderOfEntry, pto.CaseNumber,pto.SubCase,pto.SearchAction,PMSActionType,PMSActionDue,pto.PMSIndicator,pto.Country,pto.CaseType, pto.BaseDate,	DueDate, JobId,UpdateOK)
     Select pto.AppID, pto.PLAppID, OrderOfEntry, pto.CaseNumber,pto.SubCase,pto.SearchAction,pto.SearchAction,pto.SearchAction,pto.Indicator,pto.Country,pto.CaseType, pto.BaseDate,	
            DateAdd(MONTH,@Term,pto.BaseDate), JobId, 1
            From vwPLActionPTO_duedate_UnMapAIAction pto
			Left Join vwPLActionPMS_duedate pms ON (pto.AppId = pms.AppId) 
				AND (pto.SearchAction = pms.ActionType) 
				AND (pto.SearchAction = pms.ActionDue)
				AND (pto.BaseDate = pms.BaseDate)
			Inner Join tblPLDLoadJobDataSourceHistory t1 on pto.PLAppId = t1.PLAppId
		Where t1.JobId = @JobId 
			and t1.Processed = 1 
			and pms.AppId Is Null
  End

  --in case AI extraction ran first
  Delete t From #tmpPLUpdAction t Where Exists(Select 1 From tblPatActionDue act Where act.AppId=t.PMSAppID and act.BaseDate=t.BaseDate and act.CreatedBy='PO'
  And act.ActionType In 
  (Select  frActMapPat.PMSActionType  From dbo.tblPLMapActionDueSource AS src 
	Inner Join dbo.tblPLMapActionDocument AS doc ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
	Inner Join dbo.tblFRIFWDocType AS frDocType ON doc.DocumentDescription = frDocType.DocDesc 
	Inner Join tblFRIFWActMap as frActMap on frDocType.DocTypeId=frActMap.DocTypeId
	Inner Join tblFRIFWActMapPat as frActMapPat on frActMap.MapHdrId=frActMapPat.MapHdrId Where (frDocType.IsEnabled = 1))
  )
		
  --date completed (repeating entries considered)
  Update act Set act.DateCompleted = src.DateCompleted From #tmpPLUpdAction act
	Inner Join
	(Select t1.PLAppId, t2.DtnAction, t3.BaseDate, t1.BaseDate as DateCompleted, 
	row_number() Over(Partition By t1.PLAppId, t2.DtnAction, t3.BaseDate Order By t1.BaseDate) as Rank
	 From tblPLSearchAction t1 Inner Join 
	(Select dateSrc.MapCountry, dateSrc.MapSearchAction as SourceAction, dateDtn.MapSearchAction as DtnAction From tblPLMapActionClose cl
		Inner Join tblPLMapActionDueSource dateSrc With (Nolock) on cl.MapSourceId=dateSrc.MapSourceId
		Inner Join tblPLMapActionDueSource dateDtn With (Nolock) on cl.CloseSourceID=dateDtn.MapSourceId) t2 on t1.SearchAction=t2.SourceAction
	Inner Join	tblPLSearchAction t3 With (Nolock) On  t1.PLAppId=t3.PLAppId and t3.SearchAction=t2.DtnAction Where t1.BaseDate >= t3.BaseDate) src
	On act.PLAppId=src.PLAppId and act.SearchAction=src.DtnAction and act.BaseDate=src.BaseDate Where src.Rank=1


  Declare @ActionCutOffMonths varchar(10)
  Select @ActionCutOffMonths = OptionValue From tblPubOptions Where OptionKey = 'RTS' and OptionSubKey = 'ActionCutOffDate'
  Select @ActionCutOffMonths = isnull(@ActionCutOffMonths,6)

  Declare @ActionCutOffDate datetime 
  Set @ActionCutOffDate = dateadd(month, -convert(int, @ActionCutOffMonths), getdate())
		
  --discard actions that are not needed
  If IsDate(@ActionCutOffDate) = 1
	 Delete From #tmpPLUpdAction Where JobId = @JobId and BaseDate < @ActionCutOffDate

  If exists(select 1 from #tmpPLUpdAction)
  Begin
    Declare @Remarks varchar(100)
	Set @Remarks = 'Appended from Public Data - ' + @UserId + ' - ' + convert(char(10), @LastUpdate, 101) 

	Insert Into tblPatActionDue ( AppId, CaseNumber, Country, SubCase, ActionType, 
			ComputerGenerated, IsOfficeAction, BaseDate, CreatedBy, UpdatedBy, DateCreated, LastUpdate, IsElectronic,AutoDocketWorkflowStatus)
	Select distinct t1.PMSAppID,
			t1.CaseNumber,
			t1.Country,
			t1.SubCase,
			t1.PMSActionType,
			0,
			1,
			t1.BaseDate,
			@UserId,
			@UserId,
			@LastUpdate,
			@LastUpdate,
			1,'1'
		From #tmpPLUpdAction t1
			Left Join vwPLPMSDueDate t2 ON t1.PMSAppID = t2.AppId
				AND t1.PMSActionType = t2.ActionType
				AND t1.BaseDate = t2.BaseDate
			LEFT OUTER JOIN tblPatActionDue t3 on t1.PMSAppID = t3.AppId
				AND t1.PMSActionType = t3.ActionType
				AND t1.BaseDate = t3.BaseDate
		WHERE t2.AppID Is Null
			AND t3.AppID is null
			AND t1.JobId = @JobId
		group by 
			t1.PMSAppID,
			t1.CaseNumber,
			t1.Country,
			t1.SubCase,
			t1.PMSActionType,
			t1.BaseDate,
			t1.Remarks

       /*since text datatype doesn't allow usage of distinct, update remarks separately*/
		Update t1
			set Remarks = @remarks + char(13) + char(10) + char(13) + Char(10) + t2.Remarks
		FROM tblPatActionDue t1
			inner join #tmpPLUpdAction t2 on t1.AppId = t2.PMSAppId 
				and t1.ActionType = t2.PMSActionType
				and t1.BaseDate = t2.BaseDate
		WHERE t2.JobId = @JobId
			and t1.LastUpdate = @LastUpdate

		Insert Into  tblPatDueDate (ActId, ActionDue, DueDate, Indicator, DateTaken,IsForVerify,CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		Select Distinct t3.ActId, t1.PMSActionDue, t1.DueDate, t1.PMSIndicator,t1.DateCompleted, 1,@UserId,@UserId,@LastUpdate,@LastUpdate
		From #tmpPLUpdAction t1 
			Left Join vwPLPMSDueDate t2 ON t1.PMSAppID = t2.AppId
				AND t1.PMSActionType = t2.ActionType
				AND t1.BaseDate = t2.BaseDate
				AND t1.PMSActionDue = t2.ActionDue
				AND t1.DueDate = t2.DueDate 
			INNER JOIN tblPatActionDue t3 ON  t1.PMSAppID = t3.AppId
				AND t1.PMSActionType = t3.ActionType
				AND t1.BaseDate = t3.BaseDate
		Where t2.AppId Is Null 
			AND t1.JobId = @JobId


       --close existing actions
       Update t1 Set DateTaken = t2.DateCompleted,t1.ResponseDate=t2.DateCompleted,t1.AutoDocketWorkflowStatus='3'  From vwPLPMSDueDate t1
		Inner Join #tmpPLUpdAction t2 ON t2.PMSAppID = t1.AppID
			AND t2.PMSActionType = t1.ActionType
			AND t2.BaseDate = t1.BaseDate
			AND t2.PMSActionDue = t1.ActionDue
			AND t2.DueDate = t1.DueDate
			AND t2.PMSIndicator = t1.Indicator
	    Where t2.DateCompleted is not null and t1.ResponseDate is null

     Insert Into tblPLUpdLogAction (PMSAppId, PMSActID,	ChangeDate,	PLAppId, CaseType,	SearchAction,BaseDate,	DueDate, DateCompleted,	PMSActionType,
	                                PMSActionDue, PMSCountryLaw, PMSIndicator,UpdateSource,ChangeUserID, UpdateType, UndoUserID, JobId)
     Select Distinct  t1.PMSAppId, t2.ActId, @LastUpdate, t1.PLAppId, t1.CaseType,	t1.SearchAction, t1.BaseDate, t1.DueDate,t1.DateCompleted, t1.PMSActionType,
	        t1.PMSActionDue, 0,	t1.PMSIndicator, 'M', @UserId,	case when t1.DateCompleted is not null then 'U' else 'I' end, '', @JobId
     From #tmpPLUpdAction t1 Inner Join tblPatActionDue t2 ON  t2.AppId = t1.PMSAppId
		  And t2.ActionType = t1.PMSActionType	And t2.BaseDate = t1.BaseDate


  End
 
END
go

/* ronald 09292023 end*/

/* ty 20230929 */

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DocFilePath'
          AND Object_ID = Object_ID(N'dbo.tblPatIDSDownloadWebSvc'))
BEGIN
    ALTER TABLE tblPatIDSDownloadWebSvc
	ADD [DocFilePath] [nvarchar](255) NULL
END
GO

/****** Object:  StoredProcedure [dbo].[procPatIDSSearchCases]    Script Date: 9/29/2023 11:10:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procPatIDSSearchCases](
   @Action int,
   @MaxAttempts int = 5,
   @AppId int=0,
   @RelatedCasesId int=0	
) AS
BEGIN
	Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

	If (@Action=1) Begin

		;WITH cte AS
		(
		   SELECT *,
				 ROW_NUMBER() OVER (PARTITION BY [AppId], [RelatedCasesId] ORDER BY Attempts DESC) AS rn
		   FROM tblPatIDSDownloadWebSvc
		)
		Select Top 100 ids.RelatedCasesID as RelatedCasesId, 
			ids.AppId, 
			SearchStr = ids.RelatedCountry + Case When (ids.RelatedPubNumber Is Not Null And ids.RelatedPubNumber <> '') Then ids.RelatedPubNumber
												When (ids.RelatedPatNumber Is Not Null And ids.RelatedPatNumber <> '') Then ids.RelatedPatNumber
											Else '' End + ids.KindCode,
			ids.KindCode
		FROM tblPatIDSRelatedCases ids 
		--LEFT JOIN tblDocFile f on ids.FileId = f.FileId
		--LEFT JOIN tblPatIDSDownloadWebSvc svc ON ids.RelatedCasesID = svc.RelatedCasesId AND ids.AppId = svc.AppId
		LEFT JOIN cte AS svc ON ids.RelatedCasesID = svc.RelatedCasesId AND ids.AppId = svc.AppId AND svc.rn = 1
		WHERE ((ids.FileId Is Null OR ids.FileId = 0) AND (ids.DocFilePath Is Null Or ids.DocFilePath LIKE ''))		
			And (svc.EntityId Is Null OR svc.Attempts < @MaxAttempts)
			And (ids.RelatedCountry Is Not Null And ids.RelatedCountry <> '')
			And ((ids.RelatedPubNumber Is Not Null And ids.RelatedPubNumber <> '') Or (ids.RelatedPatNumber Is Not Null And ids.RelatedPatNumber <> ''))
			And (ids.KindCode Is Not Null And ids.KindCode <> '')		
		Order by svc.Attempts, ids.AppId		
	End

END
GO

;WITH cte AS
(
	SELECT *,
			ROW_NUMBER() OVER (PARTITION BY [DataType], [SystemType], [TableType], [TableLoader] ORDER BY DataTypeId) AS rn
	FROM tblDataImportType
	WHERE SystemType = 'T' AND TableType = 'TVP_DataImport_TmkImage' AND TableLoader = 'procDataImport_TmkImage'
)
DELETE import
FROM tblDataImportType AS import
INNER JOIN cte AS c ON import.DataTypeId = c.DataTypeId
WHERE c.rn > 1
GO
/* ty 20230929 TGIF*/

/* jay 9/29/2023 begin */
IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademarkWebSvc]') AND name = 'CaseType')
	ALTER TABLE [tblTmkTrademarkWebSvc] ADD [CaseType] [nvarchar](3) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademarkWebSvc]') AND name = 'TrademarkStatus')
	ALTER TABLE [tblTmkTrademarkWebSvc] ADD [TrademarkStatus] [nvarchar](20) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademarkWebSvc]') AND name = 'RespOffice')
	ALTER TABLE [tblTmkTrademarkWebSvc] ADD [RespOffice] [nvarchar](10) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplicationWebSvc]') AND name = 'CaseType')
	ALTER TABLE [tblPatCountryApplicationWebSvc] ADD [CaseType] [nvarchar](3) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplicationWebSvc]') AND name = 'ApplicationStatus')
	ALTER TABLE [tblPatCountryApplicationWebSvc] ADD [ApplicationStatus] [nvarchar](20) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplicationWebSvc]') AND name = 'RespOffice')
	ALTER TABLE [tblPatCountryApplicationWebSvc] ADD [RespOffice] [nvarchar](10) NULL
GO
/* jay 9/29/2023 end */

/* jack 9/29/2023 start */
CREATE OR ALTER                                                                 PROCEDURE [dbo].[procWebTmkCostEstimatorPrintScreen]
	(	 
		@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @LayoutFormat int = 0 --0 Summary/ 1 Details
		, @PrintChart bit = 0
		, @ShowBudget bit = 0
		, @PrintMap bit = 0
	    , @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
		)
AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
	Declare @SettingCurrencyFormat varchar(max) 
	Declare @RecordDelimiter varchar(max) 
	Declare @FieldDelimiter varchar(max) 

	If @ReportFormat = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @SettingCurrencyFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportCurrencyFormat')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @ExportControl bit
	SELECT @ExportControl = CONVERT(bit, COALESCE(JSON_VALUE([t0].[Settings], '$.RestrictExportControl'), 'True'))
	FROM [tblCPiUsers] AS [t] 
	LEFT JOIN ( 
	SELECT [UserId], [Settings] 
	FROM [tblCPiUserSettings] [t1] 
	LEFT JOIN [tblCPiSettings] AS [t2] ON [t1].[SettingId] = [t2].[Id] 
	WHERE ([t2].[Name] = N'UserAccountSettings') 
	) AS [t0] ON [t].[Id] = [t0].[UserId]
	Where [t].[Id] = @UserID

	if exists(SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='IsExportControlOn' And OptionValue='no')
	Begin 
		set @ExportControl = 0
	End
	
	DECLARE @t TABLE ([KeyId] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([KeyId])
	SELECT DISTINCT [ce].[KeyId]
	FROM [tblTmkCostEstimator] [ce] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ce].[KeyId] = [t].[Id]

	Declare @CostDetail TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float)
	
	Insert Into @CostDetail
	Select * From [fnTmkGetCostEstimatorCostDetail]()

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY CE_KeyId) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY CE_KeyId ORDER BY 
				CE_CostEstimatorName
				, DATA_KeyId desc, DATA_EntityId
				) AS DATA_OrderOfEntry, *
				--, CEC_KeyId desc
				--, CEC_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(-- 0 CountryApplication
	SELECT DISTINCT [ce].[KeyId] AS CE_KeyId
	    , [ce].[Name] AS CE_CostEstimatorName, [CE_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId)
		--, [ce].[Applicant] AS CE_Applicant
		, [ce].[ApplicationType] AS CE_ApplicationType
		, [tmk].[TrademarkName] AS CE_BaseTitle, [tmk].[TrademarkStatus] AS CE_BaseTrademarkStatus
		, [tmk].[ParentFilDate] AS CE_BasePriorityDate
		--, [ce].[FileEPO] AS CE_FileEPO, [ce].[FilePCT] AS CE_FilePCT
		, [ce].[ProjectedFilDate] AS CE_ProjectedFilDate
		, CASE	WHEN @PrintRemarks IS NULL THEN ''
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ReportFormat=1, left(ISNULL([ce].[Remarks],''), 32767),ISNULL([ce].[Remarks],'')) 
		  END AS [CE_Remarks]	
		, ce.CreatedBy AS CE_CreatedBy, ce.DateCreated AS CE_DateCreated, ce.UpdatedBy AS CE_UpdatedBy, ce.LastUpdate AS CE_LastUpdate
		, [CE_Countries] = CASE WHEN @ReportFormat=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(ctry.CEC_Country,'')
								+@FieldDelimiter+' '+ISNULL(ctry.CEC_CountryName,'')
								+@FieldDelimiter+' '+ISNULL(ctry.CEC_CaseType,'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_CountryCost],0)),'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_TotalCost],0)),'')
								+Case When @LayoutFormat = 1 Then @FieldDelimiter+' '+ISNULL(ctry.[CEC_CostDetails],'') Else '' End
								)
								FROM ( 
								SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
								, [cec].[KeyId] AS [CEC_KeyId]
								, [cec].[Country] AS [CEC_Country]
								, [c].[CountryName] AS [CEC_CountryName]
								, [cec].[CaseType] AS [CEC_CaseType]
								, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
								, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
								, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
									, [CEC_CostDetails] = STUFF((SELECT ( Char(10)+'          ' + 
									ISNULL(detail.Stage,'')+@FieldDelimiter+' ' +
									ISNULL(detail.CostType,'')+@FieldDelimiter+' ' +
									ISNULL(detail.Description,'')+@FieldDelimiter+' '+
									Case When IsNull(detail.Answer,'')='' Then ''
									When detail.DataType = 1 Or detail.DataType = 2 Then ISNULL(FORMAT(Cast(detail.Answer AS datetime2),@SettingDateFormat,@SettingLanguageCode),'')
									When detail.DataType = 4 Then detail.Answer
									Else detail.Answer
									End
										+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(detail.Cost,0)),''))
										FROM ( 
										Select costdetail.Answer, costdetail.DataType, costdetail.Description, costdetail.Cost
										, CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
											When costdetail.Source = 'F' Then 'Fee'
											End
										, Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
											When costdetail.Source = 'F' Then ''
											End
										, ROW_NUMBER() OVER(PARTITION BY costdetail.[KeyId], costdetail.[Country] ORDER BY costdetail.CostId, costdetail.IsChild) AS OrderOfEntry
										From @CostDetail costdetail
										LEFT JOIN [tblTmkCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
										LEFT JOIN [tblTmkCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId
										WHERE costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country AND @LayoutFormat = 1
										) AS detail
        										Order by detail.OrderOfEntry
        										FOR XML PATH( '' )), 1, 0, '')
								, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId] ORDER BY [cec].[Country]) AS CEC_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
								LEFT JOIN [tblTmkCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
								LEFT JOIN 
									(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
									, bm.ForecastCost
									, RealCost = sum(ct.InvoiceAmount)
									, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
									From @t [t]
									INNER JOIN [tblTmkCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
									INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
									LEFT JOIN [tblTmkBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
									LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, tmk.Country,tmk.CaseType, ct.CurrencyType FROM [tblTmkCostTracking] [ct]  WITH (NOLOCK))
									
									AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
									AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
									where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
									group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
								) AS ctry
								WHERE ctry.CEC_KeyId = ce.KeyId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblTmkCostEstimator] [ce] WITH (NOLOCK) ON [ce].[KeyId] = [t].[KeyId]
	LEFT JOIN  [tblTmkTrademark] [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [ce].[TmkId]
	LEFT JOIN [tblTmkTrademarkStatus] [as] WITH (NOLOCK) ON [tmk].[TrademarkStatus] = [as].[TrademarkStatus]
	LEFT JOIN [tblTmkCountry] [c] WITH (NOLOCK) ON [tmk].[Country] = [c].[Country]
	
		) AS MainTable

	LEFT JOIN
	(select DATA_KeyId = CASE WHEN CEC_KeyId IS NOT null THEN CEC_KeyId
					 END,
			DATA_EntityId = CASE WHEN CEC_EntityId IS NOT null THEN CEC_EntityId
					 END
	, * from
	(
	--2 Countries
	SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
		, [cec].[KeyId] AS [CEC_KeyId]
		, [cec].[Country] AS [CEC_Country]
		, [c].[CountryName] AS [CEC_CountryName]
		, [cec].[CaseType] AS [CEC_CaseType]
		, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
		, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
		, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
		, ctryct.CurrencyType AS CEC_CtryCurrencyType
		, ctryct.ExchangeRate AS CEC_CtryExchangeRate
		, costdetail.Source AS [CEC_Source]
		, CEC_CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End
		, CEC_Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'F' Then ''
							  End
		, costdetail.[Description] AS [CEC_Description]
		, costdetail.[Answer] AS [CEC_Answer]
		, costdetail.[DataType] AS [CEC_DataType]
		, costdetail.[Cost] AS [CEC_Cost]
, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId], [cec].[CECountryId] ORDER BY [cec].[Country] desc, 
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'F' Then ''
							  End desc
							  ,
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End desc
							  , costdetail.CostId desc, costdetail.IsChild desc ) AS CEC_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
	LEFT JOIN [tblTmkCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
	LEFT JOIN 
	(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
	, bm.ForecastCost
		, RealCost = sum(ct.InvoiceAmount)
		, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
		From @t [t]
		INNER JOIN [tblTmkCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
		INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
		LEFT JOIN [tblTmkBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
		LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, tmk.Country,tmk.CaseType, ct.CurrencyType FROM [tblTmkCostTracking] [ct]  WITH (NOLOCK)
		INNER JOIN [tblTmkTrademark] [tmk]  WITH (NOLOCK)  ON [tmk].[TmkId] = [ct].[TmkId])
		AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
		AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
		where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
		group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
	LEFT JOIN @CostDetail AS costdetail ON costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country
	LEFT JOIN [tblTmkCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
	LEFT JOIN [tblTmkCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId

	LEFT JOIN (Select distinct cec3.KeyId, cec3.EntityId, ctryct3.CurrencyType, ctryct3.ExchangeRate FROM @t [t3] 
	INNER JOIN [tblTmkCostEstimatorCountry] cec3 WITH (NOLOCK) ON [t3].[KeyId] = [cec3].[KeyId]
	LEFT JOIN @CostDetail AS costdetail3 ON costdetail3.Source = 'C' AND cec3.CECountryId = costdetail3.CECountryId
	LEFT JOIN [tblTmkCECountrySetup] AS ctrysetup3 ON ctrysetup3.CECountryId = costdetail3.CECountryId
	LEFT JOIN tblCurrencyType AS ctryct3 ON ctrysetup3.CurrencyType = ctryct3.CurrencyType
	) AS ctryct ON t.KeyId = ctryct.KeyId AND cec.EntityId = ctryct.EntityId
	--WHERE @ReportFormat<>1
	) AS Countries
		
	) AS SubTable
	ON MainTable.CE_KeyId = SubTable.DATA_KeyId
	) AS DataTable

GO


CREATE OR ALTER                   PROCEDURE [dbo].[procWebTmkCountryCostPrintScreen]
	(	
	@IDs varchar(max) = null
    , @UserID varchar(max)=null
	, @ReportFormat int = 0
	, @SettingLanguageCode varchar(max)=''
)

AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
	Declare @SettingCurrencyFormat varchar(max) 
	Declare @RecordDelimiter varchar(max) 
	Declare @FieldDelimiter varchar(max) 

	If @ReportFormat = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @SettingCurrencyFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportCurrencyFormat')
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	DECLARE @t TABLE (CECountryId [int] NOT NULL)

	INSERT INTO @t([CECountryId])
	SELECT [CECountryId]
	FROM [tblTmkCECountrySetup] WITH (NOLOCK)
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [CECountryId] = [t].[Id]

	Select cs.CECountryId,cs.[Country],ctry.[CountryName],cs.[FeesEffDate],cs.[IsDefault],cs.[CaseType],ct.[Description] AS CTDescription,cs.[CurrencyType],cuc.[ExchangeRate],cs.[CreatedBy],cs.[UpdatedBy]
    ,cs.[DateCreated],cs.[LastUpdate]
	,cost.IsChild, cost.CostId, cost.CostOrder, cost.CostType, cost.DataType,cost.DefaultValue
	, cost.Cost,cost.AltCost,cost.Opts,cost.OrderOfEntry,cost.CPICost,cost.ActiveSwitch,cost.MultCost 
	From @t t
	INNER JOIN [tblTmkCECountrySetup] cs WITH (NOLOCK) ON t.CECountryId=cs.CECountryId
	LEFT JOIN [tblTmkCountry] ctry on cs.Country=ctry.Country 
	LEFT JOIN [tblTmkCaseType] ct on cs.CaseType=ct.CaseType 
	LEFT JOIN [tblCurrencyType] cuc on cs.CurrencyType=cuc.CurrencyType
	LEFT JOIN
	(Select Convert(bit, 0) AS IsChild, t.CECountryId, cc.[CostId],cc.[OrderOfEntry] AS CostOrder, cc.[Description] AS CostType,cc.DataType,cc.DefaultValue
	 , cc.Cost,cc.AltCost,cc.Opts,0 AS OrderOfEntry,cc.CPICost,cc.ActiveSwitch,cc.MultCost 
	From @t t
	INNER JOIN [tblTmkCECountryCost] cc WITH (NOLOCK) ON t.CECountryId=cc.CECountryId
	Union
	Select Convert(bit, 1) AS IsChild, t.CECountryId, cc.[CostId],cc.[OrderOfEntry] AS CostOrder,ccc.[CDescription] AS CostType,ccc.CDataType,ccc.CDefaultValue
	 , ccc.CCost,ccc.CAltCost,ccc.COpts,ccc.COrderOfEntry,ccc.CCPICost,ccc.CActiveSwitch,ccc.CMultCost 
	From @t t
	INNER JOIN [tblTmkCECountryCost] cc WITH (NOLOCK) ON t.CECountryId=cc.CECountryId
	INNER JOIN [tblTmkCECountryCostChild] ccc WITH (NOLOCK) ON cc.CostId = ccc.CostId) AS cost ON t.CECountryId = Cost.CECountryId
GO



/* jack 9/29/2023 end */


DECLARE @ReleaseDate varchar(10) = '2023-09-29'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO