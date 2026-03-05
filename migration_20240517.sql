/* ronald 05142024*/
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
		Insert Into tblPatInventorApp ( AppID, InventorID, IsApplicant, OrderOfEntry, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewAppId, InventorID, IsApplicant, OrderOfEntry, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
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
        Select Distinct @NewAppId,isnull(RelatedAppId,0), RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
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
		Insert Into tblPatInventorInv ( InvId, InventorID, [Percentage],IsApplicant, OrderOfEntry, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewInvId, InventorID, [Percentage], IsApplicant,OrderOfEntry, @CreatedBy, @CreatedBy,getdate(),getdate()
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

	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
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
go

alter table tblQELog
  alter column Attachments varchar(max)
go

/* ronald 05142024 end */

/* jay 05/17/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-05-17'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 05/17/2024 end */