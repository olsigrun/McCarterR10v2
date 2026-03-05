/* ty 20240304 */
UPDATE tblCPiMenuItems
SET [Policy] = 'CanAccessAuditDMS'
WHERE [Title] = 'Audit Trail' AND [Policy] = 'CanAccessDMS'
GO
/* ty 20240304 end */

/* ronald 20240305*/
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
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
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
        Select Distinct @NewAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,@CreatedBy,@CreatedBy,getdate(),getdate(),FileId,DocFilePath,DataSource
	    From tblPatIDSRelatedCases ids WHERE (AppId=@OldAppId)
        And not exists(Select 1 From tblPatIDSRelatedCases ids2 Where ids2.AppId=@NewAppId and ids2.RelatedAppId=ids.RelatedAppId and ids2.RelatedCountry=ids.RelatedCountry and 
		 isnull(ids2.RelatedPatNumber,'')=isnull(ids.RelatedPatNumber,'') and isnull(ids2.RelatedPubNumber,'')=isnull(ids.RelatedPubNumber,'') and 
		 isnull(ids2.RelatedIssDate,'1/1/1900')=isnull(ids.RelatedIssDate,'1/1/1900') and isnull(ids2.RelatedPubDate,'1/1/1900')=isnull(ids.RelatedPubDate,'1/1/1900'))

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
	  and not exists(Select 1 from tblPatProduct prd where prd.Appid=@NewAppId and prd.ProductId=prod.ProductId) --somewhere, product was auto added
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
--and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'
and @DesCountries Like '%|' + dc.DesCountry + '|%'

-- map existing application
update dc set dc.GenAppId = ca.AppId
	From dbo.tblPatCountryApplication ca_parent Inner Join
		tblPatDesignatedCountry dc On	ca_parent.AppId = dc.AppId Inner Join
		tblPatCountryApplication ca On dc.DesCountry = ca.Country 
								And dc.GenCaseNumber = ca.CaseNumber 
								And dc.GenSubCase = ca.SubCase
								And dc.DesCaseType = ca.CaseType
Where (dc.GenApp = 1) And ca_parent.AppId=@AppID 
--and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'
and @DesCountries Like '%|' + dc.DesCountry + '|%'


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
			   @FromFields = concat(@FromFields, '[', f.FromField,'],')  from tblPatDesCaseTypeFields f Where f.DesCaseType=@DesCaseType And f.InUse=1 --And f.FromField <> 'OwnerId'
			    And f.FromField IN (select col.name from sys.tables as tab inner join sys.columns as col on tab.object_id = col.object_id where tab.name = 'tblPatCountryApplication')
                And f.ToField IN (select col.name from sys.tables as tab inner join sys.columns as col on tab.object_id = col.object_id where tab.name = 'tblPatCountryApplication')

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

    --do not copy for sharepoint, files need to be in a separate location
	If Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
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
	End
	
    Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
       Select tmp.AppId, prod.ProductId, prod.OrderOfEntry,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatProduct [prod] Inner Join 
					#tmpPatDesCountry tmp ON [prod].AppID = tmp.ParentAppID
       Where not exists(Select 1 from tblPatProduct prd where prd.Appid=tmp.AppId and prd.ProductId=prod.ProductId) --somewhere, product was auto added
   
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

ALTER PROCEDURE [dbo].[procTmkDesCtry_Gen_Apps] (
	@TmkId int,
	@DesCountries varchar(max), 
	@UpdatedBy varchar(20)
)  
AS
	Set NoCount On


	Select  0 As IsGenerated, tmk_parent.*, dc.GenCaseNumber, dc.DesCountry As GenCountry, dc.GenSubCase, dc.DesCaseType AS GenCaseType,dc.GenSingleClassApp,dc.DesId,dc.Remarks as DesRemarks, 1 as RowNo, 0 as ClassId 
		Into #tmpTmkDesCountry1
		From dbo.tblTmkTrademark tmk_parent With (NoLock)
				Inner Join tblTmkDesignatedCountry dc With (NoLock) On tmk_parent.TmkId = dc.TmkId 
				Left Join tblTmkTrademark tmk With (NoLock) On dc.DesCountry = tmk.Country  And dc.GenCaseNumber = tmk.CaseNumber  And dc.GenSubCase = tmk.SubCase
		Where (dc.GenApp = 1) And (tmk_parent.TmkId = @TmkId)
				And (tmk.TmkId Is Null) And (@DesCountries Like '%|' + dc.DesCountry + '_' + isnull(dc.GenSubCase,'')  + '|%')
	
	Select  0 As IsGenerated, tmk_parent.*, dc.GenCaseNumber, dc.DesCountry As GenCountry, dc.GenSubCase, dc.DesCaseType AS GenCaseType,dc.GenSingleClassApp,
	  Case when cl.RowNo=1 then dc.DesId else 0 end as DesId, dc.Remarks as DesRemarks, cl.RowNo, cl.ClassId
	   Into #tmpTmkDesCountry2
	From dbo.tblTmkTrademark tmk_parent With (NoLock)
					Inner Join tblTmkDesignatedCountry dc With (NoLock) On tmk_parent.TmkId = dc.TmkId 
					Left Join tblTmkTrademark tmk With (NoLock) On dc.DesCountry = tmk.Country  And dc.GenCaseNumber = tmk.CaseNumber  And dc.GenSubCase = tmk.SubCase
					inner join (Select t1.*, Row_Number() Over(Partition By t1.TmkId Order By t1.ClassId) as RowNo From tblTmkTrademarkClass t1) cl on cl.TmkId=tmk_parent.TmkID
			Where  GenSingleClassApp=1 and  (dc.GenApp = 1) And (tmk_parent.TmkId = @TmkId) and (tmk.TmkId Is Null) And 
			(@DesCountries Like '%|' + dc.DesCountry + '_' + isnull(dc.GenSubCase,'')  + '|%')
	
	Delete From #tmpTmkDesCountry1 Where GenSingleClassApp=1
	Select * Into #tmpTmkDesCountry From (Select * From #tmpTmkDesCountry1 Union Select * From #tmpTmkDesCountry2) t1
	Update #tmpTmkDesCountry Set GenSubCase=right(isnull(GenSubCase,'') + case when GenSingleClassApp=1 then cast((RowNo) as varchar) else '' end,8)

	Update dc Set dc.GenSubCase=tmp.GenSubCase From tblTmkDesignatedCountry dc Inner Join #tmpTmkDesCountry tmp on tmp.DesId=dc.DesId Where tmp.DesID > 0

	Insert Into tblTmkDesignatedCountry(TmkId,DesCountry,DesCaseType,GenCaseNumber,GenSubCase,GenApp,Remarks,GenSingleClassApp,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
    Select tmp.TmkId,tmp.GenCountry,tmp.GenCaseType,tmp.GenCaseNumber,tmp.GenSubCase,1,tmp.DesRemarks,1,@UpdatedBy,@UpdatedBy,getdate(),getdate() From #tmpTmkDesCountry tmp
	Where tmp.GenSingleClassApp=1 and tmp.DesID=0

    -- map existing trademark
    update dc set dc.GenTmkId = tmk.TmkId
	From dbo.tblTmkTrademark tmk_parent With (NoLock)
				Inner Join tblTmkDesignatedCountry dc With (NoLock) On tmk_parent.TmkId = dc.TmkId 
				Inner Join tblTmkTrademark tmk With (NoLock) On dc.DesCountry = tmk.Country  And dc.GenCaseNumber = tmk.CaseNumber  And dc.GenSubCase = tmk.SubCase
		Where (dc.GenApp = 1) And (tmk_parent.TmkId = @TmkId)
				And (@DesCountries Like '%|' + dc.DesCountry + '_' + isnull(dc.GenSubCase,'')  + '|%')

	If Not Exists(Select 1 From #tmpTmkDesCountry) Return 0


	-- Update stamp fields
	Update #tmpTmkDesCountry Set DateCreated = getdate(), LastUpdate = getdate(), CreatedBy = @UpdatedBy, UpdatedBy = @UpdatedBy

	-- loop thru all desctry casetypes and build fields to insert; append to trademark table
	Declare @Sql as varchar(max);
	Declare @ToFields as varchar(max);
	Declare @FromFields as varchar(max);


	Declare @DesCaseType varchar(3);
	Declare desCaseTypeCursor Cursor Local Fast_Forward 
		For Select Distinct GenCaseType From  #tmpTmkDesCountry;

	Begin Transaction 

		Open desCaseTypeCursor 
		Fetch desCaseTypeCursor INTO @DesCaseType
		While @@FETCH_STATUS = 0  Begin
			Set @ToFields = '';
			Set @FromFields = '';

			Select @ToFields = concat(@ToFields, ',[', f.ToField,']'),
				   @FromFields = concat(@FromFields, ',[', f.FromField,']')  from tblTmkDesCaseTypeFields f Where f.DesCaseType = @DesCaseType And f.InUse = 1 --and f.FromField <> 'OwnerID'
				   And f.FromField IN (select col.name from sys.tables as tab inner join sys.columns as col on tab.object_id = col.object_id where tab.name = 'tblTmkTrademark')
                   And f.ToField IN (select col.name from sys.tables as tab inner join sys.columns as col on tab.object_id = col.object_id where tab.name = 'tblTmkTrademark')

			If Len(@ToFields) > 0 Begin
				Set @ToFields = Substring(@ToFields,1,len(@ToFields))
				Set @FromFields = Substring(@FromFields,1,len(@FromFields))

				Set @Sql = concat('Insert Into tblTmkTrademark(CaseNumber, Country, SubCase, CaseType, ParentTmkId',@ToFields,') ',
								  'Select GenCaseNumber, GenCountry, GenSubCase, GenCaseType,TmkId',@FromFields, ' From  #tmpTmkDesCountry Where GenCaseType=''' + @DesCaseType + '''')

				Exec(@Sql)
				
				If @@Error=0
				Begin
					Update tmp Set tmp.ParentTmkId = tmp.TmkId, tmp.TmkId = tmk.TmkId, IsGenerated = 1
					From tblTmkTrademark tmk With (NoLock)
						Inner Join #tmpTmkDesCountry tmp On tmk.CaseNumber = tmp.GenCaseNumber AND tmk.Country = tmp.GenCountry AND tmk.SubCase = tmp.GenSubCase
					Where tmp.GenCaseType = @DesCaseType

				    Update desctry Set desctry.GenDate = getdate(), GenTmkId=tmp.TmkId 	From tblTmkDesignatedCountry desctry 
					   Inner Join #tmpTmkDesCountry tmp On desctry.GenCaseNumber = tmp.GenCaseNumber AND desctry.DesCountry = tmp.GenCountry AND desctry.GenSubCase = tmp.GenSubCase 
					Where tmp.GenCaseType=@DesCaseType

					Update tmk Set tmk.TrademarkStatus = Case 
					When (tmk.RegDate Is Not Null Or (tmk.RegNumber Is Not Null and tmk.RegNumber <> '')) Then 'Registered'
					When (tmk.AllowanceDate Is Not Null) Then 'Allowed'
					When (tmk.PubDate Is Not Null Or (tmk.PubNumber Is Not Null and tmk.PubNumber <> '')) Then 'Published'
					When (tmk.FilDate Is Not Null Or (tmk.AppNumber Is Not Null and tmk.AppNumber <> '')) Then 'Pending'
					Else tmk.TrademarkStatus End
					From tblTmkTrademark tmk
					Inner Join #tmpTmkDesCountry tmp On tmk.TmkId = tmp.TmkId Where tmp.GenCaseType=@DesCaseType
					And Not Exists(Select 1 From tblTmkDesCaseTypeFields f Where f.DesCaseType=@DesCaseType And f.InUse=1 and FromField='TrademarkStatus')

					Update tmk Set tmk.TrademarkStatusDate=case when tmk.TrademarkStatus = 'Registered' and tmk.RegDate Is Not Null then tmk.RegDate
										when tmk.TrademarkStatus = 'Allowed' and tmk.AllowanceDate Is Not Null then tmk.AllowanceDate
										when tmk.TrademarkStatus = 'Published' and tmk.PubDate Is Not Null then tmk.PubDate
										when tmk.TrademarkStatus = 'Pending' and tmk.FilDate Is Not Null then tmk.FilDate
										Else tmk.TrademarkStatusDate end     
					 From tblTmkTrademark tmk
					Inner Join #tmpTmkDesCountry tmp On tmk.TmkId = tmp.TmkId Where tmp.GenCaseType=@DesCaseType
					And Not Exists(Select 1 From tblTmkDesCaseTypeFields f Where f.DesCaseType=@DesCaseType And f.InUse=1 and FromField='TrademarkStatusDate')

				End

			End
			Fetch desCaseTypeCursor INTO @DesCaseType
		End
		Close desCaseTypeCursor
		DeAllocate desCaseTypeCursor

		-- generate law actions
		Declare @TmkIds as TVP_TmkActGen;
		Insert Into @TmkIds ( TmkId, IsChgCtryCaseType, IsChgFilDate, IsChgPubDate, IsChgRegDate, IsChgPriDate, IsChgAllowDate, IsChgLastRenDate, IsChgNextRenDate )
			Select tmp.TmkId, 1, 1, 1, 1, 1, 1, 1, 1 From #tmpTmkDesCountry tmp Where IsGenerated = 1
		
		Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'DesCtry', @CreatedBy = @UpdatedBy

	    Insert Into tblTmkOwner (TmkID, OwnerID, OrderOfEntry, Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	    Select tmp.TmkId, tmkOwner.OwnerID, tmkOwner.OrderOfEntry, tmkOwner.Remarks, tmp.CreatedBy, tmp.UpdatedBy, tmp.DateCreated, tmp.LastUpdate
	   			From tblTmkOwner tmkOwner With (NoLock) Inner Join #tmpTmkDesCountry tmp ON tmkOwner.TmkId = tmp.ParentTmkId

		-- Populate related tables
		Insert Into tblTmkAssignmentHistory ( TmkId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate )
		  Select tmp.TmkId, assignH.AssignmentFrom, assignH.AssignmentTo, assignH.AssignmentDate, assignH.Reel,assignH.Frame, assignH.AssignmentStatus,assignH.Remarks,
					tmp.CreatedBy, tmp.UpdatedBy, tmp.DateCreated, tmp.LastUpdate
				From tblTmkAssignmentHistory assignH  With (NoLock) Inner Join #tmpTmkDesCountry tmp ON assignH.TmkId = tmp.ParentTmkId
				Where tmp.IsGenerated = 1

		Insert Into tblTmkKeyword ( TmkID, Keyword, CreatedBy, UpdatedBy, DateCreated, LastUpdate )
			Select tmp.TmkId, kwd.Keyword,
					 tmp.CreatedBy, tmp.UpdatedBy, tmp.DateCreated, tmp.LastUpdate
				From tblTmkKeyword kwd With (NoLock) Inner Join #tmpTmkDesCountry tmp  ON kwd.TmkId = tmp.ParentTmkId
				Where tmp.IsGenerated = 1

		Insert Into tblTmkTrademarkClass ( TmkID, ClassId, Goods, IsStandardGoods, FirstUseDate, FirstUseInCommerce, CreatedBy, UpdatedBy, DateCreated, LastUpdate )
			Select tmp.TmkID, class.ClassId, class.Goods, class.IsStandardGoods,FirstUseDate, FirstUseInCommerce,
					 tmp.CreatedBy, tmp.UpdatedBy, tmp.DateCreated, tmp.LastUpdate
			From tblTmkTrademarkClass class With (NoLock) Inner Join #tmpTmkDesCountry tmp ON class.TmkID = tmp.ParentTmkId Where tmp.GenSingleClassApp <> 1

        Insert Into tblTmkTrademarkClass ( TmkID, ClassId, Goods, IsStandardGoods, FirstUseDate, FirstUseInCommerce, CreatedBy, UpdatedBy, DateCreated, LastUpdate )
			Select tmp.TmkID, class.ClassId, class.Goods, class.IsStandardGoods,FirstUseDate, FirstUseInCommerce,
					 tmp.CreatedBy, tmp.UpdatedBy, tmp.DateCreated, tmp.LastUpdate
			From tblTmkTrademarkClass class With (NoLock) Inner Join #tmpTmkDesCountry tmp ON class.TmkID = tmp.ParentTmkId And class.ClassId=tmp.ClassId
			Where tmp.GenSingleClassApp = 1


		--do not copy for sharepoint, files need to be in a separate location
		If Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
		Begin
			Declare @FolderIds as TVP_RecId
			Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
			Output inserted.FolderId Into @FolderIds  
						Select f.Author,f.SystemType,f.DataKey,t.TmkId,f.FolderName,f.ParentFolderId,f.Remarks,f.IsPrivate,f.ScreenCode,@UpdatedBy,getdate(),getdate(),@UpdatedBy
						From tblDocFolder f inner join #tmpTmkDesCountry t ON f.DataKeyValue = t.ParentTmkId
			WHERE  f.SystemType='T' and f.DataKey='TmkId' and not exists(select 1 from tblDocFolder df where df.SystemType='T' and df.DataKey='TmkId' and df.DataKeyValue=t.TmkId)

			Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsDefault,LockedBy,IsPrintOnReport,Tags,IsVerified,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
				Select 	tmp.Id,d.Author,d.DocName,d.DocTypeId,d.DocUrl,d.FileId,d.Remarks,d.IsPrivate,
				d.IsDefault,d.LockedBy,d.IsPrintOnReport,d.Tags,d.IsVerified,
				@UpdatedBy,getdate(),getdate(),@UpdatedBy From tblDocDocument d
				cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
				Where FolderId in(Select FolderId From tblDocFolder Where SystemType='T' and DataKey='TmkId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and 
								  DataKeyValue In(Select ParentTmkId From #tmpTmkDesCountry))
		End

		Insert Into tblTmkLicensee ( TmkId, Licensee, Licensor, LicenseNo, LicenseStart, LicenseExpire, Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate )
			Select tmp.TmkId, Licensee, Licensor, LicenseNo, LicenseStart, LicenseExpire, lic.Remarks, 
					tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate
				From tblTmkLicensee lic With (NoLock) Inner Join #tmpTmkDesCountry tmp ON lic.TmkId = tmp.ParentTmkId

		 Insert Into tblTmkProduct(TmkId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
         Select tmp.TmkId, prod.ProductId, prod.OrderOfEntry,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	
		      From tblTmkProduct [prod] Inner Join 
					#tmpTmkDesCountry tmp ON [prod].TmkId = tmp.ParentTmkId
         Where not exists(Select 1 from tblTmkProduct prd where prd.TmkId=tmp.TmkId and prd.ProductId=prod.ProductId) --somewhere, product was auto added

		-- generate designated country for the newly generated app 
		Declare @TmkDesIds as TVP_RecId;
		Insert Into @TmkDesIds 
			Select tmp.TmkId 
				From  #tmpTmkDesCountry tmp 
							Inner Join tblTmkDesCaseType descasetype With (NoLock) ON tmp.GenCaseType = descasetype.CaseType AND tmp.GenCountry = descasetype.IntlCode  
							Inner Join tblTmkCountryLaw claw With (NoLock) ON tmp.GenCountry = claw.Country AND tmp.GenCaseType = claw.CaseType 
							Left Join tblTmkDesignatedCountry desctry With (NoLock) ON tmp.TmkId = desctry.TmkId
				Where (desctry.TmkId Is Null) AND (descasetype.GenApp <> 0) AND (claw.AutoGenDesCtry <> 0)


		EXEC procTmkDesCtry_Gen @TmkIds = @TmkDesIds, @DesigFromCountryLaw = 1, @CreatedBy = @UpdatedBy	/* simplify matters - do not anymore ask if client-defined designation should be used */


	Commit Transaction
go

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
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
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

		Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate,FileId,DocFilePath,DataSource)           
        Select Distinct @NewAppId,RelatedAppId, RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,@CreatedBy,@CreatedBy,getdate(),getdate(),FileId,DocFilePath,DataSource
	    From tblPatIDSRelatedCases ids WHERE (AppId=@OldAppId) and ids.RelatedAppId <> @NewAppId
        And not exists(Select 1 From tblPatIDSRelatedCases ids2 Where ids2.AppId=@NewAppId and ids2.RelatedAppId=ids.RelatedAppId and ids2.RelatedCountry=ids.RelatedCountry and 
		 isnull(ids2.RelatedPatNumber,'')=isnull(ids.RelatedPatNumber,'') and isnull(ids2.RelatedPubNumber,'')=isnull(ids.RelatedPubNumber,'') and 
		 isnull(ids2.RelatedIssDate,'1/1/1900')=isnull(ids.RelatedIssDate,'1/1/1900') and isnull(ids2.RelatedPubDate,'1/1/1900')=isnull(ids.RelatedPubDate,'1/1/1900'))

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
	  and not exists(Select 1 from tblPatProduct prd where prd.Appid=@NewAppId and prd.ProductId=prod.ProductId) --somewhere, product was auto added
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

/* ronald 20240305 end*/

/* jay 3/8/2024 begin */
UPDATE tblCPiDefaultPages
SET [Policy]='DashboardUser'
WHERE [Controller]='Dashboard'
GO

UPDATE tblCPiMenuPages SET [Policy]='CanAccessPatentCostTracking' WHERE [Controller]='Report' AND [Action]='PatBudgetReport'
UPDATE tblCPiMenuPages SET [Policy]='CanAccessTrademarkCostTracking' WHERE [Controller]='Report' AND [Action]='TmkBudgetReport'
UPDATE tblCPiMenuPages SET [Policy]='CanAccessGeneralMatterCostTracking' WHERE [Controller]='Report' AND [Action]='GMBudgetReport'
GO

UPDATE i
SET i.[Policy] = p.[Policy]
FROM tblCPiMenuItems i LEFT JOIN
tblCPiMenuPages p ON i.PageId = p.Id
WHERE p.[Controller]='Report' AND p.[Action] IN ('PatBudgetReport', 'TmkBudgetReport', 'GMBudgetReport')
GO
/* jay 3/8/2024 end */

/* ronald 20240308*/

delete from tblTmkTrademarkCopySetting where fieldname='remarks'
go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   Procedure [dbo].[procTmkCopyTrademark] (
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
	  Select FieldDesc,FieldName,[Copy],@CreatedBy From tblTmkTrademarkCopySetting Where (UserName is null or UserName='')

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
			Select @ToFields = concat(@ToFields, ',[', f.FieldName,']') from tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName not in('OwnerID','MatterNumber') And UserName=@CreatedBy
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

			 If @CopyRemarks = 1
			     Set @ToFields = @ToFields + ',[Remarks]'
			     Set @FromFields = @FromFields + ',[Remarks]'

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

        --do not copy for sharepoint, files need to be in a separate location
	    If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
		Begin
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
/* ronald 20240308 end*/
/* ethan 20240308 begin*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                                             PROCEDURE [dbo].[procWebPatMasterList]
	(	
	@SortOrder int = 1
	, @PrintAbstract bit = 0, @PrintRemarks bit = 0, @PrintCtryApp bit = 0, @PrintShowAllCtryApp bit = 0
	, @PrintDesCtrys bit = 0, @PrintInventors bit = 0, @PrintPriority bit = 0
	, @PrintImage bit = 0, @PrintImageDetail bit = 0, @PrintKeywords bit = 0
	, @PrintRelatedCases bit = 0, @PrintLicensee bit = 0, @PrintRelatedMatter bit = 0
	, @PrintProducts bit = 0, @PrintSubjectMatters bit = 0, @PrintShowCriteria bit = 0
	, @PrintPatentScore bit = 0, @PrintValCtrys bit = 0
	, @DateType int = 0 -- 1 Disclosure, 2 Filing, 3 Issue, 4 Expiration 5 Inv Last Update 6 CA Last Update
	, @FromDate datetime = null, @ToDate datetime = null
	, @Area nvarchar(20) = null
	, @CaseNumber nvarchar(50) = null
	, @CaseNumbers nvarchar(max) = null
	, @RespOffice nvarchar(20) = null
	, @RespOffices nvarchar(max) = null
	, @DisclosureStatusesOp nvarchar(3) = null, @DisclosureStatuses nvarchar(max) = null
	, @CaseTypesOp nvarchar(3) = null, @CaseTypes nvarchar(max) = null
	, @CountriesOp nvarchar(3) = null, @Countries nvarchar(max) = null
	, @CountryName nvarchar(max) = null
	, @CountryNames nvarchar(max) = null
	, @ActiveSwitch nvarchar(1) = null -- 1 Active, 0 Inactive, 2 All
	, @ApplicationStatusesOp nvarchar(3) = null, @ApplicationStatuses nvarchar(max) = null
	, @Client nvarchar(max) = null
	, @Clients nvarchar(max) = null
	, @ClientName nvarchar(max) = null
	, @ClientNames nvarchar(max) = null
	, @Attorney nvarchar(max) = null
	, @Attorneys nvarchar(max) = null
	, @AttorneyName nvarchar(max) = null
	, @AttorneyNames nvarchar(max) = null
	, @Inventor nvarchar(max) = null
	, @Inventors nvarchar(max) = null
	, @Owner nvarchar(max) = null
	, @Owners nvarchar(max) = null
	, @OwnerName nvarchar(max) = null
	, @OwnerNames nvarchar(max) = null
	, @Agent nvarchar(max) = null
	, @Agents nvarchar(max) = null
	, @AgentName nvarchar(max) = null
	, @AgentNames nvarchar(max) = null
	, @Product nvarchar(max) = null
	, @Products nvarchar(max) = null
	, @SubjectMatter nvarchar(max) = null
	, @SubjectMatters nvarchar(max) = null
	, @Keyword nvarchar(max) = null
	, @Keywords nvarchar(max) = null
	, @UserID nvarchar(max) = null
	, @PrintEntireFamily bit = 0
	, @PrintAssignments bit = 0
	, @ReportFormat int = 0
	, @FilterAtty nvarchar(20) = null
	, @SettingLanguageCode nvarchar(max)=''
)
AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
	Declare @RecordDelimiter varchar(max) 
	Declare @FieldDelimiter varchar(max) 

	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	If @ElementOutput = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	
	END

	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	declare @dateformat int
	set @dateformat = 101

	Declare @EntityFilterType smallint
    Declare @EntityFilter table (EntityId int)

	--check entity filter type (1=client, 2=agent, 3=owner, 4=atty, 5=invtr)
	Select @EntityFilterType=EntityFilterType From [tblCPiUsers] WITH (NOLOCK) where Id=@UserID
	Insert Into @EntityFilter
	Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=@UserID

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

    -- for inventor entity filter
	declare @InventorsEntityTable table (Appid int primary key, InvId int)
	if @EntityFilterType = 5
	begin
		insert into @InventorsEntityTable (AppId)
		Select distinct t1.AppId
		From tblPatInventorApp t1 WITH (NOLOCK)
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select AppId
		From tblPatInventorInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId

		Where t1.InventorID in (Select EntityId From @EntityFilter)
	end

	    -- for owner entity filter
	declare @OwnersEntityTable table (Appid int primary key, InvId int)
	if @EntityFilterType = 3
	begin
		insert into @OwnersEntityTable (AppId)
		Select distinct t1.AppId
		From tblPatOwnerApp t1 WITH (NOLOCK)
		Where t1.OwnerID in (Select EntityId From @EntityFilter)
		Union
		Select AppId
		From tblPatOwnerInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId

		Where t1.OwnerID in (Select EntityId From @EntityFilter)
	end

	-- to cover the whole day
    if (@DateType = 6 or @DateType=7) AND @ToDate IS NOT NULL 
       set @ToDate = dateadd(ms,-3, DATEADD (day,1,DATEADD(dd, DATEDIFF(dd,0,@ToDate), 0)))

	SET @CaseTypesOp = ISNULL(@CaseTypesOp, 'eq')
	SET @CountriesOp = ISNULL(@CountriesOp, 'eq')
	SET @ApplicationStatusesOp = ISNULL(@ApplicationStatusesOp, 'eq')
	SET @DisclosureStatusesOp = ISNULL(@DisclosureStatusesOp, 'eq')
	SET @ActiveSwitch = ISNULL(@ActiveSwitch, '2')

	DECLARE @InventorOnCtryApp AS bit
	SET @InventorOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppInventor_ON') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @OwnerOnCtryApp AS bit
	SET @OwnerOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppOwner_On') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @IsPatCtryAppTitle_ON AS bit
	SET @IsPatCtryAppTitle_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppTitle_ON') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @SplitApplicationFields AS bit
	SET @SplitApplicationFields = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'ReportSplitMasterListApplicationFields') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @AttorneyFilter1 bit
	DECLARE @AttorneyFilter2 bit
	DECLARE @AttorneyFilter3 bit 
	DECLARE @AttorneyFilter4 bit
	DECLARE @AttorneyFilter5 bit 

	SET @FilterAtty = ',' + @FilterAtty + ','
	SET @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%,A1,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%,A2,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%,A3,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%,A4,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%,A5,%' THEN 1 ELSE 0 END

	DECLARE @t TABLE (
		[InvId] [int] NOT NULL 
		,[AppId] [int] NOT NULL
		,[FamilyLink] varchar(max) 
		, UNIQUE CLUSTERED ([InvId], [AppId])
	) 


	INSERT INTO @t
	SELECT DISTINCT [i].[InvId], ISNULL([ca].[AppId],0)
		, CASE	WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
    			ELSE [i].[FamilyNumber]
  			END AS [FamilyLink]			
	FROM [tblPatInvention] [i] WITH (NOLOCK)
	LEFT JOIN [tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[Invid] = [ca].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	LEFT JOIN [tblPatInventorInv] [invtrinv] WITH (NOLOCK) ON (@Inventors IS NOT NULL OR @Inventor IS NOT NULL) AND [invtrinv].[InvId] = [i].[InvId] AND @InventorOnCtryApp = 0
	LEFT JOIN [tblPatInventor] [invtr] WITH (NOLOCK)  ON [invtrinv].[InventorID] = [invtr].[InventorID] 
	LEFT JOIN [tblPatInventorInv] [invtrapp] WITH (NOLOCK) ON (@Inventors IS NOT NULL OR @Inventor IS NOT NULL) AND [invtrapp].[InvId] = [i].[InvId] AND @InventorOnCtryApp <> 0
	LEFT JOIN [tblPatInventor] [invtr2] WITH (NOLOCK)  ON [invtrapp].[InventorID] = [invtr2].[InventorID] 
	WHERE 
		(@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [i].[DisclosureDate] >= @FromDate AND [i].[DisclosureDate] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [i].[DisclosureDate] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [i].[DisclosureDate] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[FilDate] >= @FromDate AND [ca].[FilDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[FilDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[FilDate] <= @ToDate  )
			OR (@DateType = 3 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[IssDate] >= @FromDate AND [ca].[IssDate] <= @ToDate)
			OR (@DateType = 3 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[IssDate] >= @FromDate)
			OR (@DateType = 3 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[IssDate] <= @ToDate  )
			OR (@DateType = 4 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[ExpDate] >= @FromDate AND [ca].[ExpDate] <= @ToDate)
			OR (@DateType = 4 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[ExpDate] >= @FromDate)
			OR (@DateType = 4 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[ExpDate] <= @ToDate  )
			OR (@DateType = 5 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[ApplicationStatusDate] >= @FromDate AND [ca].[ApplicationStatusDate] <= @ToDate)
			OR (@DateType = 5 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[ApplicationStatusDate] >= @FromDate)
			OR (@DateType = 5 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[ApplicationStatusDate] <= @ToDate  )
			OR (@DateType = 6 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [i].[LastUpdate] >= @FromDate AND [i].[LastUpdate] <= @ToDate)
			OR (@DateType = 6 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [i].[LastUpdate] >= @FromDate)
			OR (@DateType = 6 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [i].[LastUpdate] <= @ToDate  )
			OR (@DateType = 7 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[LastUpdate] >= @FromDate AND [ca].[LastUpdate] <= @ToDate)
			OR (@DateType = 7 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[LastUpdate] >= @FromDate)
			OR (@DateType = 7 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[LastUpdate] <= @ToDate  )  
		)
		AND (@Area IS NULL
				OR EXISTS(SELECT [a].[AreaID] 
							FROM [tblPatArea] [a] WITH (NOLOCK)
							INNER JOIN [tblPatAreaCountry] [ac] WITH (NOLOCK) ON [a].[AreaID] = [ac].[AreaID]
							WHERE [a].[Area] LIKE @Area AND [ac].[Country] = [ca].[Country])
			) 
		AND (@CaseNumber IS NULL OR [i].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [i].[CaseNumber] + '|%')	
		AND (@RespOffice IS NULL OR i.RespOffice LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [i].[RespOffice] + '|%') 
		AND (@DisclosureStatuses IS NULL 
				OR ( @DisclosureStatusesOp = 'eq'  AND @DisclosureStatuses LIKE '%|' + [i].[DisclosureStatus] + '|%')
				OR ( @DisclosureStatusesOp = 'neq' AND @DisclosureStatuses NOT LIKE '%|' + [i].[DisclosureStatus] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountriesOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountriesOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountriesOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountriesOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActiveSwitch = '2'
				OR (EXISTS(SELECT [as].[ActiveSwitch] 
							FROM [tblPatApplicationStatus] [as] WITH (NOLOCK) 
							WHERE [as].[ApplicationStatus] = [ca].[ApplicationStatus] 
								AND ((@ActiveSwitch = '0' AND [as].[ActiveSwitch] = 0) OR (@ActiveSwitch = '1' AND [as].[ActiveSwitch] <> 0) ) )
					)
			)
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		AND (@Inventors IS NULL 
				OR (@InventorOnCtryApp =  0 AND @Inventors LIKE '%|' + [invtr].[Inventor] + '|%')
				OR (@InventorOnCtryApp <> 0 AND @Inventors LIKE '%|' + [invtr2].[Inventor] + '|%') 
			)
		AND (@Keywords IS NULL OR EXISTS(SELECT [k].[InvId] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK) 
										WHERE [k].[InvId] = [i].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') 
			)
		AND (@Products IS NULL OR EXISTS(SELECT 1 FROM [tblPatProduct] [p] WITH (NOLOCK) LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId WHERE [p].AppId = [ca].AppId AND @Products LIKE '%|' + [pd].ProductName + '|%'))
		AND (@SubjectMatters IS NULL OR EXISTS(SELECT 1 FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK) WHERE [sub].AppId = [ca].AppId AND @SubjectMatters LIKE '%|' + [sub].SubjectMatter + '|%'))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Owners IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@Client IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
		AND (@ClientName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@CountryName IS NULL 
			OR ( @CountriesOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountriesOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@Inventor IS NULL 
				OR (@InventorOnCtryApp =  0 AND [invtr].[Inventor] LIKE @Inventor)
				OR (@InventorOnCtryApp <> 0 AND [invtr2].[Inventor] LIKE @Inventor) 
			)
		AND (@Product IS NULL OR EXISTS(SELECT 1 FROM [tblPatProduct] [p] WITH (NOLOCK) LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId WHERE [p].AppId = [ca].AppId AND [pd].ProductName LIKE @Product))
		AND (@SubjectMatter IS NULL OR EXISTS(SELECT 1 FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK) WHERE [sub].AppId = [ca].AppId AND [sub].SubjectMatter LIKE @SubjectMatter))
		AND (@Keyword IS NULL OR EXISTS(SELECT [k].[InvId] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK) 
										WHERE [k].[InvId] = [i].[InvId] AND [k].[Keyword] LIKE @Keyword) 
			)
		And (@RespOfficeP_IsOn = 0 Or [i].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And exists (select 1 from @OwnersEntityTable [t1] where [t1].[Appid] = [ca].[AppId])) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

	IF (@PrintCtryApp <> 0) AND (@PrintShowAllCtryApp <> 0)
		INSERT INTO @t
		SELECT [ca].[InvId], [ca].[AppId]
			, CASE	WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
    				ELSE [i].[FamilyNumber]
  				END AS [FamilyLink]			
		FROM [tblPatCountryApplication] [ca] WITH (NOLOCK) 
		INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		WHERE (EXISTS(SELECT [t].[InvId] FROM @t [t] WHERE [t].[InvId] = [ca].[InvId] AND [t].[AppId] <> [ca].[AppId]))
			AND (NOT EXISTS(SELECT [t].[AppId] FROM @t [t] WHERE [t].[AppId] = [ca].[AppId]))
			and (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP))
			
	IF (@PrintCtryApp <> 0) AND (@PrintEntireFamily <> 0)
		INSERT INTO @t
		SELECT temp.InvId, [ca].[AppId]
			, [f].[FamilyLink]			
		FROM [tblPatCountryApplication] [ca] WITH (NOLOCK) 
		INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		CROSS APPLY
			(VALUES
			(
			CASE WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
    		ELSE [i].[FamilyNumber]
  			END
			)
			) AS f([FamilyLink])
		INNER JOIN (select distinct InvId, FamilyLink from @t ) as [temp] ON f.FamilyLink = [temp].FamilyLink AND temp.InvId <> i.InvId
		WHERE (ISNULL([i].[FamilyNumber],'') <> '')
			AND (EXISTS(SELECT [t].[InvId] FROM @t [t] WHERE [t].[FamilyLink] = [f].[FamilyLink] ))
			AND (NOT EXISTS(SELECT [t].[AppId] FROM @t [t] WHERE [t].[AppId] = [ca].[AppId]))
			and (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP))

SELECT [i].[InvId] AS Inv_InvID, [i].[CaseNumber] AS Inv_CaseNumber, [i].[FamilyNumber] AS Inv_FamilyNumber
		, [i].[DisclosureDate] AS Inv_DisclosureDate, [i].[DisclosureStatus] AS Inv_DisclosureStatus
		, [cl].[Client] AS Inv_Client, [cl].[ClientName] AS Inv_ClientName, [i].[ClientRef] AS Inv_ClientRef
				, [Inv_OwnerNames] = 
						   LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, inv.SortOrder AS Inv_SortOrder
		, [a1].[Attorney] AS Inv_Attorney1, [a1].[AttorneyName] AS [Inv_AttorneyName1]
		, [a2].[Attorney] AS Inv_Attorney2, [a2].[AttorneyName] AS [Inv_AttorneyName2]
		, [a3].[Attorney] AS Inv_Attorney3, [a3].[AttorneyName] AS [Inv_AttorneyName3]
		, [a4].[Attorney] AS Inv_Attorney4, [a4].[AttorneyName] AS [Inv_AttorneyName4]
		, [a5].[Attorney] AS Inv_Attorney5, [a5].[AttorneyName] AS [Inv_AttorneyName5]
		, [Inv_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, [i].[InvTitle] AS Inv_InvTitle
		, [Inv_Abstract]=''	
		, [Inv_Inventors] = CASE WHEN @PrintInventors <> 0 THEN
						   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[InvId] = [i].[InvId]
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
                          ELSE '' END
		, [Inv_Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [k].[Keyword] )
							FROM [tblPatKeyword] [k] WITH (NOLOCK)
							WHERE [k].[InvId] = [i].[InvId]
        					ORDER BY [k].[Keyword]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
		, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintRemarks = 0  THEN '' 
				ELSE IIF(@ElementOutput = 1, left(ISNULL([i].[Remarks],''), 32767),ISNULL([i].[Remarks] ,'')) 
		  END AS [Inv_Remarks]
		, [i].[LastUpdate] AS [Inv_LastUpdate]
		, CASE WHEN @SortOrder = 3 THEN [invtrsinv].[Inventor] ELSE '' END AS [Inv_Inventor] 
		, [i].[RespOffice] AS Inv_RespOffice
		, [f].[FamilyLink] AS Inv_FamilyLink
		, [cl].ClientID as Inv_ClientId
		, [Inv_CountryApplications] = CASE WHEN @PrintCtryApp<>0 AND @ElementOutput = 1 AND @SplitApplicationFields=0 THEN
								LEFT(STUFF((SELECT ( 
								Case When @PrintPatentScore <> 0 
								Then @RecordDelimiter+ char(10) +ISNULL(cast(ca.Ca_PatentScore AS VARCHAR),'') + @FieldDelimiter +' ' + ISNULL(ca.Ca_CaseNumberCountry,'') 
								Else @RecordDelimiter+ char(10) + ISNULL(ca.Ca_CaseNumberCountry,'') End
								+@FieldDelimiter+' '+ISNULL(ca.Ca_Subcase,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_CaseType,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_ApplicationStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_ApplicationStatusDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_OtherReferenceNumber,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_AppNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_PatNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_IssDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_ExpDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_AppTitle,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_OwnerNames,'')
								+CASE WHEN @PrintDesCtrys <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_DesCountries,'') ELSE '' END
								+CASE WHEN @PrintValCtrys <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_ValCountries,'') ELSE '' END
								+CASE WHEN @PrintInventors <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_Inventors,'') ELSE '' END
								+CASE WHEN @PrintProducts <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_Products,'') ELSE '' END
								+CASE WHEN @PrintSubjectMatters <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_SubjectMatters,'') ELSE '' END
								+CASE WHEN @PrintAssignments <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_AppAssignments,'') ELSE '' END
								+CASE WHEN @PrintRelatedCases <>0 THEN @FieldDelimiter+' '+ISNULL(ca.[Ca_RelatedCases],'') ELSE '' END
								+CASE WHEN @PrintLicensee <>0 THEN @FieldDelimiter+' '+ISNULL(ca.[Ca_Licenses],'') ELSE '' END
								)
								FROM ( 
								SELECT [t].[InvId] AS Ca_InvID
								, [Ca_CaseNumberCountry] = case when @PrintEntireFamily <> 0 then [ca].[CaseNumber] + ', ' else '' end + [ca].[Country]
								, [ca].[CaseNumber] AS Ca_CaseNumber
								, [ca].[AppId] AS Ca_AppID, [ca].[Country] AS Ca_Country, [c].[CountryName] AS Ca_CountryName, [ca].[Subcase] AS Ca_Subcase
								, [ca].[ApplicationStatus] AS Ca_ApplicationStatus, [as].[ActiveSwitch] AS Ca_ActiveSwitch
								, [Ca_OwnerNames] = 
												LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
												FROM [tblOwner] [o] WITH (NOLOCK)
												INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
												WHERE [oa].[AppID] = [ca].[AppID]
												ORDER BY [oa].[OrderOfEntry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) 
								, [ca].[CaseType] AS Ca_CaseType, [ca].[Fildate] AS Ca_FilDate, [ca].[Issdate] AS Ca_IssDate, [ca].[Expdate] AS Ca_ExpDate
								, [ca].[AppNumber] AS Ca_AppNumber, [ca].[PatNumber] AS Ca_PatNumber
								, case when @IsPatCtryAppTitle_ON = 0 or isnull([i].[InvTitle],'') = isnull([ca].[AppTitle],'') then '' else isnull([ca].[AppTitle],'') end as [Ca_AppTitle]
								, [Ca_AppAbstract]=''	
								, [a].[Agent] AS Ca_Agent, [a].[AgentName] AS Ca_AgentName, [ca].BillingNumber AS Ca_BillingNumber
								, Ca_PatentScore = ca.PatentScore
								, ca.TrackOne AS Ca_TrackOne
								, ca.OtherReferenceNumber AS Ca_OtherReferenceNumber 
								, [Ca_Products] = CASE WHEN @PrintProducts <> 0 THEN
												LEFT(STUFF((SELECT ( '; ' + [pd].[ProductName] )
												FROM [tblPatProduct] [p] WITH (NOLOCK)
												LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId
												WHERE [p].[AppId] = [ca].[AppId]
        										ORDER BY [p].[OrderOfEntry]
        										FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								, [Ca_SubjectMatters] = CASE WHEN @PrintSubjectMatters <> 0 THEN
												LEFT(STUFF((SELECT ( '; ' + [sub].[SubjectMatter] )
												FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK)
												WHERE [sub].[AppId] = [ca].[AppId]
        										ORDER BY [sub].[OrderOfEntry]
        										FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								, [Ca_Inventors] = CASE WHEN @PrintInventors <> 0 Then--and @InventorOnCtryApp <> 0 THEN
												isnull(LEFT(STUFF((SELECT ( '; ' + isnull([ir].[Inventor],'') )
												FROM [tblPatInventor] [ir] WITH (NOLOCK)
												INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
												WHERE [il].[AppId] = [ca].[AppId]
												and not exists(select [iinv].[InventorId] 
												from [tblPatInventorInv] [iinv] with (nolock)
												where [iinv].[InvId] = [ca].[InvId] and [iinv].[InventorId] = [il].[InventorId])
												 ORDER BY [il].[OrderOfEntry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') 
												ELSE '' END
								, [ca].[LastUpdate] AS [Ca_LastUpdate]
								, [Ca_DesCountries] = CASE WHEN @PrintDesCtrys <> 0 THEN 
												LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
												FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
												WHERE [d].[AppId] = [ca].[AppId]
												ORDER BY [d].[DesCountry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								
								, [Ca_ValCountries] = CASE WHEN @PrintValCtrys <> 0 THEN 
												LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
												FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
												WHERE [d].[AppId] = [ca].[AppId] AND GenDate IS NOT NULL AND GenAppId <> 0
												ORDER BY [d].[DesCountry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END

								, [ca].[ApplicationStatusDate] AS Ca_ApplicationStatusDate
								, [t].[FamilyLink] AS Ca_FamilyLink
								, [Ca_AppAssignments] = CASE WHEN @PrintAssignments <> 0 THEN
												LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + [ia].[AssignmentFrom] 
												+@FieldDelimiter+' ' + [ia].[AssignmentTo]
												+@FieldDelimiter+' ' + replace(left(convert(varchar, [ia].[AssignmentDate], @dateformat), 11),' ', '-')
												+@FieldDelimiter+' ' + isnull([ia].[Reel],'')
												+@FieldDelimiter+' ' + isnull([ia].[Frame],'')
												+@FieldDelimiter+' ' + isnull([ia].[AssignmentStatus],'')
												)
												FROM [tblPatAssignmentHistory] [ia] WITH (NOLOCK)
												WHERE [ia].[AppId] = [ca].[AppId]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								, [Ca_RelatedCases] = CASE WHEN @PrintRelatedCases <> 0 THEN
												LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([rc].[Rel_CaseNumber],'')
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
												SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [r].[AppId] AS [Rel_AppID]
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
								, [Ca_Licenses] = CASE WHEN @PrintLicensee <> 0 THEN
												LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL(lic.Lic_Licensor,'')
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
								FROM @t [t]
								INNER JOIN [vwPatCountryApplicationWithScore] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
								inner join [tblPatInvention] [i] with (nolock) on [ca].[InvId] = [i].[InvId] 
								INNER JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
								LEFT JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
								LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ca].AgentID = [a].[AgentID]
								) AS ca
								WHERE ca.Ca_InvID = i.InvId
        						FOR XML PATH( '' )), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Abstracts] = CASE WHEN @PrintAbstract<>0 AND @ElementOutput = 1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(abst.Abs_Language,'')
								+@FieldDelimiter+' '+ISNULL(abst.Abs_Abstract,'') 
								)
								FROM ( 
								Select distinct [a].[InvId] AS Abs_InvID, [a].[Language] AS Abs_Language, [a].[Abstract] AS Abs_Abstract
								From @t [t] 
								inner Join [tblPatAbstract] [a] WITH (NOLOCK) ON [a].[InvId] = [t].[InvId]	
								) AS abst
								WHERE abst.Abs_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[InvId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Priorities] = CASE WHEN @PrintPriority <> 0 AND @ElementOutput = 1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(pri.Pri_Country,'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_CountryName,'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(pri.Pri_AppNumber,'') 
								+@FieldDelimiter+' '+ISNULL(FORMAT(pri.Pri_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT DISTINCT [p].[InvId] AS Pri_InvID, [p].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, [p].[CaseType] AS Pri_CaseType, [p].[AppNumber] AS Pri_AppNumber, [p].[FilDate] AS Pri_FilDate
								FROM @t [t] 
								INNER JOIN [tblPatPriority] [p] WITH (NOLOCK) ON [p].[InvId] = [t].[InvId]
								LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [p].[Country] = [c].[Country]
								) AS pri
								WHERE pri.Pri_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> 0 AND @ElementOutput = 1 THEN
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
								FROM [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK)
								INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
								ORDER BY [m].[CaseNumber], [m].[SubCase]
								) AS rm 
								WHERE rm.RelMat_CaseNumber = [i].[CaseNumber] and rm.RelMat_AppID is null
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	INTO #MainTable
	FROM [tblPatInvention] [i] WITH (NOLOCK) 
	INNER JOIN (SELECT DISTINCT InvId FROM @t) [t] ON [t].[InvId] = [i].[InvId]
	LEFT JOIN [tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
	LEFT JOIN [tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	LEFT JOIN (SELECT [InvId], [Inventor] FROM [tblPatInventorInv] [invtrinv] WITH (NOLOCK) 
				INNER JOIN [tblPatInventor] [invtr] WITH (NOLOCK) ON [invtrinv].[InventorID] = [invtr].[InventorID]
				WHERE @SortOrder = 3) AS [invtrsinv] ON [i].[invid] = [invtrsinv].[invid]
	CROSS APPLY ( 
		VALUES(
			CASE 
				WHEN @SortOrder = 1 THEN null
				WHEN @SortOrder = 2 THEN ISNULL([cl].[ClientName], '')
				WHEN @SortOrder = 3 THEN ISNULL([invtrsinv].[Inventor], '')
			END	
			)
				) AS inv(SortOrder)
	CROSS APPLY
		(VALUES
		(
		CASE WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
		ELSE [i].[FamilyNumber]
		END
		)
		) AS f([FamilyLink])
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)

select DATA_InvID = CASE WHEN Ca_InvID IS NOT null THEN Ca_InvID
					 WHEN Pri_InvID IS NOT null THEN Pri_InvID 
					 WHEN Abs_InvID IS NOT null THEN Abs_InvID
					 WHEN RelMat_InvId IS NOT null THEN RelMat_InvId
					 WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * 
	INTO #SubTable
	from

	(SELECT [t].[InvId] AS Ca_InvID
		, [Ca_CaseNumberCountry] = case when @PrintEntireFamily <> 0 then [ca].[CaseNumber] + ', ' else '' end + [ca].[Country]
		, [ca].[CaseNumber] AS Ca_CaseNumber
	    , [ca].[AppId] AS Ca_AppID, [ca].[Country] AS Ca_Country, [c].[CountryName] AS Ca_CountryName, [ca].[Subcase] AS Ca_Subcase
		, [ca].[ApplicationStatus] AS Ca_ApplicationStatus, [as].[ActiveSwitch] AS Ca_ActiveSwitch
		, [Ca_OwnerNames] = 
						   LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
                           WHERE [oa].[AppID] = [ca].[AppID]
                           ORDER BY [oa].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [ca].[CaseType] AS Ca_CaseType, [ca].[Fildate] AS Ca_FilDate, [ca].[Issdate] AS Ca_IssDate, [ca].[Expdate] AS Ca_ExpDate
        , [ca].[AppNumber] AS Ca_AppNumber, [ca].[PatNumber] AS Ca_PatNumber
        , case when @IsPatCtryAppTitle_ON = 0 or isnull([i].[InvTitle],'') = isnull([ca].[AppTitle],'') then '' else isnull([ca].[AppTitle],'') end as [Ca_AppTitle]
        , [Ca_AppAbstract]=''	
		, [a].[Agent] AS Ca_Agent, [a].[AgentName] AS Ca_AgentName, [ca].BillingNumber AS Ca_BillingNumber
		, Ca_PatentScore = ca.PatentScore
		, ca.TrackOne AS Ca_TrackOne
		, ca.OtherReferenceNumber AS Ca_OtherReferenceNumber 
		, [Ca_Products] = CASE WHEN @PrintProducts <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [pd].[ProductName] )
							FROM [tblPatProduct] [p] WITH (NOLOCK)
							LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId
							WHERE [p].[AppId] = [ca].[AppId]
        					ORDER BY [p].[OrderOfEntry]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
		, [Ca_SubjectMatters] = CASE WHEN @PrintSubjectMatters <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [sub].[SubjectMatter] )
							FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK)
							WHERE [sub].[AppId] = [ca].[AppId]
        					ORDER BY [sub].[OrderOfEntry]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
		, [Ca_Inventors] = CASE WHEN @PrintInventors <> 0 Then--and @InventorOnCtryApp <> 0 THEN
						   isnull(LEFT(STUFF((SELECT ( '; ' + isnull([ir].[Inventor],'') )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[AppId] = [ca].[AppId]
								and not exists(select [iinv].[InventorId] 
												from [tblPatInventorInv] [iinv] with (nolock)
												where [iinv].[InvId] = [ca].[InvId] and [iinv].[InventorId] = [il].[InventorId])
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') 
                          ELSE '' END
		, [ca].[LastUpdate] AS [Ca_LastUpdate]
		, [Ca_DesCountries] = CASE WHEN @PrintDesCtrys <> 0 THEN 
							LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
									FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
									WHERE [d].[AppId] = [ca].[AppId]
									ORDER BY [d].[DesCountry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Ca_ValCountries] = CASE WHEN @PrintValCtrys <> 0 THEN 
												LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
												FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
												WHERE [d].[AppId] = [ca].[AppId] AND GenDate IS NOT NULL AND GenAppId <> 0
												ORDER BY [d].[DesCountry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
		, [ca].[ApplicationStatusDate] AS Ca_ApplicationStatusDate
		, [t].[FamilyLink] AS Ca_FamilyLink
		, [Ca_AppAssignments] = CASE WHEN @PrintAssignments <> 0 THEN
			   LEFT(STUFF((SELECT ( @RecordDelimiter + char(10) + [ia].[AssignmentFrom] 
							+@FieldDelimiter+' ' + [ia].[AssignmentTo]
							+@FieldDelimiter+' ' + replace(left(convert(varchar, [ia].[AssignmentDate], @dateformat), 11),' ', '-')
							+@FieldDelimiter+' ' + isnull([ia].[Reel],'')
							+@FieldDelimiter+' ' + isnull([ia].[Frame],'')
							+@FieldDelimiter+' ' + isnull([ia].[AssignmentStatus],'')
							)
			   FROM [tblPatAssignmentHistory] [ia] WITH (NOLOCK)
			   WHERE [ia].[AppId] = [ca].[AppId]
			   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
			  ELSE '' END
		, [Ca_RelatedCases] = CASE WHEN @PrintRelatedCases <> 0 THEN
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
								SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [r].[AppId] AS [Rel_AppID]
								, [r].[RelatedCaseNumber] AS [Rel_CaseNumber]
								, [RelatedCountry] AS [Rel_Country]
								, [r].[RelatedSubCase] AS [Rel_SubCase]
								, [r].[RelatedCaseType] AS [Rel_CaseType]
								, [r].[RelatedStatus] AS [Rel_ApplicationStatus]
								, [r].[RelatedPatNumber] AS [Rel_PatNumber]
								, [r].[RelatedIssDate] AS [Rel_IssDate]
								, [r].[RelationshipType] AS [Rel_RelationshipType]
								, [r].[Remarks] AS [Rel_Remarks]
								FROM vwPatRelatedCasesUnion r WITH (NOLOCK)
								) AS rc 
								WHERE [rc].[Rel_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Ca_Licenses] = CASE WHEN @PrintLicensee <> 0 THEN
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
								from [dbo].[tblPatLicensee] [l] WITH (NOLOCK)
								) AS lic 
								WHERE lic.Lic_AppID = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, ROW_NUMBER() OVER(PARTITION BY [t].[InvId] ORDER BY [ca].[CaseNumber],[ca].[Country],[ca].[Subcase]) AS Ca_OrderOfEntry 
	FROM @t [t]
	INNER JOIN [vwPatCountryApplicationWithScore] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
	inner join [tblPatInvention] [i] with (nolock) on [ca].[InvId] = [i].[InvId] 
	INNER JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	LEFT JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ca].AgentID = [a].[AgentID]
	WHERE (@PrintCtryApp <>0) AND (@ElementOutput <> 1 OR @SplitApplicationFields=1)	
	) AS CountryApplication

	full outer join
	
	-- 1 tblPatPriorityInv
	(SELECT DISTINCT [p].[InvId] AS Pri_InvID, [p].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, 
	[p].[CaseType] AS Pri_CaseType, [p].[AppNumber] AS Pri_AppNumber, [p].[FilDate] AS Pri_FilDate
	, ROW_NUMBER() OVER(PARTITION BY [p].[InvId] ORDER BY [p].[FilDate] ASC) AS Pri_OrderOfEntry 
	FROM (SELECT DISTINCT InvId FROM @t) [t]
	INNER JOIN [tblPatPriority] [p] WITH (NOLOCK) ON [p].[InvId] = [t].[InvId]
	LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [p].[Country] = [c].[Country]
	WHERE (@PrintPriority <> 0)  AND @ElementOutput <> 1
	) AS PatPriority

	ON 1=0
	full outer join

	-- Abstract
	(Select DISTINCT [a].[InvId] AS Abs_InvID, [a].[Language] AS Abs_Language, [a].[Abstract] AS Abs_Abstract
	, ROW_NUMBER() OVER(PARTITION BY [a].[InvId] ORDER BY OrderOfEntry ASC) AS Abs_OrderOfEntry
	From (SELECT DISTINCT InvId FROM @t) [t] 
	inner Join [tblPatAbstract] [a] WITH (NOLOCK) ON [a].[InvId] = [t].[InvId]	
	WHERE (@PrintAbstract <> 0) AND @ElementOutput <> 1
	) as Abstract

	ON 1=0
	full outer join

	-- RelatedMatters
	(SELECT TOP 100 PERCENT 
								CASE [m].[SubCase] 
								WHEN '' THEN [m].[CaseNumber] 
								ELSE [m].[CaseNumber] + '/' + [m].[SubCase] 
								END AS [RelMat_CaseNumberSubCase]
								, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID, i.InvId AS RelMat_InvId
								, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
								, ROW_NUMBER() OVER(PARTITION BY [i].[InvId] ORDER BY m.CaseNumber, m.SubCase ASC) AS RelMat_OrderOfEntry
								FROM (select distinct InvId from @t ) [t]
								INNER JOIN tblPatInvention [i] ON t.InvId = i.InvId
								INNER JOIN [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK) ON [mp].[CaseNumber] = [i].[CaseNumber] and mp.AppID is null
								INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
	WHERE (@PrintRelatedMatter <> 0) AND @ElementOutput <> 1
	) as RelatedMatters

	ON 1=0
	full outer join

	-- 2 tblPatImageInv
	--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
	--	FROM (SELECT Distinct InvId from @t) [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
	--	INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	--	INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	--	WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND (@SplitApplicationFields = 0 OR @ElementOutput <> 1)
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
	--	, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
	--	FROM (SELECT Distinct InvId from @t) [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
	--	INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	--	INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	--	WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND (@SplitApplicationFields = 0 OR @ElementOutput <> 1)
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
		, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as Img_OrderOfEntry, t.InvId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM (select distinct InvId from @t) [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND (@SplitApplicationFields = 0 OR @ElementOutput <> 1)
		) AS Images
			ON 1=0
	ORDER BY DATA_InvID, Ca_InvID desc, Abs_InvID desc, Pri_InvID desc, RelMat_InvId desc, Img_LinkId desc
				, Ca_OrderOfEntry, Abs_OrderOfEntry, Pri_OrderOfEntry, RelMat_OrderOfEntry, Img_OrderOfEntry option(force order)


	select COUNT([Inv_InvID]) OVER (PARTITION BY [Inv_SortOrder], [Inv_InvID]) AS DATA_MaxOrderOfEntry, 
	ROW_NUMBER() OVER(PARTITION BY [Inv_SortOrder], [Inv_InvID] ORDER BY MainTable.Inv_SortOrder
				, MainTable.Inv_CaseNumber
				) AS DATA_OrderOfEntry, 
	* 
	FROM
	#MainTable AS MainTable
	LEFT JOIN
	(select top 100 PERCENT * from #SubTable 
	ORDER BY DATA_InvID, Ca_InvID desc, Abs_InvID desc, Pri_InvID desc, RelMat_InvId desc, Img_LinkId desc
				, Ca_OrderOfEntry, Abs_OrderOfEntry, Pri_OrderOfEntry, RelMat_OrderOfEntry, Img_OrderOfEntry)
	AS SubTable
	ON MainTable.Inv_InvID = SubTable.Data_InvID
	
	LEFT JOIN
	--(SELECT ImageTable.ParentId AS [Img_LinkId_CA], ImageTable.LineNumber AS [Img_LineNumber_CA], Image1 AS Image1_CA,Image2 AS Image2_CA,Image3 AS Image3_CA,Image4 AS Image4_CA
	--		,Image5 AS Image5_CA,Title1 AS Title1_CA,Title2 AS Title2_CA,Title3 AS Title3_CA,Title4 AS Title4_CA,Title5 AS Title5_CA
	--	FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
	--	FROM (SELECT Distinct InvId from @t) [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
	--	INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	--	INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	--	WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND @SplitApplicationFields = 1 AND @ElementOutput = 1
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
	--	, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
	--	FROM (SELECT Distinct InvId from @t) [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
	--	INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	--	INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	--	WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND @SplitApplicationFields = 1 AND @ElementOutput = 1
	--	) AS SourceTable
	--	) AS T3
	--	PIVOT
	--	(
	--	max(ImageTitle)
	--	FOR RowNumber IN ([0],[1],[2],[3],[4])
	--	) AS PivotTable
	--	) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
	--	) AS Images
		(SELECT distinct Img_ImageFile_CA = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle_CA = doc.DocName
			, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as Img_OrderOfEntry_CA, t.InvId AS Img_LinkId_CA
			,fl.DriveItemId AS Img_DriveItemId_CA, fl.UserFileName AS Img_UserFileName_CA
			FROM (select distinct InvId from @t) [t]
			INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
			INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
			INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
			WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND @SplitApplicationFields = 1 AND @ElementOutput = 1
			) AS Images
		ON Inv_InvID = Images.[Img_LinkId_CA]
		order by MainTable.Inv_SortOrder
				, MainTable.Inv_CaseNumber, DATA_OrderOfEntry
GO
/* ethan 20240308 end*/

/* ty 20240308 */
IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'PMS' and OptionSubKey = 'MyEPOURL')
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('PMS', 'MyEPOURL', 'https://utility2.computerpackages.com/myepoapi/api', 'MyEPO Web Api', null, null, getdate(), getdate())
END
GO
/* ty 20240308 TGIF */