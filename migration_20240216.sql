/* ty 20240212 */

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'ClientFilter' AND Object_ID = Object_ID(N'dbo.tblDMSWorkflow'))
BEGIN
    ALTER TABLE tblDMSWorkflow
	ADD [ClientFilter] [varchar](1000) NULL
END
GO

IF EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS WHERE CONSTRAINT_NAME='IX_tblDMSWorkflow')
BEGIN
	ALTER TABLE [dbo].[tblDMSWorkflow] DROP CONSTRAINT [IX_tblDMSWorkflow]
END
GO


/****** Object:  Trigger [dbo].[tblDMSWorkflow_IU_Trig]    Script Date: 2/12/2024 9:11:56 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   TRIGGER [dbo].[tblDMSWorkflow_IU_Trig]
ON [dbo].[tblDMSWorkflow]
FOR INSERT,UPDATE AS
Begin	
    
	If Exists(Select 1 From inserted i inner join tblDMSWorkflow w On i.ActiveSwitch=w.ActiveSwitch and i.TriggerTypeId=w.TriggerTypeId and i.TriggerValueId=w.TriggerValueId and
	          isnull(i.ClientFilter,'')=isnull(w.ClientFilter,'')			  
			  Where i.WrkId <> w.WrkId
			  )
    Begin
         Rollback 
		 Raiserror ('cannot insert duplicate key', 16, 1);
	End
	
End
GO

ALTER TABLE [dbo].[tblDMSWorkflow] ENABLE TRIGGER [tblDMSWorkflow_IU_Trig]
GO
/* ty 20240212 HAPPY NEW YEAR!! */

/* ronald 20240212*/
ALTER     PROCEDURE [dbo].[procSharePointToDocCopy] (
		@Author nvarchar(255)=null,
		@List as TVP_SharePointToDocCopySync readonly 
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)
  Declare @DateStamp datetime2(7)

  Select Top 1 @DocLibrary=DocLibrary From @List
  Select * Into #tmpSharePointToDocCopy From @List
  Set @DateStamp=getdate()

 If @DocLibrary='Patent'
 Begin
	    Set @SystemType = 'P'
		Update lg Set lg.ScreenCode='Inv',lg.DataKey='InvId' From #tmpSharePointToDocCopy lg Where lg.Screen='Invention'
		Update lg Set lg.ScreenCode='CA',lg.DataKey='AppId' From #tmpSharePointToDocCopy lg Where lg.Screen='Application'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From #tmpSharePointToDocCopy lg Where lg.Screen='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From #tmpSharePointToDocCopy lg Where lg.Screen='Cost'
		Update lg Set lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From #tmpSharePointToDocCopy lg Where lg.Screen='Invention Action'
		Update lg Set lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From #tmpSharePointToDocCopy lg Where lg.Screen='Invention Cost'
 End

 Else If @DocLibrary='Trademark'
 Begin
	    Set @SystemType = 'T'
		Update lg Set lg.ScreenCode='Tmk',lg.DataKey='TmkId' From #tmpSharePointToDocCopy lg Where lg.Screen='Trademark'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From #tmpSharePointToDocCopy lg Where lg.Screen='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From #tmpSharePointToDocCopy lg Where lg.Screen='Cost'
 End

Else If @DocLibrary='General Matter'
Begin
	    Set @SystemType = 'G'
		Update lg Set lg.ScreenCode='GM',lg.DataKey='MatId' From #tmpSharePointToDocCopy lg Where lg.Screen='General Matter'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From #tmpSharePointToDocCopy lg Where lg.Screen='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From #tmpSharePointToDocCopy lg Where lg.Screen='Cost'
End

Else If @DocLibrary='DMS'
Begin
	Set @SystemType = 'D'
	Update lg Set lg.ScreenCode='DMS',lg.DataKey='DMSId' From #tmpSharePointToDocCopy lg Where lg.Screen='DMS'
End

Else If @DocLibrary='Patent Clearance'
Begin
	Set @SystemType = 'E'
	Update lg Set lg.ScreenCode='Pac',lg.DataKey='PacId' From #tmpSharePointToDocCopy lg Where lg.Screen='Patent Clearance'
End

Else If @DocLibrary='Trademark Request'
Begin
	Set @SystemType = 'C'
	Update lg Set lg.ScreenCode='Tmc',lg.DataKey='TmcId' From #tmpSharePointToDocCopy lg Where lg.Screen='Trademark Request'
End

	Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
	Select Distinct @Author,@SystemType,tmp.DataKey,tmp.RecordId,'Documents',0,0,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	getdate(),getdate(),tmp.ScreenCode From #tmpSharePointToDocCopy tmp
	Where not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=tmp.DataKey and f.DataKeyValue=tmp.RecordId and f.FolderName='Documents')

	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
	Select tmp.NewDriveItemId,substring(tmp.NewFileName,charindex('.',tmp.NewFileName)+1,5),
	tmp.NewFileName,f.IsImage,0,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	@DateStamp,@DateStamp
	From tblDocFolder fd Inner Join #tmpSharePointToDocCopy tmp on fd.DataKey=tmp.DataKey and fd.DataKeyValue=tmp.ParentId
	Inner Join tblDocDocument d on d.FolderId=fd.FolderId
	Inner Join tblDocFile f on f.FileId=d.FileId and tmp.SourceDriveItemId=f.DriveItemId
	Where fd.SystemType=@SystemType and not 
	exists(Select 1 From tblDocFile f Where f.DriveItemId=tmp.NewDriveItemId and f.UserFileName=tmp.NewFileName)
 
	Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId)           
	Select Distinct @Author,tmp.NewFileName,fd.FolderId, f.FileId,dSrc.Remarks,dSrc.IsPrivate, dSrc.IsDefault,dSrc.IsPrintOnReport,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	getdate(),getdate(),
	dSrc.Tags,dSrc.IsVerified,dSrc.IncludeInWorkflow,dSrc.IsActRequired,dSrc.[Source],dSrc.DocTypeId
	From tblDocFolder fd Inner Join #tmpSharePointToDocCopy tmp on fd.DataKey=tmp.DataKey and fd.DataKeyValue=tmp.RecordId
	Inner Join 
	(Select ds.*,fds.DataKey,fds.DataKeyValue From tblDocDocument ds Inner Join tblDocFolder fds on ds.FolderId=fds.FolderId Inner Join #tmpSharePointToDocCopy tmps on fds.DataKey=tmps.DataKey 
		and fds.DataKeyValue=tmps.ParentId) dsrc on dsrc.DataKey=tmp.DataKey and dsrc.DataKeyValue=tmp.ParentId
	Inner Join tblDocFile f on f.DriveItemId=tmp.NewDriveItemId and f.UserFileName=tmp.NewFileName
	Where fd.SystemType=@SystemType 
	And not exists(select 1 from tblDocDocument d Where d.FolderId=fd.FolderId and d.FileId=f.FileId)
	


End
go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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

			   If @CopyRemarks = 1
			     Set @ToFields = @ToFields + ',[Remarks]'
			     Set @FromFields = @FromFields + ',[Remarks]'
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


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER     PROCEDURE [dbo].[procDMSDisclosureCopy] (
	@OldDMSId int, 
	@NewDMSId int, 
	@CreatedBy varchar(20),
	@CopyCaseInfo bit,
	@CopyInventors bit,
	@CopyAbstract bit,
	@CopyRemarks bit,
	@CopyKeywords bit,
	@CopyImages bit,
	@CopiedQuestions nvarchar(max)	
	)
AS

Set NoCount On

Begin Try
	Begin Transaction

	If @CopyInventors=1
	Begin
		Insert Into tblDMSInventor (DMSId, InventorID, [Percentage], IsDefaultInventor, Initial, InitialDate, OrderOfEntry, Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		Select @NewDMSId, old.InventorID, old.[Percentage], old.IsDefaultInventor, null, null, old.OrderOfEntry, old.Remarks, @CreatedBy, @CreatedBy, GETDATE(), GETDATE()
		From tblDMSInventor old 
		Left Join tblDMSInventor new ON old.InventorID = new.InventorID AND new.DMSId = @NewDMSId
		Where old.DMSId = @OldDMSId AND new.DMSId is null
	End
	
	If @CopyKeywords=1
	Begin
		Insert Into tblDMSKeyword (DMSId, Keyword, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewDMSId, Keyword, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblDMSKeyword WHERE (DMSId=@OldDMSId)
	END
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
		Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewDMSId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder 
		Where SystemType='D' and DataKey='DMSId' and DataKeyValue=@OldDMSId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport, @CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy 
		From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder 
							Where SystemType='D' and DataKey='DMSId' 
							and FolderName=tmp.FolderName 
							and ParentFolderID=tmp.ParentFolderId 
							and DataKeyValue=@OldDMSId)
	END	

	--QUESTIONS
	IF (@CopiedQuestions IS NOT NULL AND @CopiedQuestions <> '')
	BEGIN
		CREATE TABLE #tempGroupIds (GroupId INT)
		INSERT INTO #tempGroupIds
		SELECT CAST(value AS INT) FROM string_split(@CopiedQuestions, '|') WHERE value <> '' AND ISNUMERIC(value) > 0

		--Questions are added during creation of the record and based on Questionnaire in Utility, only need to update Answer values
		UPDATE new
		SET new.Answer = old.Answer
		FROM (SELECT new.DMSId, new.Answer, guideNew.QuestionId, guideNew.GroupId 
				FROM tblDMSQuestion AS new 
				INNER JOIN tblDMSQuestionGuide AS guideNew ON new.QuestionId = guideNew.QuestionId) 
				AS new
		INNER JOIN (SELECT old.DMSId, old.Answer, guideOld.QuestionId, guideOld.GroupId 
						FROM tblDMSQuestion AS old 
						INNER JOIN tblDMSQuestionGuide AS guideOld ON old.QuestionId = guideOld.QuestionId) 
				AS old ON new.QuestionId = old.QuestionId AND new.GroupId = old.GroupId
		WHERE new.DMSId = @NewDMSId AND old.DMSId = @OldDMSId AND old.GroupId IN (SELECT GroupId FROM #tempGroupIds)

		--INSERT INTO tblDMSQuestion(DMSId, CreatedBy, DateCreated, UpdatedBy, LastUpdate, Answer, QuestionId)
		--	SELECT @NewDMSId, @CreatedBy, GETDATE(), @CreatedBy, GETDATE(), q.Answer, g.QuestionId 
		--	FROM tblDMSQuestion q 
		--	INNER JOIN tblDMSQuestionGuide g ON q.QuestionId = g.QuestionId
		--	WHERE q.DMSId = @OldDMSId AND g.AddToFuture = 1
		--	AND g.GroupId IN (SELECT DISTINCT GroupId FROM #tempGroupIds)
		DROP TABLE #tempGroupIds
	END

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   Procedure [dbo].[procGmMatterCopy] (
	@OldMatId int, 
	@NewMatId int, 
	@CreatedBy varchar(20),
	@CopyCaseInfo bit,
	@CopyCountries bit,
	@CopyAttorney bit,
	@CopyOtherParties bit,
	@CopyTrademarks bit,
	@CopyPatents bit,
	@CopyKeywords bit,
	@CopyImages bit,
	@CopyRelatedCases bit,
	@CopyProducts bit=0
	)
AS

Set NoCount On

Begin Try
	Begin Transaction
	If @CopyCountries=1
	Begin
		Insert Into tblGMMatterCountry (MatId, Country, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, Country, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterCountry WHERE (MatId=@OldMatId)
	END
	If @CopyAttorney=1
	Begin
		Insert Into tblGMMatterAttorney (MatId, AttorneyID, OrderOfEntry, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, AttorneyID, OrderOfEntry, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterAttorney WHERE (MatId=@OldMatId)
	END
	If @CopyOtherParties=1
	Begin
		Insert Into tblGMMatterOtherParty (MatId, OtherParty, OtherPartyType, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, OtherParty, OtherPartyType, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterOtherParty WHERE (MatId=@OldMatId)
	END
	If @CopyTrademarks=1
	Begin
		Insert Into tblGMMatterTrademark (MatId, TmkId, CaseNumber, Country, SubCase, Trademark, AppNumber, RegNumber, PubNumber, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, TmkId, CaseNumber, Country, SubCase, Trademark, AppNumber, RegNumber, PubNumber, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterTrademark WHERE (MatId=@OldMatId)

		Insert Into tblGMMatterOtherPartyTrademark (MatId, OtherPartyTrademark, Country, AppNumber, FilDate, RegNumber, RegDate, PubNumber, PubDate, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, OtherPartyTrademark, Country, AppNumber, FilDate, RegNumber, RegDate, PubNumber, PubDate, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterOtherPartyTrademark WHERE (MatId=@OldMatId)
	END
	If @CopyPatents=1
	Begin
		Insert Into tblGMMatterPatent (MatId, InvID, AppID, CaseNumber, Country, SubCase, Patent, AppNumber, PatNumber, PubNumber, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, InvID, AppID, CaseNumber, Country, SubCase, Patent, AppNumber, PatNumber, PubNumber, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterPatent WHERE (MatId=@OldMatId)

		Insert Into tblGMMatterOtherPartyPatent (MatId, OtherPartyPatent, Country, AppNumber, FilDate, PatNumber, IssDate, PubNumber, PubDate, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, OtherPartyPatent, Country, AppNumber, FilDate, PatNumber, IssDate, PubNumber, PubDate, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterOtherPartyPatent WHERE (MatId=@OldMatId)
	END
	If @CopyKeywords=1
	Begin
		Insert Into tblGMMatterKeyword (MatId, Keyword, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, Keyword, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterKeyword WHERE (MatId=@OldMatId)
	END
	
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
        Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewMatId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder Where SystemType='G' and DataKey='MatId' and DataKeyValue=@OldMatId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,@CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder Where SystemType='G' and DataKey='MatId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and DataKeyValue=@OldMatId)

	END
	If @CopyRelatedCases=1
	Begin
		Insert Into tblGMMatterRelatedMatter (MatId, RelatedId, CaseNumber, MatterTitle, MatterStatus, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewMatId, RelatedId, CaseNumber, MatterTitle, MatterStatus, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblGMMatterRelatedMatter WHERE (MatId=@OldMatId)
	END
	If @CopyProducts=1
	    Begin
		  Insert Into tblGMProduct(MatId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
		  Select @NewMatId, prod.ProductId, prod.OrderOfEntry,@CreatedBy,@CreatedBy,getdate(),getdate()
		  From tblGMProduct prod
				WHERE prod.MatId = @OldMatId
	    End

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procPacClearanceCopy] (
	@OldPacId int, 
	@NewPacId int, 
	@CreatedBy varchar(20),
	@CopyCaseInfo bit,	
	@CopyKeywords bit,
	@CopyImages bit,
	@CopiedQuestions nvarchar(max)
	)
AS

Set NoCount On

Begin Try
	Begin Transaction
	
	If @CopyKeywords=1
	Begin
		Insert Into tblPacKeyword (PacId, Keyword, OrderOfEntry, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewPacId, Keyword, OrderOfEntry, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblPacKeyword WHERE (PacId=@OldPacId)
	END
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
		Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewPacId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder 
		Where SystemType='E' and DataKey='PacId' and DataKeyValue=@OldPacId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport, @CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy 
		From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder 
							Where SystemType='E' and DataKey='PacId' 
							and FolderName=tmp.FolderName 
							and ParentFolderID=tmp.ParentFolderId 
							and DataKeyValue=@OldPacId)

		--Insert Into tblPacImage( ParentId, ImageTitle, ImageFile, ThumbnailFile, UserFileName, IsPrintOnReport, ImageTypeID, ImageDate, ImageSource, OrderOfEntry, Remarks,  FileId,FileSize,IsDefault,IsPublic, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
  -- 		Select @NewPacId, ImageTitle, ImageFile, ThumbnailFile, UserFileName, IsPrintOnReport, ImageTypeID, ImageDate, ImageSource, OrderOfEntry, Remarks,  FileId,FileSize,IsDefault,IsPublic, @CreatedBy, @CreatedBy,getdate(),getdate()
  --     	From tblPacImage WHERE (ParentId=@OldPacId)
	END

	--QUESTIONS
	IF (@CopiedQuestions IS NOT NULL AND @CopiedQuestions <> '')
	BEGIN
		CREATE TABLE #tempGroupIds (GroupId INT)
		INSERT INTO #tempGroupIds
		SELECT CAST(value AS INT) FROM string_split(@CopiedQuestions, '|') WHERE value <> '' AND ISNUMERIC(value) > 0

		--Questions are added during creation of the record and based on Questionnaire in Utility, only need to update Answer values
		UPDATE new
		SET new.Answer = old.Answer
		FROM (SELECT new.PacId, new.Answer, guideNew.QuestionId, guideNew.GroupId 
				FROM tblPacQuestion AS new 
				INNER JOIN tblPacQuestionGuide AS guideNew ON new.QuestionId = guideNew.QuestionId) 
				AS new
		INNER JOIN (SELECT old.PacId, old.Answer, guideOld.QuestionId, guideOld.GroupId 
						FROM tblPacQuestion AS old 
						INNER JOIN tblPacQuestionGuide AS guideOld ON old.QuestionId = guideOld.QuestionId) 
				AS old ON new.QuestionId = old.QuestionId AND new.GroupId = old.GroupId
		WHERE new.PacId = @NewPacId AND old.PacId = @OldPacId AND old.GroupId IN (SELECT GroupId FROM #tempGroupIds)

		--INSERT INTO tblDMSQuestion(DMSId, CreatedBy, DateCreated, UpdatedBy, LastUpdate, Answer, QuestionId)
		--	SELECT @NewDMSId, @CreatedBy, GETDATE(), @CreatedBy, GETDATE(), q.Answer, g.QuestionId 
		--	FROM tblDMSQuestion q 
		--	INNER JOIN tblDMSQuestionGuide g ON q.QuestionId = g.QuestionId
		--	WHERE q.DMSId = @OldDMSId AND g.AddToFuture = 1
		--	AND g.GroupId IN (SELECT DISTINCT GroupId FROM #tempGroupIds)
		DROP TABLE #tempGroupIds
	END
	

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procTmcClearanceCopy] (
	@OldTmcId int, 
	@NewTmcId int, 
	@CreatedBy varchar(20),
	@CopyCaseInfo bit,	
	@CopyCountries bit,
	@CopyRequestedTerm bit,
	@CopyKeywords bit,
	@CopyImages bit,
	@CopiedQuestions nvarchar(max)
	)
AS

Set NoCount On

Begin Try
	Begin Transaction
	
	If @CopyKeywords=1
	Begin
		Insert Into tblTmcKeyword (TmcId, Keyword, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
   		Select @NewTmcId, Keyword, @CreatedBy, @CreatedBy,getdate(),getdate()
       	From tblTmcKeyword WHERE (TmcId=@OldTmcId)
	END
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
		Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewTmcId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder 
		Where SystemType='C' and DataKey='TmcId' and DataKeyValue=@OldTmcId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport, @CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy 
		From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder 
							Where SystemType='C' and DataKey='TmcId' 
							and FolderName=tmp.FolderName 
							and ParentFolderID=tmp.ParentFolderId 
							and DataKeyValue=@OldTmcId)
		
	END
	
	--QUESTIONS
	IF (@CopiedQuestions IS NOT NULL AND @CopiedQuestions <> '')
	BEGIN
		CREATE TABLE #tempGroupIds (GroupId INT)
		INSERT INTO #tempGroupIds
		SELECT CAST(value AS INT) FROM string_split(@CopiedQuestions, '|') WHERE value <> '' AND ISNUMERIC(value) > 0

		--Questions are added during creation of the record and based on Questionnaire in Utility, only need to update Answer values
		UPDATE new
		SET new.Answer = old.Answer
		FROM (SELECT new.TmcId, new.Answer, guideNew.QuestionId, guideNew.GroupId 
				FROM tblTmcQuestion AS new 
				INNER JOIN tblTmcQuestionGuide AS guideNew ON new.QuestionId = guideNew.QuestionId) 
				AS new
		INNER JOIN (SELECT old.TmcId, old.Answer, guideOld.QuestionId, guideOld.GroupId 
						FROM tblTmcQuestion AS old 
						INNER JOIN tblTmcQuestionGuide AS guideOld ON old.QuestionId = guideOld.QuestionId) 
				AS old ON new.QuestionId = old.QuestionId AND new.GroupId = old.GroupId
		WHERE new.TmcId = @NewTmcId AND old.TmcId = @OldTmcId AND old.GroupId IN (SELECT GroupId FROM #tempGroupIds)

		--INSERT INTO tblDMSQuestion(DMSId, CreatedBy, DateCreated, UpdatedBy, LastUpdate, Answer, QuestionId)
		--	SELECT @NewDMSId, @CreatedBy, GETDATE(), @CreatedBy, GETDATE(), q.Answer, g.QuestionId 
		--	FROM tblDMSQuestion q 
		--	INNER JOIN tblDMSQuestionGuide g ON q.QuestionId = g.QuestionId
		--	WHERE q.DMSId = @OldDMSId AND g.AddToFuture = 1
		--	AND g.GroupId IN (SELECT DISTINCT GroupId FROM #tempGroupIds)
		DROP TABLE #tempGroupIds
	END

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go

/* ronald 20240212 end*/

/* ronald 20240213*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER   PROCEDURE [dbo].[procSysQuickDocketLookUp]
	(    @Action int = 1 
		, @SystemType varchar(50) = ''			
		
	)
AS BEGIN
	-- check system types
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0
	Declare @IsRTS_On bit = 0
	Declare @IsTL_On bit = 0

	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemType = IsNull(@SystemType,'')
	If @SystemType <> '' Begin
		If Charindex('|P|', @SystemType) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemType) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemType) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0
		If Charindex('|L|', @SystemType) > 0 Set @IsRTS_On = 1 Else Set @IsRTS_On = 0
		If Charindex('|M|', @SystemType) > 0 Set @IsTL_On = 1 Else Set @IsTL_On = 0
	End

    Declare @PatTitleOnCtryApp bit=0
    If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsPatCtryAppTitle_ON' And OptionValue='yes') 
       Set @PatTitleOnCtryApp=1

	Declare @EntityFilterType char(1)
	Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)
	Set @EntityFilterType = isnull(@EntityFilterType,'')

    Declare @RespOfficePatFilter varchar(max)
	Set @RespOfficePatFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar)  

	Declare @RespOfficeTmkFilter varchar(max)
    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar)  

	Declare @RespOfficeGmFilter varchar(max)
    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar)  
    
	Declare @EntityFilter varchar(max)
	Set @EntityFilter = cast(SESSION_CONTEXT(N'EntityFilter') as varchar)

	----------------------
	-- Responsible Office
	----------------------
	If @Action = 1 Begin
	 if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
 	    Select ro.RespOffice from tblCPiRespOffices ro Where (@IsPatent_On=1 or @IsRTS_On=1) and 
		       exists(Select 1 From tblPatCountryApplication ca where ca.RespOffice=ro.respOffice)
		Union
		Select ro.RespOffice from tblCPiRespOffices ro Where (@IsTrademark_On=1 or @IsTL_On=1) and exists(Select 1 From tblTmkTrademark tmk where tmk.RespOffice=ro.RespOffice)
		Union
		Select ro.RespOffice from tblCPiRespOffices ro Where @IsGenMatter_On=1 and 
		      exists(Select 1 From tblGMMatter gm Where gm.RespOffice=ro.RespOffice)
	 Else
	    Select ro.RespOffice from tblCPiRespOffices ro Where (@IsPatent_On=1 or @IsRTS_On=1) and 
		       exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca where ca.RespOffice=ro.respOffice)
		Union
		Select ro.RespOffice from tblCPiRespOffices ro Where (@IsTrademark_On=1 or @IsTL_On=1) and exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk where tmk.RespOffice=ro.RespOffice)
		Union
		Select ro.RespOffice from tblCPiRespOffices ro Where @IsGenMatter_On=1 and 
		      exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm Where gm.RespOffice=ro.RespOffice)
	End

	
	-----------------
	---- Action Type
	-----------------
	Else If @Action = 2 Begin
	   if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
			Select  ActionType from 
				(Select  ad.ActionType from tblPatCountryApplication ca 
						Inner Join tblPatActionDue ad  on ad.AppId=ca.AppId
						Where  @IsPatent_On=1
				Union
				Select ad.ActionType from tblTmkTrademark tmk 
						Inner Join tblTmkActionDue ad  on ad.TmkId=tmk.TmkId Where @IsTrademark_On=1
				Union
				Select ad.ActionType from tblGMMatter gm 
						Inner Join tblGMActionDue ad  on ad.MatId=gm.MatId Where @IsGenMatter_On=1
				) t Order by ActionType
       else
		   Select  ActionType from 
			(Select  ad.ActionType from fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca 
					Inner Join tblPatActionDue ad  on ad.AppId=ca.AppId
					Where  @IsPatent_On=1
			Union
			Select ad.ActionType from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk 
					Inner Join tblTmkActionDue ad  on ad.TmkId=tmk.TmkId Where @IsTrademark_On=1
			Union
			Select ad.ActionType from fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm 
					Inner Join tblGMActionDue ad  on ad.MatId=gm.MatId
					Where  @IsGenMatter_On=1 
			) t Order by ActionType

	End

	-----------------
	---- ActionDue
	-----------------
	Else If @Action = 3 Begin
	  if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
	    Select  ActionDue from 
		 (Select dd.ActionDue from tblPatCountryApplication ca 
		        Inner Join tblPatActionDue ad  on ad.AppId=ca.AppId
				Inner Join tblPatDueDate dd  on dd.ActId=ad.ActId
			    Where  @IsPatent_On=1 
		Union
		Select dd.ActionDue from tblTmkTrademark tmk 
		        Inner Join tblTmkActionDue ad  on ad.TmkId=tmk.TmkId
				Inner Join tblTmkDueDate dd  on dd.ActId=ad.ActId Where @IsTrademark_On=1
		Union
		Select dd.ActionDue from tblGMMatter gm 
		        Inner Join tblGMActionDue ad  on ad.MatId=gm.MatId
				Inner Join tblGMDueDate dd  on dd.ActId=ad.ActId
		        Where  @IsGenMatter_On=1 
		) t Order by ActionDue
	 Else
	    Select  ActionDue from 
		(Select dd.ActionDue from fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca 
		        Inner Join tblPatActionDue ad  on ad.AppId=ca.AppId
				Inner Join tblPatDueDate dd  on dd.ActId=ad.ActId
			    Where  @IsPatent_On=1 
		Union
		Select dd.ActionDue from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk 
		        Inner Join tblTmkActionDue ad  on ad.TmkId=tmk.TmkId
				Inner Join tblTmkDueDate dd  on dd.ActId=ad.ActId Where @IsTrademark_On=1
		Union
		Select dd.ActionDue from fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm 
		        Inner Join tblGMActionDue ad  on ad.MatId=gm.MatId
				Inner Join tblGMDueDate dd  on dd.ActId=ad.ActId
		        Where  @IsGenMatter_On=1 
		) t Order by ActionDue
	End

	----------------
	-- Responsible
	----------------
	--Else If @Action = 4 Begin
	--	Select Distinct Responsible, ResponsibleName as ResponsibleName from 
	--		(Select a.Attorney As Responsible, a.AttorneyName as ResponsibleName from vwPatApplication_Filter_RespOffice_Entity ca 
	--				Inner Join tblPatActionDue ad  on ad.AppId=ca.AppId
	--				Inner Join tblAttorney a  on a.AttorneyID=ad.ResponsibleID
	--				Where  @IsPatent_On=1 and (@EntityFilterType <> '5' or (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId))) 
	--		Union
	--		Select a.Attorney As Responsible, a.AttorneyName as ResponsibleName from vwTmkTrademark_Filter_RespOffice_Entity tmk 
	--				Inner Join tblTmkActionDue ad  on ad.TmkId=tmk.TmkId
	--				Inner Join tblAttorney a  on a.AttorneyID=ad.ResponsibleID Where @IsTrademark_On=1
	--		Union
	--		Select a.Attorney As Responsible, a.AttorneyName as ResponsibleName from vwGMMatter_Filter_RespOffice_Entity gm 
	--				Inner Join tblGMActionDue ad  on ad.MatId=gm.MatId
	--				Inner Join tblAttorney a  on a.AttorneyID=ad.ResponsibleID
	--				Where  @IsGenMatter_On=1 and (@EntityFilterType <> '4' or (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=gm.MatId))) 
	--		) t 
	--End


	Else If @Action = 5 Begin
	   	   if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
	   Begin
	      Select a.Attorney, a.AttorneyName From tblAttorney a  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  
			   (
			   --faster than using OR on attorneys at once
			   Exists(Select 1 From tblPatInvention inv  Where inv.Attorney1ID=a.AttorneyID )  or
			   Exists(Select 1 From tblPatInvention inv  Where inv.Attorney2ID=a.AttorneyID )  or
			   Exists(Select 1 From tblPatInvention inv  Where inv.Attorney3ID=a.AttorneyID )  or
			   Exists(Select 1 From tblPatInvention inv  Where inv.Attorney4ID=a.AttorneyID )  or
			   Exists(Select 1 From tblPatInvention inv  Where inv.Attorney5ID=a.AttorneyID )  or
			   Exists(Select 1 From tblPatActionDue ad  Where ad.ResponsibleID=a.AttorneyID )  or
			   Exists(Select 1 From tblPatDueDate dd  Where dd.AttorneyID=a.AttorneyID )  
			   )
		   
		   Union
		   Select a.Attorney, a.AttorneyName From tblAttorney a  
			   Where (@IsTrademark_On=1 or @IsTL_On=1) and
			   (
			   Exists(Select 1 From tblTmkTrademark tmk  Where tmk.Attorney1ID=a.AttorneyID)  or
			   Exists(Select 1 From tblTmkTrademark tmk  Where tmk.Attorney2ID=a.AttorneyID)  or
			   Exists(Select 1 From tblTmkTrademark tmk  Where tmk.Attorney3ID=a.AttorneyID)  or
			   Exists(Select 1 From tblTmkTrademark tmk  Where tmk.Attorney4ID=a.AttorneyID)  or
			   Exists(Select 1 From tblTmkTrademark tmk  Where tmk.Attorney5ID=a.AttorneyID)  or
			   Exists(Select 1 From tblTmkActionDue ad  Where ad.ResponsibleID=a.AttorneyID )  or
			   Exists(Select 1 From tblTmkDueDate dd  Where dd.AttorneyID=a.AttorneyID )  
			   )
		   
		  Union
		   Select a.Attorney, a.AttorneyName From tblAttorney a  
			   Where (@IsGenMatter_On=1 and  
			   (
			     Exists(Select 1 From tblGMMatter gm  Inner Join tblGMMatterAttorney gmAtty On gmAtty.MatId=gm.MatId Where gmAtty.AttorneyID=a.AttorneyID) or
				 Exists(Select 1 From tblGMActionDue ad  Where ad.ResponsibleID=a.AttorneyID )  or
			     Exists(Select 1 From tblGMDueDate dd  Where dd.AttorneyID=a.AttorneyID )  
			   ))
	   End
	    Else Begin
		   Select a.Attorney, a.AttorneyName From tblAttorney a  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  
			   (
			     Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where ca.Attorney1ID=a.AttorneyID
			            or ca.Attorney2ID=a.AttorneyID or ca.Attorney3ID=a.AttorneyID or ca.Attorney4ID=a.AttorneyID or ca.Attorney5ID=a.AttorneyID) or
                 Exists(Select 1 From tblPatActionDue ad  Where ad.ResponsibleID=a.AttorneyID And Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca Where ca.AppId=ad.AppId)) or
				 Exists(Select 1 From tblPatDueDate dd Inner Join  tblPatActionDue ad On ad.ActId=dd.ActId  Where dd.AttorneyID=a.AttorneyID And Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca Where ca.AppId=ad.AppId)) 
			   )
		   Union
		   Select a.Attorney, a.AttorneyName From tblAttorney a  
			   Where (@IsTrademark_On=1 or @IsTL_On=1) and
			   (
			   
			     Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where tmk.Attorney1ID=a.AttorneyID
			          or tmk.Attorney2ID=a.AttorneyID or tmk.Attorney3ID=a.AttorneyID or tmk.Attorney4ID=a.AttorneyID or tmk.Attorney5ID=a.AttorneyID) or
                 Exists(Select 1 From tblTmkActionDue ad  Where ad.ResponsibleID=a.AttorneyID And Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk Where tmk.TmkId=ad.TmkId)) or
				 Exists(Select 1 From tblTmkDueDate dd Inner Join  tblTmkActionDue ad On ad.ActId=dd.ActId  Where dd.AttorneyID=a.AttorneyID And Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk Where tmk.TmkId=ad.TmkId)) 
			   ) 
		  Union
		   Select a.Attorney, a.AttorneyName From tblAttorney a  
			   Where (@IsGenMatter_On=1 and  
			      Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm  Inner Join tblGMMatterAttorney gmAtty On gmAtty.MatId=gm.MatId Where gmAtty.AttorneyID=a.AttorneyID) or
                 Exists(Select 1 From tblGMActionDue ad  Where ad.ResponsibleID=a.AttorneyID And Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm Where gm.MatId=ad.MatId)) or
				 Exists(Select 1 From tblGMDueDate dd Inner Join  tblGMActionDue ad On ad.ActId=dd.ActId  Where dd.AttorneyID=a.AttorneyID And Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm Where gm.MatId=ad.MatId)) 

			   )
	   End
	End

	-----------------
	---- CaseNumber
	-----------------
	Else If @Action = 6 Begin
	if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
	   Select  CaseNumber from 
			(Select ca.CaseNumber from tblPatCountryApplication ca 
			      Where  (@IsPatent_On=1 or @IsRTS_On=1) 
			Union
			Select tmk.CaseNumber from tblTmkTrademark tmk Where (@IsTrademark_On=1 or @IsTL_On=1)
			Union
			Select gm.CaseNumber from tblGMMatter gm  Where  @IsGenMatter_On=1 
			) t Order by CaseNumber
	 Else
	   Select  CaseNumber from 
			(Select ca.CaseNumber from fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca 
			      Where  (@IsPatent_On=1 or @IsRTS_On=1) 
			Union
			Select tmk.CaseNumber from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk Where (@IsTrademark_On=1 or @IsTL_On=1)
			Union
			Select gm.CaseNumber from fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm 
		          Where  @IsGenMatter_On=1 
			) t Order by CaseNumber
	End

	-----------------
	---- Country
	-----------------
	Else If @Action = 7	Begin
	  if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
		   Select c.Country, c.CountryName From tblPatCountry c  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatCountryApplication ca  Where ca.Country=c.Country) 
		   Union
		   Select c.Country, c.CountryName From tblTmkCountry c  
			   Where (@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From tblTmkTrademark tmk  Where tmk.Country=c.Country)
		  Union
		  Select c.Country, c.CountryName From tblGmCountry c  
			   Where @IsGenMatter_On=1 and  Exists(Select 1 From tblGMMatter gm  Inner Join tblGMMatterCountry gmCtry On gmCtry.MatId=gm.MatId)
	  Else
		   Select c.Country, c.CountryName From tblPatCountry c  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where (ca.Country=c.Country)) 
		   Union
		   Select c.Country, c.CountryName From tblTmkCountry c  
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where tmk.Country=c.Country))
		  Union
		  Select c.Country, c.CountryName From tblGmCountry c  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm  Inner Join tblGMMatterCountry gmCtry On gmCtry.MatId=gm.MatId))
	End

	-----------------
	---- CaseType, MatterType
	-----------------
	Else If @Action = 8	Begin
	   if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
	      Select c.CaseType,c.[Description] From tblPatCaseType c  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatCountryApplication ca  Where (ca.CaseType=c.CaseType)) 
		   
		   Union
	   		   Select c.CaseType,c.[Description] From tblTmkCaseType c  
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From tblTmkTrademark tmk  Where tmk.CaseType=c.CaseType))
		   
		  Union
		  Select c.MatterType as CaseType,c.[Description] From tblGMMatterType c  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From tblGMMatter gm  Where c.MatterType=gm.MatterType)) 
	   Else
		   Select c.CaseType,c.[Description] From tblPatCaseType c  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where (ca.CaseType=c.CaseType)) 
		   
		   Union
	   		   Select c.CaseType,c.[Description] From tblTmkCaseType c  
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where tmk.CaseType=c.CaseType))
		   
		  Union
		  Select c.MatterType as CaseType,c.[Description] From tblGMMatterType c  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm  Where c.MatterType=gm.MatterType)) 
		   
	End

	-----------------
	---- Client
	-----------------
	Else If @Action = 9	Begin
		if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
		   Select c.Client, c.ClientName From tblClient c  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatInvention inv  Where (inv.ClientId=c.ClientId)) 
		   Union
		   Select c.Client, c.ClientName From tblClient c  
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From tblTmkTrademark tmk  Where tmk.ClientId=c.ClientId))
		   Union
		   Select c.Client, c.ClientName From tblClient c  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From tblGMMatter gm Where c.ClientId=gm.ClientId)) 
		 Else
		   Select c.Client, c.ClientName From tblClient c  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where (ca.ClientId=c.ClientId)) 
		   
		   Union
		   Select c.Client, c.ClientName From tblClient c  
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where tmk.ClientId=c.ClientId))
		   
		  Union
		  Select c.Client, c.ClientName From tblClient c  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm Where c.ClientId=gm.ClientId)) 
			   
	End

	-----------------
	---- Client Reference
	-----------------
	Else If @Action = 10	Begin
		if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
		   Select  ClientRef from 
				(Select ca.AppClientRef as ClientRef from tblPatCountryApplication ca 
					  Where  (@IsPatent_On=1 or @IsRTS_On=1) 
				Union
				Select tmk.ClientRef from tblTmkTrademark tmk Where (@IsTrademark_On=1 or @IsTL_On=1)
				Union
				Select gm.ClientRef from tblGMMatter gm 
				) t Order By ClientRef
		 Else
		   Select  ClientRef from 
				(Select ca.AppClientRef as ClientRef from fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca 
					  Where  (@IsPatent_On=1 or @IsRTS_On=1) 
				Union
				Select tmk.ClientRef from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk Where (@IsTrademark_On=1 or @IsTL_On=1)
				Union
				Select gm.ClientRef from fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm 
				) t Order By ClientRef
	End

	-----------------
	---- Owner
	-----------------
	Else If @Action = 11	Begin
		if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 

			--faster if ca.ownerid and inv.ownerid are separated
			 Select o.[Owner], o.OwnerName From tblOwner o
				   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatOwnerApp oa  Where oa.OwnerId=o.OwnerId)
			 Union 
			 Select o.[Owner], o.OwnerName From tblOwner o
				   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatOwnerInv oi  Where oi.OwnerId=o.OwnerId)
			Union
			   Select o.[Owner], o.OwnerName From tblOwner o
				   Where (@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From tblTmkOwner ot  Where (ot.OwnerId=o.OwnerId))
		 Else
         Begin
   --          Select o.[Owner], o.OwnerName From tblOwner o
			--	   Where (@IsPatent_On=1 or @IsRTS_On=1) and  
			--	      Exists(Select 1 From vwPatOwnerApp_Filter oa  Where oa.OwnerId=o.OwnerId)
			--Union
			--   Select o.[Owner], o.OwnerName From tblOwner o
			--	   Where (@IsTrademark_On=1 or @IsTL_On=1) and   Exists(Select 1 From vwTmkOwner_Filter ot  Where ot.OwnerId=o.OwnerId)

			Select o.[Owner], o.OwnerName From tblOwner o
				   Inner Join vwPatOwnerApp_Filter oa on oa.OwnerId=o.OwnerId
				   Where (@IsPatent_On=1 or @IsRTS_On=1) And
				        Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where (ca.AppId=oa.AppId)) 
			Union
			   Select o.[Owner], o.OwnerName From tblOwner o
			   Inner Join vwTmkOwner_Filter ot on ot.OwnerId=o.OwnerId
				   Where (@IsTrademark_On=1 or @IsTL_On=1) and   
				   Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where (tmk.TmkId=ot.TmkId)) 
		End		   
				   
	End

	----------------
	---- Indicator
	----------------
	Else If @Action = 12 Begin
	   Select Indicator From tblPatIndicator Where (@IsPatent_On=1 or @IsRTS_On=1)
	   Union
	   Select Indicator From tblTmkIndicator Where (@IsTrademark_On=1 or @IsTL_On=1)
	   Union
	   Select Indicator From tblGmIndicator Where @IsGenMatter_On=1
	End

	-----------------
	---- Agent
	-----------------
	Else If @Action = 13	Begin
		if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
			Select a.Agent, a.AgentName From tblAgent a  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatCountryApplication ca  Where ca.AgentId=a.AgentId) 
		   Union
		   Select a.Agent, a.AgentName From tblAgent a  
			   Where (@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From tblTmkTrademark tmk  Where tmk.AgentId=a.AgentId)
		   Union
		   Select a.Agent, a.AgentName From tblAgent a  
			   Where @IsGenMatter_On=1 and  Exists(Select 1 From tblGMMatter gm Where a.AgentId=gm.AgentId) 
		 Else
		 Select a.Agent, a.AgentName From tblAgent a  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where (ca.AgentId=a.AgentId)) 
		   Union
		   Select a.Agent, a.AgentName From tblAgent a  
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where tmk.AgentId=a.AgentId))
		   
		  Union
		  Select a.Agent, a.AgentName From tblAgent a  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm Where a.AgentId=gm.AgentId)) 
	End

	-----------------
	---- Title
	-----------------
	Else If @Action = 14	Begin
		if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
			 Select  Title from 
				(Select case when @PatTitleOnCtryApp=1 then ca.AppTitle else inv.InvTitle end as Title from tblPatCountryApplication ca 
				   Inner Join tblPatInvention inv on inv.InvId=ca.InvID Where  (@IsPatent_On=1 or @IsRTS_On=1) 
			 Union
				Select tmk.TrademarkName as Title from tblTmkTrademark tmk Where (@IsTrademark_On=1 or @IsTL_On=1)
			 Union
				Select gm.MatterTitle as Title from fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm 
					  Where  @IsGenMatter_On=1 
				) t Order By Title
		 Else
		 Select  Title from 
				(Select case when @PatTitleOnCtryApp=1 then ca.AppTitle else ca.InvTitle end as Title from fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca 
					  Where  (@IsPatent_On=1 or @IsRTS_On=1) 
				Union
				Select tmk.TrademarkName as Title from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk Where (@IsTrademark_On=1 or @IsTL_On=1)
				Union
				Select gm.MatterTitle as Title from fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm 
					  Where  @IsGenMatter_On=1 
				) t Order By Title
	End

	-------------------------------------------------------
	---- ApplicationStatus, TrademarkStatus, MatterStatus
	-------------------------------------------------------
	Else If @Action = 15	Begin
		if (@RespOfficePatFilter is null and @RespOfficeTmkFilter is null and @RespOfficeGmFilter is null and @EntityFilterType='') 
		   Select s.ApplicationStatus as [Status] From tblPatApplicationStatus s  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From tblPatCountryApplication ca  Where (ca.ApplicationStatus=s.ApplicationStatus)) 
		   Union
	   		   Select s.TrademarkStatus as [Status] From tblTmkTrademarkStatus s 
			   Where (@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From tblTmkTrademark tmk  Where tmk.TrademarkStatus=s.TrademarkStatus)
		   Union
		   Select s.MatterStatus as [Status] From tblGMMatterStatus s  
			   Where @IsGenMatter_On=1 and  Exists(Select 1 From tblGMMatter gm  Where s.MatterStatus=gm.MatterStatus) 
		 Else
		   Select s.ApplicationStatus as [Status] From tblPatApplicationStatus s  
			   Where (@IsPatent_On=1 or @IsRTS_On=1) and  Exists(Select 1 From fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) ca  Where (ca.ApplicationStatus=s.ApplicationStatus)) 
		   Union
	   		   Select s.TrademarkStatus as [Status] From tblTmkTrademarkStatus s 
			   Where ((@IsTrademark_On=1 or @IsTL_On=1) and  Exists(Select 1 From fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk  Where tmk.TrademarkStatus=s.TrademarkStatus))
		   
		  Union
		  Select s.MatterStatus as [Status] From tblGMMatterStatus s  
			   Where (@IsGenMatter_On=1 and  Exists(Select 1 From fnGMMatter_Filter_RespOffice_Entity(@EntityFilterType) gm  Where s.MatterStatus=gm.MatterStatus)) 
		   
	End

    ----------------------------
	---- DeDocket Instruction
	----------------------------
	Else If @Action = 16 Begin
	   Select Instruction From tblPatDueDateDeDocket Where Instruction is not null and (@IsPatent_On=1)
	   Union
	   Select Instruction From tblTmkDueDateDeDocket Where Instruction is not null and (@IsTrademark_On=1)
	   Union
	   Select Instruction From tblGMDueDateDeDocket Where Instruction is not null and @IsGenMatter_On=1
	End	

	    ----------------------------
	---- DeDocket Instruction
	----------------------------
	Else If @Action = 17 Begin
	   Select InstructedBy From tblPatDueDateDeDocket Where InstructedBy is not null and (@IsPatent_On=1)
	   Union
	   Select InstructedBy From tblTmkDueDateDeDocket Where InstructedBy is not null and (@IsTrademark_On=1)
	   Union
	   Select InstructedBy From tblGMDueDateDeDocket Where InstructedBy is not null and @IsGenMatter_On=1
	End	
END
go
ALTER           PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordKey,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id and lg.DocLibrary=@DocLibrary)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.RecordId=inv.InvId,lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPatInvention inv on inv.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'

		Update lg Set lg.RecordId=ca.AppId,lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=t4.CaseNumber and ca.Country=t4.Country and ca.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate

		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as ActionType, [3] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Invention Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatActionDueInv act on act.CaseNumber=t4.CaseNumber and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackInvId,lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as CostType, [3] as InvoiceNumber, [4] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Invention Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCostTrackingInv cost on cost.CaseNumber=t4.CaseNumber 	and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate


	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.RecordId=tmk.TmkId,lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Trademark') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=t4.CaseNumber and tmk.Country=t4.Country and tmk.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.RecordId=gm.MatId,lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='General Matter') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMMatter gm on gm.CaseNumber=t4.CaseNumber and gm.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase,[3] as ActionType, [4] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMActionDue act on act.CaseNumber=t4.CaseNumber and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase,[3] as CostType, [4] as InvoiceNumber, [5] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.RecordId=dms.DMSId,lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblDMSDisclosure dms on dms.DisclosureNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.RecordId=pac.PacId,lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPacClearance pac on pac.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Patent Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.RecordId=tc.TmcId,lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblTmcClearance tc on tc.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Trademark Request'
	End

	
    --Declare @DriveItemIds as TVP_RecIdString
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) --Output inserted.DriveItemId Into @DriveItemIds          
	Select lg.DriveItemId,substring(lg.[FileName],charindex('.',lg.[FileName])+1,5),
	lg.[FileName],lg.IsImage,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where lg.RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

	Begin Tran
    Declare @DocIds as TVP_RecId

    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId) Output inserted.DocId Into @DocIds                    
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1  and lg.DocLibrary=@DocLibrary         
	and not exists(Select 1 From tblDocDocument doc Where doc.FolderId=fd.FolderId and doc.FileId=f.FileId)
	
	Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
    Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
	From tblDocDocument doc 
    Cross apply (Select Value From string_split(Tags,';')) tags
    Where doc.Tags > '' and Exists(Select 1 From @DocIds ids Where ids.Id=doc.DocId )

	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go


create or ALTER PROCEDURE [dbo].[procSharePointToDocCopySource] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordId,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
	  Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id and lg.DocLibrary=@DocLibrary)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'
		Update lg Set lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg	 Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'
		Update lg Set lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Invention Action'
		Update lg Set lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Invention Cost'
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Trademark'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='General Matter'
        Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'		
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Patent Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Trademark Request'
	End
    
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
	Select lg.DriveItemId,substring(lg.[FileName],charindex('.',lg.[FileName])+1,5),
	lg.[FileName],lg.IsImage,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where lg.RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

	Begin Tran
    Declare @DocIds as TVP_RecId

    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId) Output inserted.DocId Into @DocIds                    
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1  and lg.DocLibrary=@DocLibrary         
	and not exists(Select 1 From tblDocDocument doc Where doc.FolderId=fd.FolderId and doc.FileId=f.FileId)
	
	Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
    Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
	From tblDocDocument doc 
    Cross apply (Select Value From string_split(Tags,';')) tags
    Where doc.Tags > '' and Exists(Select 1 From @DocIds ids Where ids.Id=doc.DocId )

	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go

/* ronald 20240213 end*/

/* ronald 202240214*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

------------------------------------
-- R9 Patent Global Update
--   adapted from R8 with changes
-------------------------------------
ALTER PROCEDURE [dbo].[procTmkGlobalUpdate_DataFrom]
	( 
		@UpdateField varchar(20) = '' 
	)
As Begin
	Set NoCount On

	Declare @EntityFilterType int, @EntityFilter varchar(max), @RespOfficeFilter varchar(max)
	Declare @sql nvarchar(max) = '', @vwFilter nvarchar(100) = '', @roSelectFields nvarchar(100) = '', @trademarkUpdate bit = 0
	Declare @emptyData varchar(1000) = ''
	
	Set @RespOfficeFilter = IsNull(cast(SESSION_CONTEXT(N'RespOfficeTmkModify') as varchar),'')
	Set @EntityFilterType = IsNull(cast(SESSION_CONTEXT(N'EntityFilterType') as int),0)
	Set @EntityFilter = IsNull(cast(SESSION_CONTEXT(N'EntityFilter') as varchar),'')


	Set @emptyData = 'Select 0 As EntityID, ''[ _ ]'' As EntityCode, ''[Empty]'' As EntityName, 0 as [FirstOrder] '
	
	If  @UpdateField In ('TrademarkStatus', 'Owner')
		Set @emptyData += ' Where 1 = 0 ' 
	
	Set @emptyData += ' Union ' 	

	-- filter types: 1=client, 2=agent, 3=owner, 4=atty, 5=inventor
	If @UpdateField = 'Agent' Begin
		Set @sql =	'Select agt.AgentID, agt.Agent, agt.AgentName, 1 as [FirstOrder] ' + 
						'From tblAgent agt With (NoLock) ' + 
							'Inner Join tblTmkTrademark tmk on agt.AgentID = tmk.AgentID '
		If @RespOfficeFilter > '' Set @roSelectFields = 'TmkId, AgentId'
	End

	Else If Left(@UpdateField,3) = 'Att' and @UpdateField <> 'Attorney' Begin
		Declare @attorneyNo varchar(1) = Right(@UpdateField,1)
		Set @sql = 'Select atty.AttorneyId, atty.Attorney, atty.AttorneyName, 1 as [FirstOrder] ' + 
						'From tblAttorney atty With (NoLock) ' + 
							'Inner Join tblTmkTrademark tmk On atty.AttorneyId = tmk.Attorney' + @attorneyNo + 'ID ' 
		If @RespOfficeFilter > ''  Set @roSelectFields = 'TmkId, Attorney' + @attorneyNo + 'Id'
	End

	Else If @UpdateField = 'Attorney' Begin
		Set @sql = 'Select atty.AttorneyId, atty.Attorney, atty.AttorneyName, 1 as [FirstOrder] ' + 
						'From tblAttorney atty With (NoLock) Where Exists(Select 1 from tblTmkTrademark tmk Where (tmk.Attorney1Id=atty.AttorneyId or tmk.Attorney2Id=atty.AttorneyId '+
						'or tmk.Attorney3Id=atty.AttorneyId or tmk.Attorney4Id=atty.AttorneyId or tmk.Attorney5Id=atty.AttorneyId) ' + 
		                 case when @RespOfficeFilter > '' then ' and ''' + @RespOfficeFilter + ''' Like ''%|'' + tmk.RespOffice + ''|%'''  else '' end + 
						 case when @EntityFilterType > 0 then ' And Exists(Select 1 from  {FilterView}Tmk filtr Where tmk.TmkId = filtr.TmkId) '   else '' end + 
						 ')'
	End
	
	Else If @UpdateField = 'Client' Begin
		Set @sql += 'Select clt.ClientId, clt.Client, clt.ClientName, 1 as [FirstOrder] ' + 
						'From tblClient clt With (NoLock) ' + 
							'Inner Join tblTmkTrademark tmk On clt.ClientId = tmk.ClientId ' 
		If @RespOfficeFilter > '' Set @roSelectFields = 'TmkId, ClientId'
	End

	Else If @UpdateField = 'Owner' Begin
	    Set @sql += 'Select ow.OwnerId, ow.Owner, ow.OwnerName, 1 as [FirstOrder] ' + 
						'From tblOwner ow With (NoLock) ' + 							
							'Inner Join tblTmkOwner tmk On ow.OwnerId = tmk.OwnerId ' 
		If @RespOfficeFilter > '' Set @roSelectFields = 'TmkId'
	End	

	Else If @UpdateField = 'TrademarkStatus' Begin
		Set @sql +=	'Select -1 as TrademarkStatusId,''[Active Status]'' as TrademarkStatus,''[Active Status]'' as TrademarkStatus, 1 as [FirstOrder] Union Select stat.TrademarkStatusId, stat.TrademarkStatus, stat.TrademarkStatus, 1 as [FirstOrder] ' + 
						'From  tblTmkTrademarkStatus stat With (NoLock) ' +  
							'Inner Join [tblTmkTrademark] tmk on stat.TrademarkStatus = tmk.TrademarkStatus '
		If @RespOfficeFilter > '' Set @roSelectFields = 'TmkId, TrademarkStatus'
	End

	Else If @UpdateField = 'RespAtty' Begin
		Set @sql +=	'Select atty.AttorneyId, atty.Attorney, atty.AttorneyName, 1 as [FirstOrder] ' + 
						'From  tblAttorney atty With (NoLock) ' +  
							'Inner Join tblTmkActionDue ad on atty.AttorneyId = ad.ResponsibleId ' +
							'Inner Join tblTmkTrademark tmk on ad.TmkId = tmk.TmkId '
		If @RespOfficeFilter > '' Set @roSelectFields = 'TmkId'
	End

	Else If @UpdateField = 'MarkType' Begin
		Set @sql +=	'Select mt.MarkTypeId, mt.MarkType, mt.Description, 1 as [FirstOrder] ' + 
						'From  tblTmkMarkType mt With (NoLock) ' +  
							'Inner Join tblTmkTrademark tmk on mt.MarkType = tmk.MarkType '
		If @RespOfficeFilter > '' Set @roSelectFields = 'TmkId, MarkType'
	End

	-- responsible office filter
    If @RespOfficeFilter > '' 
	Begin
	   If @UpdateField = 'TrademarkStatus'
			Set @sql = Replace(@sql, '[tblTmkTrademark]', 
							'(Select ' + @roSelectFields + ' From tblTmkTrademark xx With (NoLock) Where (''' + @RespOfficeFilter + ''' Like ''%|'' + xx.RespOffice + ''|%'')) ' )
       Else
	   	    Set @sql = Replace(@sql, 'tblTmkTrademark', 
							'(Select ' + @roSelectFields + ' From tblTmkTrademark xx With (NoLock) Where (''' + @RespOfficeFilter + ''' Like ''%|'' + xx.RespOffice + ''|%'')) ' )
    End
	Else
			Set @sql = Replace(@sql, ' tmk ', ' tmk With (NoLock) ')

	-- add entity filter 
	If @EntityFilterType > 0 Begin
		Set @vwFilter = 'vwSysGlobalUpdate_Filter' +
						Case @EntityFilterType When 1 Then 'Client' When 2 Then 'Agent' When 3 Then 'Owner' When 4 Then 'Attorney' Else '' End

			If @UpdateField <> 'Attorney'
			Begin					
				Set @sql += 'Inner Join ' + @vwFilter +'Tmk filtr On tmk.TmkId = filtr.TmkId '
			End
			Else
				Set @sql = Replace(@sql, '{FilterView}', @vwFilter)
	End
	
	Set @sql = @emptyData + @sql + ' Order By [FirstOrder], EntityCode'

	--Print @sql
	EXECUTE sp_executesql  @sql

	Set NoCount Off
End
go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procSharePointToDocCopySource] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordId,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
	  Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id and lg.DocLibrary=@DocLibrary)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'
		Update lg Set lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg	 Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'
		Update lg Set lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Invention Action'
		Update lg Set lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Invention Cost'
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Trademark'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='General Matter'
        Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'		
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Trademark Request'
	End
    
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
	Select lg.DriveItemId,substring(lg.[FileName],charindex('.',lg.[FileName])+1,5),
	lg.[FileName],lg.IsImage,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where lg.RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

	Begin Tran
    Declare @DocIds as TVP_RecId

    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId) Output inserted.DocId Into @DocIds                    
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1  and lg.DocLibrary=@DocLibrary         
	and not exists(Select 1 From tblDocDocument doc Where doc.FolderId=fd.FolderId and doc.FileId=f.FileId)
	
	Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
    Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
	From tblDocDocument doc 
    Cross apply (Select Value From string_split(Tags,';')) tags
    Where doc.Tags > '' and Exists(Select 1 From @DocIds ids Where ids.Id=doc.DocId )

	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go
/* ronald 202240214 end*/
/* ty 20240214 */

IF (OBJECT_ID('dbo.FK_tblClient_tblTmkCEFee', 'F') IS NOT NULL)
BEGIN
    ALTER TABLE [dbo].[tblClient] DROP CONSTRAINT [FK_tblClient_tblTmkCEFee]
END

ALTER TABLE [dbo].[tblClient]  WITH CHECK ADD  CONSTRAINT [FK_tblClient_tblTmkCEFee] FOREIGN KEY([TmkCEFeeSetupName])
REFERENCES [dbo].[tblTmkCEFee] ([CEFeeSetupName])
ON UPDATE CASCADE
GO

ALTER TABLE [dbo].[tblClient] CHECK CONSTRAINT [FK_tblClient_tblTmkCEFee]
GO

IF (OBJECT_ID('dbo.FK_tblClient_tblTmkCEGeneralSetup', 'F') IS NOT NULL)
BEGIN
    ALTER TABLE [dbo].[tblClient] DROP CONSTRAINT [FK_tblClient_tblTmkCEGeneralSetup]
END

ALTER TABLE [dbo].[tblClient]  WITH CHECK ADD  CONSTRAINT [FK_tblClient_tblTmkCEGeneralSetup] FOREIGN KEY([TmkCEGeneralId])
REFERENCES [dbo].[tblTmkCEGeneralSetup] ([CEGeneralId])
GO

ALTER TABLE [dbo].[tblClient] CHECK CONSTRAINT [FK_tblClient_tblTmkCEGeneralSetup]
GO


/****** Object:  View [dbo].[vwDataImportTypeColumns]    Script Date: 2/14/2024 2:25:12 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER VIEW [dbo].[vwDataImportTypeColumns]
AS
Select
    tt.name As TableType, 
    c.name As ColumnName,
	c.is_nullable as IsNullable,
    t.name AS DataType,
    c.max_length As CharMaxLength,
	isnull(tdesc.Description,'') as Description
From 
    sys.columns As c
    Inner Join sys.table_types AS tt
        ON c.object_id = tt.type_table_object_id
    Inner Join sys.types AS t
        ON t.user_type_id = c.user_type_id
    Left Join tblDataImportTypeDesc tdesc
	 On tdesc.TableType=tt.Name and tdesc.ColumnName=c.name
	 Where c.[name] <> 'cpi_rowno'
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Agent]    Script Date: 2/14/2024 2:34:55 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Agent]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Agent]    Script Date: 2/14/2024 2:35:20 PM ******/
DROP TYPE [dbo].[TVP_DataImport_Agent]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Agent]    Script Date: 2/14/2024 2:35:20 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_Agent] AS TABLE(
	[AgentCode] [nvarchar](10) NOT NULL,
	[AgentName] [nvarchar](60) NOT NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[GenAllLetters] [int] NULL,
	[Language] [nvarchar](10) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Agent]    Script Date: 2/14/2024 2:34:55 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataImport_Agent] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_Agent readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_Agent 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   
   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try
	   -- Entity filter
	   If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=2)
	   Begin
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   Select @ImportId,2, 'You are not allowed to import agent records',0 
		   RaisError('Permission issue',12,1)
		   return
	   End

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select AgentCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By AgentCode Having Count(*) > 1
	   Select tmp.AgentCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.AgentCode=list.AgentCode

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
		  Declare @AgentLabel varchar(100) = 'Agent'
		  Select @AgentLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelAgent'
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate %s Code: %s',@AgentLabel,dupes.AgentCode),dupes.MaxRowNo+1 From  
				   (Select AgentCode,Max(RowNo) as MaxRowNo From #dupes group by AgentCode) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From @List list Where Exists(Select 1 From tblAgent cl Where cl.Agent=list.AgentCode))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('%s Code already exists in the database: %s',@AgentLabel,dupes.AgentCode),dupes.RowNo+1 From 
			  (Select AgentCode, RowNo From #tmpDataImportList  list   Where Exists(Select 1 From tblAgent cl Where cl.Agent=list.AgentCode)) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran

		Insert Into tblAgent(Agent, AgentName,	Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, EMail, FaxNumber, 
						 GenAllLetters, [Language], MobileNumber, POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, 
						 POState, POZipCode, PhoneNumber, Remarks, WebSite,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
                 Select AgentCode, AgentName,	Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, EMail, FaxNumber, 
						 GenAllLetters, [Language], MobileNumber, POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, 
						 POState, POZipCode, PhoneNumber, Remarks, WebSite,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate
          From #tmpDataImportList src 
		     Where Not Exists(Select 1 From tblAgent dtn Where dtn.Agent=src.AgentCode) And 
				   Not Exists(Select * From (Select AgentCode,Max(RowNo) as MaxRowNo From #dupes group by AgentCode) dupes Where dupes.AgentCode=src.AgentCode and dupes.MaxRowNo=src.RowNo) 

        --Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', JsonData = (Select * From #tmpDataImportList For Json Auto) Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId

	    Commit tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   
   
End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Client]    Script Date: 2/14/2024 2:41:58 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Client]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Client]    Script Date: 2/14/2024 2:42:09 PM ******/
DROP TYPE [dbo].[TVP_DataImport_Client]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Client]    Script Date: 2/14/2024 2:42:09 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_Client] AS TABLE(
	[ClientCode] [nvarchar](10) NOT NULL,
	[ClientName] [nvarchar](60) NOT NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[GenAllLetters] [int] NULL,
	[Language] [nvarchar](10) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[TaxSchedule] [nvarchar](3) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Client]    Script Date: 2/14/2024 2:41:58 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataImport_Client] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_Client readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_Client 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   
   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try
	   -- Entity filter
	   If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=1)
	   Begin
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   Select @ImportId,2, 'You are not allowed to import client records',0 
		   RaisError('Permission issue',12,1)
		   return
	   End

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select ClientCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By ClientCode Having Count(*) > 1
	   Select tmp.ClientCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.ClientCode=list.ClientCode

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
		  Declare @ClientLabel varchar(100) = 'Client'
		  Select @ClientLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelClient'
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate %s Code: %s',@ClientLabel,dupes.ClientCode),dupes.MaxRowNo+1 From  
				   (Select ClientCode,Max(RowNo) as MaxRowNo From #dupes group by ClientCode) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From @List list Where Exists(Select 1 From tblClient cl Where cl.Client=list.ClientCode))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('%s Code already exists in the database: %s',@ClientLabel,dupes.ClientCode),dupes.RowNo+1 From 
			  (Select ClientCode, RowNo From #tmpDataImportList  list   Where Exists(Select 1 From tblClient cl Where cl.Client=list.ClientCode)) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran
		 Insert Into tblClient(Client, ClientName,	Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, EMail, FaxNumber, 
						 GenAllLetters, [Language], MobileNumber, POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, 
						 POState, POZipCode, PhoneNumber, Remarks, TaxSchedule, WebSite,ClientPaidThruCPi,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
              Select ClientCode, ClientName,	Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, EMail, FaxNumber, 
						 GenAllLetters, [Language], MobileNumber, POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, 
						 POState, POZipCode, PhoneNumber, Remarks, TaxSchedule, WebSite,0,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate
              From #tmpDataImportList src 
		         Where Not Exists(Select 1 From tblClient dtn Where dtn.Client=src.ClientCode) And 
				       Not Exists(Select * From (Select ClientCode,Max(RowNo) as MaxRowNo From #dupes group by ClientCode) dupes Where dupes.ClientCode=src.ClientCode and dupes.MaxRowNo=src.RowNo) 

        --Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', JsonData = (Select * From #tmpDataImportList For Json Auto) Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   

End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp]    Script Date: 2/14/2024 2:43:03 PM ******/
DROP PROCEDURE [dbo].[procDataImport_CountryApp]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_CountryApp]    Script Date: 2/14/2024 2:43:10 PM ******/
DROP TYPE [dbo].[TVP_DataImport_CountryApp]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_CountryApp]    Script Date: 2/14/2024 2:43:10 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_CountryApp] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NOT NULL,
	[ApplicationStatus] [nvarchar](15) NOT NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[PatentNumber] [nvarchar](20) NULL,
	[IssueDate] [datetime2](7) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[ParentPatentNumber] [nvarchar](20) NULL,
	[ParentIssueDate] [datetime2](7) NULL,
	[ExpirationDate] [datetime2](7) NULL,
	[PatentTermAdjustment] [smallint] NULL,
	[ApplicationRemarks] [nvarchar](max) NULL,
	[PriorityCountry] [varchar](5) NULL,
	[PriorityCountryName] [varchar](50) NULL,
	[PriorityDate] [datetime2](7) NULL,
	[PriorityNumber] [varchar](20) NULL,
	[PriorityCaseType] [varchar](3) NULL,
	[PCTNumber] [nvarchar](20) NULL,
	[PCTDate] [datetime2](7) NULL,
	[DisclosureStatus] [nvarchar](20) NULL,
	[DisclosureDate] [datetime2](7) NULL,
	[ClientReferenceNo] [nvarchar](20) NULL,
	[OwnerCode] [varchar](10) NULL,
	[OwnerName] [nvarchar](60) NULL,
	[ApplicationTitle] [nvarchar](255) NULL,
	[TaxSchedule] [nvarchar](3) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[Inventors] [nvarchar](max) NULL,
	[Abstract] [nvarchar](max) NULL,
	[Keywords] [nvarchar](max) NULL,
	[AssignmentHistory] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[MatterNumber] [nvarchar](14) NULL,
	[FamilyNumber] [nvarchar](25) NULL,
	[ConfirmationNumber] [nvarchar](6) NULL,
	[ActionType] [nvarchar](60) NULL,
	[ActionDue] [nvarchar](60) NULL,
	[ActionBaseDate] [datetime2](7) NULL,
	[ActionDueDate] [datetime2](7) NULL,
	[ActionIndicator] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp]    Script Date: 2/14/2024 2:43:03 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataImport_CountryApp] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_CountryApp readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_CountryApp 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @GenCountryLaw bit
   Declare @DueDateCutOff datetime
   Declare @ActiveOnly bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int
   Declare @CtryAppRowCount int

   Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end
	   Set @GenCountryLaw=case when JSON_VALUE(@Options,'$.GenCountryLaw')= 'true' then 1 else 0 end
	   Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
	   Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	    --update entity codes if only name is specified
       Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''
	   Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''
   	   Update tmp  Set tmp.OwnerCode=ow.Owner From #tmpDataImportList tmp Inner Join tblOwner ow on tmp.OwnerName=ow.OwnerName Where tmp.OwnerCode is null or tmp.OwnerCode=''
	   Update tmp  Set tmp.Attorney1Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney1Name=atty.AttorneyName Where tmp.Attorney1Code is null or tmp.Attorney1Code=''
   	   Update tmp  Set tmp.Attorney2Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney2Name=atty.AttorneyName Where tmp.Attorney2Code is null or tmp.Attorney2Code=''
	   Update tmp  Set tmp.Attorney3Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney3Name=atty.AttorneyName Where tmp.Attorney3Code is null or tmp.Attorney3Code=''
	   Update tmp  Set tmp.Attorney4Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney4Name=atty.AttorneyName Where tmp.Attorney4Code is null or tmp.Attorney4Code=''
	   Update tmp  Set tmp.Attorney5Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney5Name=atty.AttorneyName Where tmp.Attorney5Code is null or tmp.Attorney5Code=''

   
	   /* Validations  */
	   If Exists(Select 1 From tblCPiSystems Where SystemType='P' and IsRespOfficeOn=1) 
	   Begin
	       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
           Select @ImportId,2, 'Resp. Office is not on file',RowNo+1 From #tmpDataImportList
		   Where RespOffice is null or  RespOffice 
		   Not In(
		   Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Patent' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99) and username like @CreatedBy + '%')
		   Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username  like @CreatedBy + '%')
		   )
	   End

	   --A. Data imported is up to action level (can be mixed with ctry app level only)
	   --1. If actiontype has value, basedate and indicator are required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action BaseDate or Indicator is empty',RowNo+1 From #tmpDataImportList
			Where ActionType is not null and ActionType <> '' And (ActionBaseDate is null or ActionIndicator is null)

		--2. If basedate, duedate, or  indicator is not empty, action type is required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Type is empty',RowNo+1 From #tmpDataImportList
			Where (ActionType is null or ActionType = '') And (ActionBaseDate is not null or ActionDueDate is not null or ActionIndicator is not null)

		--3. If indicator is not empty, make sure that it's on file
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList
			Where ActionIndicator is not null and ActionIndicator <> '' and not Exists(Select 1 From tblPatIndicator where Indicator=ActionIndicator)

	   --B. Country App Level
	   --1. validate country, casetype, and applicationstatus
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Country is not on file: %s',list.Country),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountry ctry Where ctry.Country=list.Country)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.CaseType)

	    Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Country and Case Type is not valid: %s, %s',list.Country, list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountryLaw cLaw Where cLaw.Country=list.Country and cLaw.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Application Status is not on file: %s',list.ApplicationStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatApplicationStatus st Where st.ApplicationStatus=list.ApplicationStatus)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (ClientCode is null or ClientCode='') and ClientName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (AgentCode is null or AgentCode='') and AgentName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'OwnerCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (OwnerCode is null or OwnerCode='') and OwnerName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney1Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney1Code is null or Attorney1Code='') and Attorney1Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney2Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney2Code is null or Attorney2Code='') and Attorney2Name > ''

   	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney3Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney3Code is null or Attorney3Code='') and Attorney3Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney4Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney4Code is null or Attorney4Code='') and Attorney4Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney5Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney5Code is null or Attorney5Code='') and Attorney5Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'UP country application record is required.',list.RowNo+1 From #tmpDataImportList list 
	   Where list.CaseType='UEP' and Not Exists(Select 1 From #tmpDataImportList src Where src.Country='UP' and (src.CaseNumber=list.CaseNumber or (src.FamilyNumber=list.FamilyNumber and list.FamilyNumber > '')))
	   And Not Exists(Select 1 From tblPatCountryApplication ca Inner Join tblPatInvention inv on inv.InvId=ca.InvId 
	   Where ca.Country='UP' and (inv.CaseNumber=list.CaseNumber or (inv.FamilyNumber=list.FamilyNumber and list.FamilyNumber > '')))

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

       -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblClient cl on cl.Client=list.ClientCode
			   Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblAgent ag on ag.Agent=list.AgentCode
			   Where list.AgentCode is null or ag.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblOwner ow on ow.[Owner]=list.OwnerCode
			   Where list.OwnerCode is null or ow.OwnerID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Attorney 1, 2 , 3, 4, or 5 must be specified',list.RowNo+1 From #tmpDataImportList list
			   Where Attorney1Code is null and Attorney2Code is null and Attorney3Code is null and Attorney4Code is null and Attorney5Code is null

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney1Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney2Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney3Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney4Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney5Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You are not allowed to import portfolio records',0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End


		--C. Validate assignment history length and data type
		Declare  @AssignmentHistory Table(
			CaseNumber nvarchar(25) Not Null,
			Country varchar(5) Not Null,
			SubCase nvarchar(8) Not Null,
			AssignmentFrom nvarchar(50) Null,
			AssignmentTo nvarchar(50)  Null,
			AssignmentDate datetime2(7)  Null,
			Reel varchar(8) NULL,
			Frame varchar(8) NULL,
			AssignmentStatus nvarchar(20) NULL,
			RowNo int
		)

        Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment From, To, Reel, and Frame have a max length limit of 50, 50, 8, and 8 respectively: %s~%s~%s~%s',AsgmtFrom,AsgmtTo,Reel,Frame), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src) as list 
		Where len(trim(AsgmtFrom)) > 50 or len(trim(AsgmtTo)) > 50 or len(trim(Reel)) > 8 or len(trim(Frame)) > 8
	   
	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 2',12,1)
			 Return
	    End		      
			  
		Insert Into @AssignmentHistory(CaseNumber,Country,SubCase,RowNo, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame)		   
		Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase,listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo,  Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src 

		Update @AssignmentHistory Set AssignmentFrom = LTrim(AssignmentFrom), AssignmentTo=LTrim(AssignmentTo),AssignmentStatus=LTrim(AssignmentStatus),Reel=LTrim(Reel),Frame=LTrim(Frame)
		--clean up blank record
		Delete From @AssignmentHistory Where isnull(AssignmentFrom,'')='' and isnull(AssignmentTo,'')='' and AssignmentDate is null and reel is null and frame is null and assignmentstatus is null

	     Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Status is not on file: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentStatus is not null
        and Not Exists(Select 1 From tblTmkAssignmentStatus st Where st.AssignmentStatus=list.AssignmentStatus)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment From is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentFrom is  null
        
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment To is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentTo is  null

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Date is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentDate is  null

		--D. Validate inventors
		Declare  @Inventor Table(
			CaseNumber nvarchar(25) Not Null,
			LastName nvarchar(25)  Null,
			FirstName nvarchar(25)  Null,
			MiddleInitial nvarchar(25)  Null,
			Inventor  AS (ltrim(((isnull([LastName],'')+case when isnull([LastName],'')='' OR isnull([FirstName],'')='' then '' else ', ' end)+isnull([FirstName],''))+case isnull([MiddleInitial],'') when '' then '' else (' '+[MiddleInitial]) end))
		)

		 Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
         Select Distinct @ImportId,2, FormatMessage('Inventor LastName, FirstName, MiddleInitial have a max length limit of 25, 25, and 25 respectively: %s~%s~%s',LastName,FirstName,MiddleInitial),listRowNo+1 From 
         (Select Distinct CaseNumber, listRowNo, LastName,FirstName,MiddleInitial From 
		(Select CaseNumber,listRowNo, [1] AS LastName,[2] AS FirstName,[3] AS MiddleInitial From 
		(
			Select CaseNumber, listRowNo, list2.Inventor, InvtrFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list2.Inventor Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Inventors, RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Inventors Order By RowNo) as RowNum From  #tmpDataImportList Where Inventors is not null) list
			Cross apply (Select Value as Inventor FROM STRING_SPLIT(list.Inventors, '`')) list2
			Cross apply (Select Value as InvtrFldValue FROM STRING_SPLIT(Inventor, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(InvtrFldValue)
			FOR rn IN([1],[2],[3])  
		) as pvt) src) as list 
		Where len(trim(LastName)) > 25 or len(trim(FirstName)) > 25 or len(trim(MiddleInitial)) > 25
	   
	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 3',12,1)
			 Return
	    End		      

		Insert Into @Inventor(CaseNumber,LastName,FirstName,MiddleInitial)		   
		Select Distinct CaseNumber, LastName,FirstName,MiddleInitial From 
		(Select CaseNumber, [1] AS LastName,[2] AS FirstName,[3] AS MiddleInitial From 
		(
			Select CaseNumber, list2.Inventor,InvtrFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list2.Inventor Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Inventors,Row_Number() Over (Partition By CaseNumber,Inventors Order By RowNo) as RowNum From  #tmpDataImportList Where Inventors is not null) list
			Cross apply (Select Value as Inventor FROM STRING_SPLIT(list.Inventors, '`')) list2
			Cross apply (Select Value as InvtrFldValue FROM STRING_SPLIT(Inventor, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(InvtrFldValue)
			FOR rn IN([1],[2],[3])  
		) as pvt) src 
		Update @Inventor Set LastName = RTrim(LTrim(LastName)), FirstName=RTrim(LTrim(FirstName)),MiddleInitial=RTrim(LTrim(MiddleInitial))
		Delete from @Inventor Where isnull(LastName,'')='' and isnull(FirstName,'')='' and isnull(MiddleInitial,'')=''

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 4',12,1)
			 Return
	   End

	   --keyword length
  	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
       Select Distinct @ImportId,2, FormatMessage('Keyword has a max length limit of 50: %s',Keyword), listRowNo+1 From 
	   (Select listKwds.Keyword,listRowNo From
	       (Select Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and len(keyword) > 50) keywords 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, Count(*) as DupeCount Into #tmpDataImportActionDupes From #tmpDataImportList 
			 Group By CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ActionType, tmp.ActionDue, tmp.ActionBaseDate, tmp.ActionDueDate, list.RowNo Into #dupes From #tmpDataImportActionDupes tmp Inner Join #tmpDataImportList list 
		  On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase_=list.SubCase_ and isnull(tmp.ActionType,'')=isnull(list.ActionType,'') and isnull(tmp.ActionBaseDate,'1/1/1900')=isnull(list.ActionBaseDate,'1/1/1900')
		  and isnull(tmp.ActionDue,'')=isnull(list.ActionDue,'') and isnull(tmp.ActionDueDate,'1/1/1900')=isnull(list.ActionDueDate,'1/1/1900')

	   If (@IgnoreDupes=0) 
	   Begin
	  
		  If Exists(Select 1 From #tmpDataImportActionDupes) 
		  Begin
			  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,ActionType, ActionDue, 
					 Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end), dupes.RowNo+1 
			  From  (Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, RowNo From #dupes dupe Where Not Exists(Select 1 From
					   (Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate) noDupe
					   Where dupe.CaseNumber=noDupe.CaseNumber and dupe.Country=noDupe.Country and dupe.SubCase_=noDupe.SubCase_ and dupe.ActionType=noDupe.ActionType 
					   and dupe.ActionBaseDate=noDupe.ActionBaseDate and dupe.RowNo=noDupe.MinRowNo)) dupes
		  End

		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,ActionType, ActionDue,
                    Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end),RowNo+1 From #tmpDataImportList list
              Where Exists(Select 1 From (Select ca.CaseNumber,ca.Country, ca.SubCase,ad.ActionType, ad.BaseDate, dd.ActionDue, dd.DueDate  From tblPatCountryApplication ca
					 Inner Join tblPatActionDue ad On ca.AppId=ad.AppId Inner Join tblPatDueDate dd on dd.ActId=ad.ActId) existing Where existing.CaseNumber=list.CaseNumber and existing.Country=list.Country
					 And existing.SubCase=list.SubCase_ And existing.ActionType=list.ActionType and existing.BaseDate=list.ActionBaseDate 
					 And existing.ActionDue=list.ActionDue and existing.DueDate=list.ActionDueDate)

		  If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
	     
	   End

	   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   -- auto add aux tables
	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)
	   
	    Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)
	   
	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

       Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

       Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)


       Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)

	   Insert Into tblOwner([Owner],OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select OwnerCode,OwnerName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	      From (Select OwnerCode, Min(OwnerName) as OwnerName From #tmpDataImportList  Group By  OwnerCode) entity            
			  Where isnull(OwnerCode,'') <> '' and isnull(OwnerName,'') <> '' And Not Exists(Select 1 From tblOwner Where [Owner]=OwnerCode)

  	   Insert Into tblOwner([Owner],OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct OwnerCode,OwnerCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(OwnerCode,'') <> '' and isnull(OwnerName,'') = '' And Not Exists(Select 1 From tblOwner Where [Owner]=OwnerCode)

       Insert Into tblPatInventor(LastName,FirstName,MiddleInitial, CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
	   Select Distinct LastName,FirstName,MiddleInitial,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Inventor invtr
			  Where Not Exists(Select 1 From tblPatInventor iv Where iv.Inventor=invtr.Inventor)
			  --((LastName is not null and LastName <> '') or (FirstName is not null and FirstName <> '')) And Not Exists(Select 1 From tblPatInventor iv Where isnull(iv.LastName,'')=isnull(invtr.LastName,'') 
			  --        and isnull(iv.FirstName,'')=isnull(invtr.FirstName,'') and isnull(iv.MiddleInitial,'')=isnull(invtr.MiddleInitial,''))
     
	   Insert Into tblPatDisclosureStatus(DisclosureStatus,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct DisclosureStatus,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList list
			  Where DisclosureStatus is not null and DisclosureStatus <> '' And Not Exists(Select 1 From tblPatDisclosureStatus ds Where ds.DisclosureStatus=list.DisclosureStatus)

	   Insert Into tblPatInvention(CaseNumber,InvTitle,ClientID,Attorney1ID,Attorney2ID,Attorney3ID,Attorney4ID,Attorney5ID,DisclosureStatus,DisclosureDate,InvMatterNumber, FamilyNumber, RespOffice, CreatedBy, UpdatedBy, DateCreated,LastUpdate)
		   Select CaseNumber,ApplicationTitle,cl.ClientId,atty1.AttorneyId,atty2.AttorneyId,atty3.AttorneyId,atty4.AttorneyId,atty5.AttorneyId,IsNull(DisclosureStatus,'Open'),DisclosureDate,MatterNumber, FamilyNumber, RespOffice, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
		   (Select *,Row_Number() Over (Partition By CaseNumber Order By RowNo) as RowNum From #tmpDataImportList) inv 
		   Left Join tblClient cl on cl.Client=inv.ClientCode
		   Left Join tblAttorney atty1 on atty1.Attorney=inv.Attorney1Code
		   Left Join tblAttorney atty2 on atty2.Attorney=inv.Attorney2Code
		   Left Join tblAttorney atty3 on atty3.Attorney=inv.Attorney3Code
  		   Left Join tblAttorney atty4 on atty4.Attorney=inv.Attorney4Code
		   Left Join tblAttorney atty5 on atty5.Attorney=inv.Attorney5Code
		   Where inv.RowNum=1 And Not Exists(Select 1 From tblPatInvention Where CaseNumber=inv.CaseNumber)


       Insert Into tblPatPriority(InvId,AppNumber,CaseType,Country,FilDate, ParentAppId, CreatedBy,UpdatedBy, DateCreated,LastUpdate)
           Select  inv.InvId,prio.PriorityNumber,prio.PriorityCaseType,prio.PriorityCountry,prio.PriorityDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
		   (Select CaseNumber,PriorityCountry,PriorityCaseType,PriorityNumber,PriorityDate,
		           Row_Number() Over (Partition By CaseNumber,PriorityCountry,PriorityCaseType,PriorityNumber,PriorityDate Order By RowNo) as RowNum From #tmpDataImportList
				   Where PriorityNumber is not null or PriorityCountry is not null or PriorityDate is not null) prio 
  			Inner Join tblPatInvention inv on inv.CaseNumber=prio.CaseNumber
		   Where prio.RowNum=1 And Not Exists(Select 1 From tblPatPriority Where InvId=inv.InvId and isnull(Country,'')=isnull(prio.PriorityCountry,'') and isnull(CaseType,'')=isnull(prio.PriorityCaseType,'')
		       and isnull(AppNumber,'')=isnull(prio.PriorityNumber,'') and FilDate=prio.PriorityDate)

	   Insert Into tblPatOwnerInv(InvId,OwnerID,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select inv.InvId,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,OwnerCode,Row_Number() Over (Partition By CaseNumber,OwnerCode Order By RowNo) as RowNum From #tmpDataImportList Where OwnerCode is not null) list
		  	Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatOwnerInv Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatOwnerInv Where InvId=inv.InvId and OwnerId=ow.OwnerId)   

	   Insert Into tblPatInventorInv(InvId,InventorID,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select inv.InvId,invtr.InventorID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Inventor list
	        Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Inner Join tblPatInventor invtr on isnull(list.LastName,'')=isnull(invtr.LastName,'') and isnull(list.FirstName,'')=isnull(invtr.FirstName,'') and isnull(list.MiddleInitial,'')=isnull(invtr.MiddleInitial,'')
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatInventorInv Where invid=inv.invId) currentMax           
		   Where Not Exists(Select 1 From tblPatInventorInv Where InvId=inv.InvId and InventorId=invtr.InventorID)   

       Insert Into tblPatAbstract(InvId,Abstract,[Language], OrderOfEntry,IsDefault, CreatedBy,UpdatedBy, DateCreated,LastUpdate)
           Select inv.InvId,list.Abstract, 'English' as [Language],1, 0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
		   (Select CaseNumber,Abstract,  Row_Number() Over (Partition By CaseNumber Order By RowNo) as RowNum From #tmpDataImportList Where Abstract is not null) list
  			Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatAbstract Where InvId=inv.InvId and [Language]='English')

	   Insert Into tblPatKeyword(InvId,Keyword,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select inv.InvId,left(listKwds.Keyword,50), Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,Keywords,Row_Number() Over (Partition By CaseNumber,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
		  	Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatKeyword Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and Not Exists(Select 1 From tblPatKeyword Where InvId=inv.InvId and Keyword=listKwds.Keyword)   

       Declare @AppIds as TVP_RecId
       Insert Into dbo.tblPatCountryApplication
           (InvId,CaseNumber,Country,SubCase,CaseType,AgentID,AgentRef,ApplicationStatus,ParentAppNumber,ParentFilDate,
            ParentPatNumber,ParentIssDate,PCTNumber,PCTDate,AppNumber,FilDate,PubNumber,PubDate,PatNumber,IssDate,ExpDate,PatentTermAdj,
			AppTitle, AppClientRef,Remarks,Claim,TaxSchedule, RespOffice, OldCaseNumber, ConfirmationNumber, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.AppId Into @AppIds          
           Select inv.InvID, ca.CaseNumber,ca.Country,ca.SubCase_,ca.CaseType,ag.AgentID,ca.AgentReference,ca.ApplicationStatus,ca.ParentApplicationNumber,
		          ca.ParentFilingDate,ca.ParentPatentNumber,ca.ParentIssueDate,ca.PCTNumber,ca.PCTDate,ca.ApplicationNumber,ca.FilingDate,ca.PublicationNumber,ca.PublicationDate,
                  ca.PatentNumber,ca.IssueDate,ca.ExpirationDate,isnull(ca.PatentTermAdjustment,0), ca.ApplicationTitle,ca.ClientReferenceNo,
            ca.ApplicationRemarks,0, ca.TaxSchedule, ca.RespOffice, ca.OldCaseNumber, ca.ConfirmationNumber, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
		    (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) ca
			Inner Join tblPatInvention inv on inv.CaseNumber=ca.CaseNumber
		    Left Join tblAgent ag on ag.Agent=ca.AgentCode
			Where ca.RowNum=1 And Not Exists(Select 1 From tblPatCountryApplication Where CaseNumber=ca.CaseNumber and Country=ca.Country and SubCase=ca.SubCase_)
       
	   Set @CtryAppRowCount=@@RowCount
		
    
	   If @GenCountryLaw=1 
       Begin

	      If @ActiveOnly=1
		     Delete Ids From @AppIds Ids Where Not 
			       Exists(Select 1 From tblPatCountryApplication ca Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus Where ca.AppId=Ids.Id and st.ActiveSwitch=1)

		  If Exists(Select 1 From @AppIds)
		  Begin
		     Declare	@IsChgFilDate as bit=1, 
						@IsChgPubDate as bit=1, 
						@IsChgIssDate as bit=1,
						@IsChgParentFilDate as bit =1, 
						@IsChgParentIssDate as bit =1, 
						@IsChgPCTDate as bit =1, 
						@IsChgPriorityDate as bit=1
		
				exec procPatCL_CalcActions @AppIds=@AppIds,
						@IsChgCaseType=0, @IsChgFilDate=@IsChgFilDate, @IsChgPubDate=@IsChgPubDate, @IsChgIssDate=@IsChgIssDate,
						@IsChgParentFilDate=@IsChgParentFilDate, @IsChgParentIssDate=@IsChgParentIssDate, @IsChgPCTDate=@IsChgPCTDate, @IsChgPriorityDate=@IsChgPriorityDate,
						@DueDateCutOff = @DueDateCutOff,  @UpdatedBy = @CreatedBy
          End
	   End

	   Declare @ActIds as TVP_RecId
	   Insert Into tblPatActionDue
	       (AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.ActId Into @ActIds          
		   Select ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,actDue.ActionType,actDue.ActionBaseDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
			(Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionBaseDate Order By RowNo) as RowNum From #tmpDataImportList) actDue
			Inner Join tblPatCountryApplication ca on ca.CaseNumber=actDue.CaseNumber and ca.Country=actDue.Country and  ca.SubCase=actDue.SubCase_
			Where actDue.ActionType is not null and actDue.ActionBaseDate is not null and 
			actDue.RowNum=1 And Not Exists(Select 1 From tblPatActionDue Where CaseNumber=actDue.CaseNumber and Country=actDue.Country and SubCase=actDue.SubCase_ 
			      And ActionType=actDue.ActionType and BaseDate=actDue.ActionBaseDate)
       Set @RowCount=@@RowCount

       Insert Into tblPatDueDate
	       (ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
		   Select actDues.ActId,case when list.ActionDue > '' then list.ActionDue else actDues.ActionType end,list.ActionDueDate,list.ActionIndicator, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @ActIds ids Inner Join tblPatActionDue actDues On actDues.ActId=ids.Id
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionDue,ActionBaseDate,ActionDueDate Order By RowNo) as RowNum From #tmpDataImportList) list
			On list.CaseNumber=actDues.CaseNumber and list.Country=actDues.Country and list.SubCase_=actDues.SubCase and 
			   list.ActionType=actDues.ActionType and list.ActionBaseDate=actDues.BaseDate
			Where list.RowNum=1 

       Insert Into tblPatAssignmentHistory(AppId,AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, CreatedBy,UpdatedBy,DateCreated,LastUpdate)		   
		Select ca.AppID, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @AssignmentHistory src
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and  ca.SubCase=src.SubCase
		Where Not Exists(Select 1 From tblPatAssignmentHistory Where AppId=ca.AppId and AssignmentFrom=src.AssignmentFrom and AssignmentTo=src.AssignmentTo 
			      And AssignmentDate=src.AssignmentDate and Reel=src.Reel and Frame=src.Frame)
				   
		--Update tblDataImportHistory Set NoOfRecordsImported=case when @RowCount > 0 then @RowCount else @CtryAppRowCount end,Status='Imported',Error='' Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@CtryAppRowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch


End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp_ClientMatter]    Script Date: 2/14/2024 2:44:04 PM ******/
DROP PROCEDURE [dbo].[procDataImport_CountryApp_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_CountryApp_ClientMatter]    Script Date: 2/14/2024 2:44:10 PM ******/
DROP TYPE [dbo].[TVP_DataImport_CountryApp_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_CountryApp_ClientMatter]    Script Date: 2/14/2024 2:44:10 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_CountryApp_ClientMatter] AS TABLE(
	[ClientCode] [varchar](10) NOT NULL,
	[ClientName] [nvarchar](60) NULL,
	[MatterNumber] [varchar](14) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NOT NULL,
	[ApplicationStatus] [nvarchar](15) NOT NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[PatentNumber] [nvarchar](20) NULL,
	[IssueDate] [datetime2](7) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[ParentPatentNumber] [nvarchar](20) NULL,
	[ParentIssueDate] [datetime2](7) NULL,
	[ExpirationDate] [datetime2](7) NULL,
	[PatentTermAdjustment] [smallint] NULL,
	[ApplicationRemarks] [nvarchar](max) NULL,
	[PriorityCountry] [varchar](5) NULL,
	[PriorityCountryName] [varchar](50) NULL,
	[PriorityDate] [datetime2](7) NULL,
	[PriorityNumber] [varchar](20) NULL,
	[PriorityCaseType] [varchar](3) NULL,
	[PCTNumber] [nvarchar](20) NULL,
	[PCTDate] [datetime2](7) NULL,
	[DisclosureStatus] [nvarchar](20) NULL,
	[DisclosureDate] [datetime2](7) NULL,
	[ClientReferenceNo] [nvarchar](20) NULL,
	[OwnerCode] [varchar](10) NULL,
	[OwnerName] [nvarchar](60) NULL,
	[ApplicationTitle] [nvarchar](255) NULL,
	[TaxSchedule] [nvarchar](3) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[Inventors] [nvarchar](max) NULL,
	[Abstract] [nvarchar](max) NULL,
	[Keywords] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[AssignmentHistory] [nvarchar](max) NULL,
	[MatterClientReferenceNo] [nvarchar](20) NULL,
	[FamilyNumber] [nvarchar](25) NULL,
	[ConfirmationNumber] [nvarchar](6) NULL,
	[ActionType] [nvarchar](60) NULL,
	[ActionDue] [nvarchar](60) NULL,
	[ActionBaseDate] [datetime2](7) NULL,
	[ActionDueDate] [datetime2](7) NULL,
	[ActionIndicator] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp_ClientMatter]    Script Date: 2/14/2024 2:44:04 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE PROCEDURE [dbo].[procDataImport_CountryApp_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_CountryApp_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_CountryApp_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='PMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @CtryApp as TVP_DataImport_CountryApp
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataImport_CountryApp') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @CtryApp
   Exec(@Sql)

   exec procDataImport_CountryApp 
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@CtryApp

End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp_Product]    Script Date: 2/14/2024 3:00:38 PM ******/
DROP PROCEDURE [dbo].[procDataImport_CountryApp_Product]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_AppProduct]    Script Date: 2/14/2024 3:00:53 PM ******/
DROP TYPE [dbo].[TVP_DataImport_AppProduct]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_AppProduct]    Script Date: 2/14/2024 3:00:53 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_AppProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp_Product]    Script Date: 2/14/2024 3:00:38 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE        PROCEDURE [dbo].[procDataImport_CountryApp_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_AppProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_AppProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,
	   ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountryApplication ca Where ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase_)
	   	   
	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where ca.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatOwnerApp oa Where oa.AppId=ca.AppId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatInventorApp oa Where oa.AppId=ca.AppId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End


	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

		Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
		Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
		Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 	   

		Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	    Select ca.AppId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	    (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase_
		Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
		Outer Apply (Select max(OrderofEntry) as Maxs from tblPatProduct Where AppId=ca.AppId) currentMax           
		Where list.RowNum=1 And Not Exists(Select 1 From tblPatProduct Where AppId=ca.AppId and ProductId=prd.ProductId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_GeneralMatter]    Script Date: 2/14/2024 3:02:03 PM ******/
DROP PROCEDURE [dbo].[procDataImport_GeneralMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GeneralMatter]    Script Date: 2/14/2024 3:02:12 PM ******/
DROP TYPE [dbo].[TVP_DataImport_GeneralMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GeneralMatter]    Script Date: 2/14/2024 3:02:12 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_GeneralMatter] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Countries] [varchar](max) NULL,
	[SubCase] [nvarchar](8) NULL,
	[Attorneys] [varchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[MatterType] [nvarchar](20) NULL,
	[MatterTitle] [nvarchar](255) NULL,
	[ReferenceNumber] [nvarchar](20) NULL,
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientRef] [nvarchar](20) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[MatterStatus] [nvarchar](20) NOT NULL,
	[MatterStatusDate] [datetime2](7) NULL,
	[EffectiveOpenDate] [datetime2](7) NULL,
	[TerminationEndDate] [datetime2](7) NULL,
	[ResultRoyalty] [nvarchar](max) NULL,
	[AgreementType] [nvarchar](20) NULL,
	[Extent] [nvarchar](20) NULL,
	[Court] [nvarchar](50) NULL,
	[CourtDocketNumber] [nvarchar](50) NULL,
	[CourtJudgeMagistrate] [nvarchar](50) NULL,
	[MatterNumber] [nvarchar](19) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[Keywords] [nvarchar](max) NULL,
	[ActionType] [nvarchar](60) NULL,
	[ActionDue] [nvarchar](60) NULL,
	[ActionBaseDate] [datetime2](7) NULL,
	[ActionDueDate] [datetime2](7) NULL,
	[ActionIndicator] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_GeneralMatter]    Script Date: 2/14/2024 3:02:03 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[procDataImport_GeneralMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_GeneralMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_GeneralMatter
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @DueDateCutOff datetime
   Declare @ActiveOnly bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int
   Declare @GMRowCount int

   Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end
	   Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
	   Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

       --update entity codes if only name is specified
       Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''
	   Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''
   	   

	   /* Validation  */

	   If Exists(Select 1 From tblCPiSystems Where SystemType='G' and IsRespOfficeOn=1) 
	   Begin
	       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
           Select @ImportId,2, 'Resp Office is not on file',RowNo+1 From #tmpDataImportList
          Where RespOffice is null or  RespOffice 
		   Not In(
		   Select RespOffice From tblCPiUserSystemRoles Where  SystemId='GeneralMatter' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType <> 3 and username like @CreatedBy + '%')
		   Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType = 3 and username like @CreatedBy + '%')
		   )
	   End

	   --A. Data imported is up to action level (can be mixed with trademark level only)
	   --1. If actiontype has value, basedate and indicator are required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action BaseDate or Indicator is empty',RowNo+1 From #tmpDataImportList
			Where ActionType is not null and ActionType <> '' And (ActionBaseDate is null or ActionIndicator is null)

		--2. If basedate, duedate, or  indicator is not empty, action type is required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Type is empty',RowNo+1 From #tmpDataImportList
			Where (ActionType is null or ActionType = '') And (ActionBaseDate is not null or ActionDueDate is not null or ActionIndicator is not null)

		--3. If indicator is not empty, make sure that it's on file
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList
			Where ActionIndicator is not null and ActionIndicator <> '' and not Exists(Select 1 From tblGMIndicator where Indicator=ActionIndicator)

	   --B. GM Level
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Matter Type is not on file: %s',list.MatterType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblGMMatterType cType Where cType.MatterType=list.MatterType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Matter Status is not on file: %s',list.MatterStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblGMMatterStatus st Where st.MatterStatus=list.MatterStatus)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Attorney is not on file: %s',listAttorneys.AttorneyCode),list.RowNo+1 From #tmpDataImportList list 
	   Cross Apply(Select Value as AttorneyCode FROM STRING_SPLIT(list.Attorneys, '`')) listAttorneys
	   Where Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=listAttorneys.AttorneyCode)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Country is not on file: %s',listCountries.Country),list.RowNo+1 From #tmpDataImportList list 
	   Cross Apply(Select Value as Country FROM STRING_SPLIT(list.Countries, '`')) listCountries
	   Where Not Exists(Select 1 From tblGMCountry ctry Where ctry.Country=listCountries.Country)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (ClientCode is null or ClientCode='') and ClientName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (AgentCode is null or AgentCode='') and AgentName > ''

	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	   End		  

	     -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblClient cl on cl.Client=list.ClientCode
			   Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblAgent ag on ag.Agent=list.AgentCode
			   Where list.AgentCode is null or ag.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney ',list.RowNo+1 From #tmpDataImportList list
			   Cross Apply(Select Value as AttorneyCode FROM STRING_SPLIT(list.Attorneys, '`')) listAttorneys
			   Inner Join tblAttorney atty on atty.Attorney =listAttorneys.AttorneyCode
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   
		   If Exists(Select 1 From @tmpError)
	       Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End


	   --keyword length
  	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
       Select Distinct @ImportId,2, FormatMessage('Keyword has a max length limit of 50: %s',Keyword), listRowNo+1 From 
	   (Select listKwds.Keyword,listRowNo From
	       (Select Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and len(keyword) > 50) keywords 

       -- log duplicate entries
	   Select CaseNumber,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, Count(*) as DupeCount Into #tmpDataImportActionDupes From #tmpDataImportList 
			 Group By CaseNumber,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate Having Count(*) > 1 
	   
	   Select tmp.CaseNumber,tmp.SubCase_,tmp.ActionType, tmp.ActionDue, tmp.ActionBaseDate, tmp.ActionDueDate, list.RowNo Into #dupes From #tmpDataImportActionDupes tmp Inner Join #tmpDataImportList list 
		  On tmp.CaseNumber=list.CaseNumber and tmp.SubCase_=list.SubCase_ and isnull(tmp.ActionType,'')=isnull(list.ActionType,'') and isnull(tmp.ActionBaseDate,'1/1/1900')=isnull(list.ActionBaseDate,'1/1/1900')
		  and isnull(tmp.ActionDue,'')=isnull(list.ActionDue,'') and isnull(tmp.ActionDueDate,'1/1/1900')=isnull(list.ActionDueDate,'1/1/1900')

	   If (@IgnoreDupes=0) 
	   Begin
	  
		  If Exists(Select 1 From #tmpDataImportActionDupes) 
		  Begin
			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s, %s, %s, %s, %s',CaseNumber,SubCase_,ActionType, ActionDue, 
					 Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end), dupes.RowNo+1 
			  From  (Select CaseNumber,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, RowNo From #dupes dupe Where Not Exists(Select 1 From
					   (Select CaseNumber,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate) noDupe
					   Where dupe.CaseNumber=noDupe.CaseNumber and dupe.SubCase_=noDupe.SubCase_ and dupe.ActionType=noDupe.ActionType 
					   and dupe.ActionBaseDate=noDupe.ActionBaseDate and dupe.RowNo=noDupe.MinRowNo)) dupes
		  End

		   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s, %s, %s, %s, %s',CaseNumber,SubCase_,ActionType, ActionDue,
                    Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end),RowNo+1 From #tmpDataImportList list
              Where Exists(Select 1 From (Select gm.CaseNumber, gm.SubCase,ad.ActionType, ad.BaseDate, dd.ActionDue, dd.DueDate  From tblGMMatter gm
					 Inner Join tblGMActionDue ad On gm.MatId=ad.MatId Inner Join tblGMDueDate dd on dd.ActId=ad.ActId) existing Where existing.CaseNumber=list.CaseNumber 
					 And existing.SubCase=list.SubCase_ And existing.ActionType=list.ActionType and existing.BaseDate=list.ActionBaseDate 
					 And existing.ActionDue=list.ActionDue and existing.DueDate=list.ActionDueDate)

		  If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
	     
	   End

       Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   -- auto add aux tables
       Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
	

        Declare @MatIds as TVP_RecId
       Insert Into dbo.tblGMMatter
           (CaseNumber,SubCase,OldCaseNumber, 
		    MatterType,MatterTitle,ReferenceNumber,ClientID,ClientRef,AgentID,MatterStatus,MatterStatusDate,EffectiveOpenDate,TerminationEndDate,ResultRoyalty,
			AgreementType,Extent,Court,CourtDocketNumber,CourtJudgeMagistrate,MatterNumber,Remarks,RespOffice,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.MatId Into @MatIds(Id)          
		   Select gm.CaseNumber,gm.SubCase_, gm.OldCaseNumber, 
		          gm.MatterType,gm.MatterTitle,gm.ReferenceNumber,cl.ClientID,gm.ClientRef,ag.AgentID,gm.MatterStatus,gm.MatterStatusDate,gm.EffectiveOpenDate,
				  gm.TerminationEndDate,gm.ResultRoyalty,gm.AgreementType,gm.Extent,gm.Court,gm.CourtDocketNumber,
				  gm.CourtJudgeMagistrate,gm.MatterNumber,gm.Remarks,gm.RespOffice, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From		   
		    (Select *,Row_Number() Over (Partition By CaseNumber,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) gm
			Left Join tblClient cl on cl.Client=gm.ClientCode
		    Left Join tblAgent ag on ag.Agent=gm.AgentCode
			Where gm.RowNum=1 And Not Exists(Select 1 From tblGMMatter Where CaseNumber=gm.CaseNumber and SubCase=gm.SubCase_)

	   Set @GMRowCount=@@RowCount
	   
	   Declare @ActIds as TVP_RecId
	   Insert Into tblGMActionDue
	       (MatId,CaseNumber,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.ActId Into @ActIds          
		   Select gm.MatId, gm.CaseNumber,gm.SubCase,actDue.ActionType,actDue.ActionBaseDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
			(Select *,Row_Number() Over (Partition By CaseNumber,SubCase_,ActionType,ActionBaseDate Order By RowNo) as RowNum From #tmpDataImportList) actDue
			Inner Join tblGMMatter gm on gm.CaseNumber=actDue.CaseNumber and  gm.SubCase=actDue.SubCase_
			Where actDue.ActionType is not null and actDue.ActionBaseDate is not null and  
			     actDue.RowNum=1 And Not Exists(Select 1 From tblGMActionDue Where CaseNumber=actDue.CaseNumber and SubCase=actDue.SubCase_ 
			      And ActionType=actDue.ActionType and BaseDate=actDue.ActionBaseDate)
       Set @RowCount=@@RowCount

       Insert Into tblGMDueDate
	       (ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
		   Select actDues.ActId,case when list.ActionDue > '' then list.ActionDue else actDues.ActionType end,list.ActionDueDate,list.ActionIndicator, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @ActIds ids Inner Join tblGMActionDue actDues On actDues.ActId=ids.Id
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,SubCase_,ActionType,ActionDue,ActionBaseDate,ActionDueDate Order By RowNo) as RowNum From #tmpDataImportList) list
			On list.CaseNumber=actDues.CaseNumber and list.SubCase_=actDues.SubCase and 
			   list.ActionType=actDues.ActionType and list.ActionBaseDate=actDues.BaseDate
			Where list.RowNum=1 

	   Insert Into tblGMMatterKeyword(MatId,Keyword,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select gm.MatId,listKwds.Keyword, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,SubCase_,Keywords,Row_Number() Over (Partition By CaseNumber,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
		  	Inner Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and  gm.SubCase=list.SubCase_ 
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
		   Where list.RowNum=1 And Keyword <> '' and Not Exists(Select 1 From tblGMMatterKeyword Where MatId=gm.MatId and Keyword=listKwds.Keyword)   

	   Insert Into tblGMMatterAttorney(MatId,AttorneyId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select gm.MatId,atty.AttorneyID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,SubCase_,Attorneys,Row_Number() Over (Partition By CaseNumber,SubCase_,Attorneys Order By RowNo) as RowNum From #tmpDataImportList Where Attorneys is not null) list
		  	Inner Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and  gm.SubCase=list.SubCase_ 
			Cross Apply(Select Value as Attorney FROM STRING_SPLIT(list.Attorneys, '`')) listAttys
			Inner Join tblAttorney atty on atty.Attorney=listAttys.Attorney
			Outer Apply (Select max(OrderofEntry) as Maxs from tblGMMatterAttorney Where MatId=gm.MatId) currentMax  
		   Where list.RowNum=1 and Attorneys <> '' and Not Exists(Select 1 From tblGMMatterAttorney Where MatId=gm.MatId and AttorneyId=atty.AttorneyID)   

       Insert Into tblGMMatterCountry(MatId,Country,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select gm.MatId,listCtrys.Country, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,SubCase_,Countries,Row_Number() Over (Partition By CaseNumber,SubCase_,Countries Order By RowNo) as RowNum From #tmpDataImportList Where Countries is not null) list
		  	Inner Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and  gm.SubCase=list.SubCase_ 
			Cross Apply(Select Value as Country FROM STRING_SPLIT(list.Countries, '`')) listCtrys
		   Where list.RowNum=1 and Countries <> '' and Not Exists(Select 1 From tblGMMatterCountry Where MatId=gm.MatId and Country=listCtrys.Country)   

		Update tblDataImportHistory Set NoOfRecordsImported=@GMRowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
	If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch


   
End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:02:58 PM ******/
DROP PROCEDURE [dbo].[procDataImport_GeneralMatter_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:03:04 PM ******/
DROP TYPE [dbo].[TVP_DataImport_GeneralMatter_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:03:04 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_GeneralMatter_ClientMatter] AS TABLE(
	[MatterNumber] [nvarchar](19) NULL,
	[Countries] [varchar](max) NULL,
	[SubCase] [nvarchar](8) NULL,
	[Attorneys] [varchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[MatterType] [nvarchar](20) NULL,
	[MatterTitle] [nvarchar](255) NULL,
	[ReferenceNumber] [nvarchar](20) NULL,
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientRef] [nvarchar](20) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[MatterStatus] [nvarchar](20) NOT NULL,
	[MatterStatusDate] [datetime2](7) NULL,
	[EffectiveOpenDate] [datetime2](7) NULL,
	[TerminationEndDate] [datetime2](7) NULL,
	[ResultRoyalty] [nvarchar](max) NULL,
	[AgreementType] [nvarchar](20) NULL,
	[Extent] [nvarchar](20) NULL,
	[Court] [nvarchar](50) NULL,
	[CourtDocketNumber] [nvarchar](50) NULL,
	[CourtJudgeMagistrate] [nvarchar](50) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[Keywords] [nvarchar](max) NULL,
	[ActionType] [nvarchar](60) NULL,
	[ActionDue] [nvarchar](60) NULL,
	[ActionBaseDate] [datetime2](7) NULL,
	[ActionDueDate] [datetime2](7) NULL,
	[ActionIndicator] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:02:58 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[procDataImport_GeneralMatter_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_GeneralMatter_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_GeneralMatter_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='GMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @GM as TVP_DataImport_GeneralMatter
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataImport_GeneralMatter') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @GM
   Exec(@Sql)

   exec procDataImport_GeneralMatter
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@GM

End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_GM_Keyword]    Script Date: 2/14/2024 3:05:03 PM ******/
DROP PROCEDURE [dbo].[procDataImport_GM_Keyword]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMKeyword]    Script Date: 2/14/2024 3:05:08 PM ******/
DROP TYPE [dbo].[TVP_DataImport_GMKeyword]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMKeyword]    Script Date: 2/14/2024 3:05:08 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_GMKeyword] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[Keyword] [nvarchar](50) NOT NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_GM_Keyword]    Script Date: 2/14/2024 3:05:03 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create      PROCEDURE [dbo].[procDataImport_GM_Keyword] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_GMKeyword readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_GMKeyword 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,SubCase_,Keyword, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,SubCase_,Keyword Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.SubCase_,tmp.Keyword,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and  tmp.SubCase_=list.SubCase_ and tmp.Keyword=list.Keyword 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s',dupes.CaseNumber,SubCase_,dupes.Keyword),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,SubCase_,Keyword,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,SubCase_,Keyword) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s',CaseNumber,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblGMMatter GM Where GM.CaseNumber=list.CaseNumber and GM.SubCase=list.SubCase_)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran
	   
	   Insert Into tblGMMatterKeyword(MatId,Keyword,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select gm.MatId,list.Keyword, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,SubCase,Keyword Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblGMMatter gm on GM.CaseNumber=list.CaseNumber and GM.SubCase=list.SubCase_
		   Where list.RowNum=1 And Not Exists(Select 1 From tblGMMAtterKeyword Where MatId=GM.MatId and Keyword=list.Keyword)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_GM_Product]    Script Date: 2/14/2024 3:05:55 PM ******/
DROP PROCEDURE [dbo].[procDataImport_GM_Product]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMProduct]    Script Date: 2/14/2024 3:06:03 PM ******/
DROP TYPE [dbo].[TVP_DataImport_GMProduct]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMProduct]    Script Date: 2/14/2024 3:06:03 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_GMProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_GM_Product]    Script Date: 2/14/2024 3:05:55 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE        PROCEDURE [dbo].[procDataImport_GM_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_GMProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_GMProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,SubCase_,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,SubCase_,ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.SubCase_,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and  tmp.SubCase_=list.SubCase_ and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s',dupes.CaseNumber,SubCase_,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,SubCase_,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,SubCase_,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s',CaseNumber,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblGMMatter GM Where GM.CaseNumber=list.CaseNumber and GM.SubCase=list.SubCase_)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		  
		
	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter mat on list.CaseNumber=mat.CaseNumber and list.SubCase_=mat.SubCase
			   Where mat.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter mat on list.CaseNumber=mat.CaseNumber and list.SubCase_=mat.SubCase
			   Where mat.AgentID  Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney ',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter mat on list.CaseNumber=mat.CaseNumber and list.SubCase_=mat.SubCase
			   Inner Join tblGMMatterAttorney atty on mat.MatId = atty.MatId
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   
		   If Exists(Select 1 From @tmpError)
	       Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran	   
	   
		   Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
			Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 	   

			Insert Into tblGMProduct(MatId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Select gm.MatId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  			(Select *,Row_Number() Over (Partition By CaseNumber,SubCase,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
			Inner Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and gm.SubCase=list.SubCase_
			Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblGMProduct Where MatId=gm.MatId) currentMax           
			Where list.RowNum=1 And Not Exists(Select 1 From tblGMProduct Where MatId=gm.MatId and ProductId=prd.ProductId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_GMAction]    Script Date: 2/14/2024 3:06:52 PM ******/
DROP PROCEDURE [dbo].[procDataImport_GMAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMAction]    Script Date: 2/14/2024 3:07:02 PM ******/
DROP TYPE [dbo].[TVP_DataImport_GMAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMAction]    Script Date: 2/14/2024 3:07:02 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_GMAction] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[ResponsibleAttorney] [nvarchar](5) NULL,
	[Remarks] [nvarchar](max) NULL,
	[ActionDue] [nvarchar](60) NOT NULL,
	[DueDate] [datetime2](7) NOT NULL,
	[Indicator] [nvarchar](20) NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[DueDateRemarks] [nvarchar](max) NULL,
	[DueDateAttorney] [nvarchar](5) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_GMAction]    Script Date: 2/14/2024 3:06:52 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE      PROCEDURE [dbo].[procDataImport_GMAction] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_GMAction readonly
		
) 
As 


If @Action=0
Begin
   Declare @Structure as TVP_DataImport_GMAction 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set SubCase=isnull(SubCase,'')

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='GMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, IsNull(@CaseNumberLabel,'Case Number') + ' + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and gm.SubCase=list.SubCase
	   Where gm.MatId is null

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Responsible Attorney is not on file: %s',list.ResponsibleAttorney),list.RowNo+1 From #tmpDataImportList list 
	   Where list.ResponsibleAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.ResponsibleAttorney)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Due Date Attorney is not on file: %s',list.DueDateAttorney),list.RowNo+1 From #tmpDataImportList list 
	   Where list.DueDateAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.DueDateAttorney)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList list
	   Where not Exists(Select 1 From tblGMIndicator id where id.Indicator=list.Indicator)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter gm on list.CaseNumber =gm.CaseNumber and list.SubCase =gm.SubCase
			   Where gm.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter gm on list.CaseNumber =gm.CaseNumber and list.SubCase =gm.SubCase
			   Where gm.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End

	      Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Attorney is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter gm on list.CaseNumber =gm.CaseNumber and list.SubCase =gm.SubCase
			   Where Not Exists(Select 1 from tblGMMatterAttorney atty Where atty.MatId =gm.MatId And atty.AttorneyID in(Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End
	       
		   If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End


	   -- log duplicate entries
	   Select CaseNumber, SubCase, ActionType, BaseDate, ActionDue,DueDate, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber, SubCase, ActionType, BaseDate, ActionDue,DueDate Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.SubCase, tmp.ActionType, tmp.BaseDate, tmp.ActionDue,tmp.DueDate,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and tmp.SubCase=list.SubCase and tmp.ActionType=list.ActionType and 
	   tmp.BaseDate=list.BaseDate and tmp.ActionDue=list.ActionDue  and tmp.DueDate=list.DueDate 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s %s',dupes.CaseNumber, dupes.SubCase, dupes.ActionType, Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-'), 
			  dupes.ActionDue, Replace(Convert(Char(11), dupes.DueDate, 113),' ', '-')),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	 SubCase, ActionType, BaseDate, ActionDue, DueDate,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	 SubCase, ActionType, BaseDate, ActionDue, DueDate) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From tblGMActionDue due Inner Join tblGMDueDate dd on due.ActID=dd.ActId
		  Where due.CaseNumber=list.CaseNumber and
		            due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate and dd.ActionDue=list.ActionDue and
					dd.DueDate=list.DueDate))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s %s %s',dupes.CaseNumber, dupes.SubCase, dupes.ActionType,
			  Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-'),dupes.ActionDue, Replace(Convert(Char(11), dupes.DueDate, 113),' ', '-')),dupes.RowNo+1 From 
			  (Select CaseNumber,  SubCase, ActionType, BaseDate, ActionDue, DueDate, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From tblGMActionDue due Inner Join tblGMDueDate dd on due.ActID=dd.ActId
		            Where due.CaseNumber=list.CaseNumber and
		            due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate and dd.ActionDue=list.ActionDue and
					dd.DueDate=list.DueDate)
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   Insert Into tblGMActionDue(MatId,CaseNumber,SubCase,ActionType,BaseDate,ResponseDate,ComputerGenerated,ResponsibleID,Remarks,CreatedBy, UpdatedBy,DateCreated,LastUpdate)
       Select Distinct gm.MatId,gm.CaseNumber,gm.SubCase,src.ActionType,src.BaseDate,src.ResponseDate,0,respAtty.AttorneyId,src.Remarks,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate           
       From #tmpDataImportList src 
	   Inner Join tblGMMatter gm on gm.CaseNumber=src.CaseNumber and gm.SubCase=src.SubCase
	   Left Join tblAttorney respAtty on respAtty.Attorney=src.ResponsibleAttorney
	   Where Not Exists(Select 1 From tblGMActionDue due Inner Join tblGMDueDate dd on due.ActID=dd.ActId
		            Where due.CaseNumber=src.CaseNumber and
		            due.SubCase=src.SubCase and due.ActionType=src.ActionType and  due.BaseDate=src.BaseDate and dd.ActionDue=src.ActionDue and
					dd.DueDate=src.DueDate)	and					
					Not Exists(Select * From (Select CaseNumber, SubCase, ActionType, BaseDate, ActionDue, DueDate,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	 SubCase, ActionType, BaseDate, ActionDue, DueDate) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.SubCase=src.SubCase and 
							   dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.ActionDue=src.ActionDue and
							   dupes.DueDate=src.DueDate and dupes.MaxRowNo=src.RowNo)

        Insert Into tblGMDueDate(ActId,ActionDue,DueDate,Indicator,DateTaken,Remarks,AttorneyID,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select Distinct ad.ActId,src.ActionDue, src.DueDate,src.Indicator, src.DateTaken, src.Remarks, ddAtty.AttorneyId,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate           
        From #tmpDataImportList src 
	    Inner Join tblGMActionDue ad on ad.CaseNumber=src.CaseNumber and ad.Subcase=src.Subcase and ad.ActionType=src.ActionType and ad.BaseDate=src.BaseDate
		Left Join tblAttorney ddAtty on ddAtty.Attorney=src.DueDateAttorney

		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_IDSNonPat]    Script Date: 2/14/2024 3:07:48 PM ******/
DROP PROCEDURE [dbo].[procDataImport_IDSNonPat]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_IDSNonPat]    Script Date: 2/14/2024 3:07:57 PM ******/
DROP TYPE [dbo].[TVP_DataImport_IDSNonPat]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_IDSNonPat]    Script Date: 2/14/2024 3:07:57 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_IDSNonPat] AS TABLE(
	[CaseNumber] [varchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [varchar](8) NULL,
	[NonPatentLiteratureInfo] [nvarchar](max) NOT NULL,
	[DocFilePath] [nvarchar](255) NULL,
	[RefSource] [nvarchar](20) NULL,
	[RefDate] [datetime2](7) NULL,
	[RelatedDateFiled] [datetime2](7) NULL,
	[Applicable] [bit] NOT NULL,
	[HasTranslation] [bit] NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_IDSNonPat]    Script Date: 2/14/2024 3:07:48 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create  PROCEDURE [dbo].[procDataImport_IDSNonPat] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_IDSNonPat readonly
		
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_IDSNonPat 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set SubCase='' where SubCase is null

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase
	   Where ca.AppId is null

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- log duplicate entries
	   Select CaseNumber,	Country, SubCase, NonPatentLiteratureInfo, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber,	Country, SubCase, NonPatentLiteratureInfo Having Count(*) > 1
	   Select tmp.CaseNumber,	tmp.Country, tmp.SubCase, tmp.NonPatentLiteratureInfo,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and	tmp.Country=list.Country and tmp.SubCase=list.SubCase 
	   and tmp.NonPatentLiteratureInfo=list.NonPatentLiteratureInfo

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.NonPatentLiteratureInfo),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	Country, SubCase, NonPatentLiteratureInfo,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	Country, SubCase, NonPatentLiteratureInfo) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From (
						Select ca.CaseNumber, ca.Country,ca.SubCase, l.NonPatLiteratureInfo
                        From tblPatAppNonPatLiterature l  Inner Join tblPatCountryApplication ca on l.AppId=ca.AppId
			  ) ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.NonPatLiteratureInfo=list.NonPatentLiteratureInfo)) 					
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.NonPatentLiteratureInfo),dupes.RowNo+1 From  
			  (Select CaseNumber, Country, SubCase, NonPatentLiteratureInfo, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From (
						Select ca.CaseNumber, ca.Country,ca.SubCase, l.NonPatLiteratureInfo
                        From tblPatAppNonPatLiterature l  Inner Join tblPatCountryApplication ca on l.AppId=ca.AppId
			  ) ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.NonPatLiteratureInfo=list.NonPatentLiteratureInfo) 
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   Insert Into tblPatAppNonPatLiterature(AppId
           ,NonPatLiteratureInfo
           ,DocFilePath
           ,RelatedDateFiled
           ,ReferenceDate
           ,ReferenceSrc
		   ,ActiveSwitch
		   ,HasTranslation
           ,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select ca.AppId, src.NonPatentLiteratureInfo, src.DocFilePath,src.RelatedDateFiled, src.RefDate, src.RefSource,isnull(src.Applicable,1), isnull(src.HasTranslation,0),
		       @CreatedBy,@CreatedBy,@ImportDate,@ImportDate
        From #tmpDataImportList src 
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and ca.SubCase=src.SubCase
	    Where Not Exists(Select 1 From (Select ca.CaseNumber, ca.Country,ca.SubCase, l.NonPatLiteratureInfo
                        From tblPatAppNonPatLiterature l  Inner Join tblPatCountryApplication ca on l.AppId=ca.AppId) ids Where ids.CaseNumber=src.CaseNumber and	ids.Country=src.Country and
		            ids.SubCase=src.SubCase and ids.NonPatLiteratureInfo=src.NonPatentLiteratureInfo) and					
					Not Exists(Select * From (Select CaseNumber,	Country, SubCase, NonPatentLiteratureInfo,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	Country, SubCase, NonPatentLiteratureInfo) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase and 
							   dupes.NonPatentLiteratureInfo=src.NonPatentLiteratureInfo and dupes.MaxRowNo=src.RowNo)

		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_IDSRef]    Script Date: 2/14/2024 3:08:38 PM ******/
DROP PROCEDURE [dbo].[procDataImport_IDSRef]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_IDSRef]    Script Date: 2/14/2024 3:08:45 PM ******/
DROP TYPE [dbo].[TVP_DataImport_IDSRef]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_IDSRef]    Script Date: 2/14/2024 3:08:45 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_IDSRef] AS TABLE(
	[CaseNumber] [varchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [varchar](8) NULL,
	[RefCaseNumber] [varchar](25) NULL,
	[RefCountry] [varchar](5) NOT NULL,
	[RefSubCase] [varchar](8) NULL,
	[RefPublicationNumber] [varchar](20) NULL,
	[RefPublicationDate] [datetime2](7) NULL,
	[RefPatentNumber] [varchar](20) NULL,
	[RefIssueDate] [datetime2](7) NULL,
	[RefApplicantName] [varchar](100) NULL,
	[RefSource] [varchar](20) NULL,
	[RefDate] [datetime2](7) NULL,
	[RelatedDateFiled] [datetime2](7) NULL,
	[Applicable] [bit] NOT NULL,
	[HasTranslation] [bit] NULL,
	[ReliedUpon] [bit] NULL,
	[KindCode] [varchar](2) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RefPages] [nvarchar](128) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_IDSRef]    Script Date: 2/14/2024 3:08:38 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create PROCEDURE [dbo].[procDataImport_IDSRef] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_IDSRef readonly
		
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_IDSRef 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @AllApplicable bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end
   Set @AllApplicable=case when JSON_VALUE(@Options,'$.AllApplicable') = 'true' then 1 else 0 end
   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set 
			SubCase=isnull(SubCase,''),
			RefCaseNumber=isnull(RefCaseNumber,''),
			RefSubCase=isnull(RefSubCase,''),
			RefPublicationNumber=isnull(RefPublicationNumber,''),
			RefPatentNumber=isnull(RefPatentNumber,'')

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase
	   Where ca.AppId is null

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Reference ' + @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.RefCaseNumber and ca.Country=list.RefCountry and ca.SubCase=list.RefSubCase
	   Where list.RefCaseNumber > '' and ca.AppId is null

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- log duplicate entries
	   Select CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber Having Count(*) > 1
	   Select tmp.CaseNumber,	tmp.Country, tmp.SubCase, tmp.RefCaseNumber, tmp.RefCountry, tmp.RefSubCase, tmp.RefPublicationNumber, tmp.RefPatentNumber,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and	tmp.Country=list.Country and tmp.SubCase=list.SubCase and tmp.RefCaseNumber=list.RefCaseNumber and 
	   tmp.RefCountry=list.RefCountry and tmp.RefSubCase=list.RefSubCase  and 
	   tmp.RefPublicationNumber=list.RefPublicationNumber and tmp.RefPatentNumber=list.RefPatentNumber

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.RefCaseNumber, dupes.RefCountry, dupes.RefSubCase, dupes.RefPublicationNumber, dupes.RefPatentNumber),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From vwPatIDSDataImportReferences ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.RelCaseNumber=list.RefCaseNumber and  ids.RelCountry=list.RefCountry and ids.RelSubCase=list.RefSubCase and
					ids.RelatedPubNumber=list.RefPublicationNumber and ids.RelatedPatNumber=list.RefPatentNumber))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.RefCaseNumber, dupes.RefCountry, dupes.RefSubCase, dupes.RefPublicationNumber, dupes.RefPatentNumber),dupes.RowNo+1 From 
			  (Select CaseNumber, Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From vwPatIDSDataImportReferences ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.RelCaseNumber=list.RefCaseNumber and  ids.RelCountry=list.RefCountry and ids.RelSubCase=list.RefSubCase and
					ids.RelatedPubNumber=list.RefPublicationNumber and ids.RelatedPatNumber=list.RefPatentNumber)
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End

	   If (@AllApplicable=1)
	   Begin
			Update #tmpDataImportList
			Set Applicable = 1
			Where Applicable IS NULL OR Applicable = 0
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran   


	   Insert Into tblPatIDSRelatedCases(RelatedAppId,AppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,RelatedDateFiled
           ,ReferenceSrc,ReferenceDate,ActiveSwitch,HasTranslation,ReliedUpon,KindCode,Remarks,RefPages, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select case when ca2.AppId is null then 0 else ca2.AppId end,ca.AppId,src.RefCaseNumber,src.RefCountry,src.RefSubCase,'Cited'
           ,src.RefPublicationNumber,src.RefPublicationDate,src.RefPatentNumber,src.RefIssueDate,src.RefApplicantName,src.RelatedDateFiled
           ,src.RefSource,src.RefDate,isnull(src.Applicable,0),isnull(src.HasTranslation,0),isnull(src.ReliedUpon,0),src.KindCode,src.Remarks,src.RefPages,'Imp',
		   @CreatedBy,@CreatedBy,@ImportDate,@ImportDate
        From #tmpDataImportList src 
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and ca.SubCase=src.SubCase
		Left Join tblPatCountryApplication ca2 on ca2.CaseNumber=src.RefCaseNumber and ca2.Country=src.RefCountry and ca2.SubCase=src.RefSubCase
	    Where Not Exists(Select 1 From vwPatIDSDataImportReferences ids Where ids.CaseNumber=src.CaseNumber and	ids.Country=src.Country and
		            ids.SubCase=src.SubCase and ids.RelCaseNumber=src.RefCaseNumber and  ids.RelCountry=src.RefCountry and ids.RelSubCase=src.RefSubCase and
					ids.RelatedPubNumber=src.RefPublicationNumber and ids.RelatedPatNumber=src.RefPatentNumber) and					
					Not Exists(Select * From (Select CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase and 
							   dupes.RefCaseNumber=src.RefCaseNumber and dupes.RefCountry=src.RefCountry and dupes.RefSubCase=src.RefSubCase and
							   dupes.RefPublicationNumber=src.RefPublicationNumber and dupes.RefPatentNumber=src.RefPatentNumber and dupes.MaxRowNo=src.RowNo)


		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   

End


GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Inventor]    Script Date: 2/14/2024 3:09:31 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Inv_Inventor]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvInventor]    Script Date: 2/14/2024 3:09:39 PM ******/
DROP TYPE [dbo].[TVP_DataImport_InvInventor]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvInventor]    Script Date: 2/14/2024 3:09:39 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_InvInventor] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[LastName] [nvarchar](25) NOT NULL,
	[FirstName] [nvarchar](25) NULL,
	[MiddleName] [nvarchar](25) NULL,
	[IsApplicant] [bit] NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Inventor]    Script Date: 2/14/2024 3:09:31 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE    PROCEDURE [dbo].[procDataImport_Inv_Inventor] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_InvInventor readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_InvInventor 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try
	 
	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,LastName,FirstName,MiddleName, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By CaseNumber,LastName,FirstName,MiddleName Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.LastName,tmp.FirstName,tmp.MiddleName,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.LastName=list.LastName and tmp.FirstName=list.FirstName and tmp.MiddleName=list.MiddleName
	   

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,dupes.LastName,dupes.FirstName,dupes.MiddleName),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,LastName,FirstName,MiddleName,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,LastName,FirstName,MiddleName) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
	    Declare @CaseNumberLabel varchar(100) = 'Case Number'
		Select @CaseNumberLabel = OptionValue From tblPubOptions Where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('%s is not on file: %s',@CaseNumberLabel,CaseNumber),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatInvention inv Where inv.CaseNumber=list.CaseNumber)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

			   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatOwnerInv oa Where oa.InvId=inv.InvId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else 
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You are not allowed to import inventor records',0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran

	   Insert Into tblPatInventor(LastName, FirstName,MiddleInitial,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
       Select Distinct trim(src.LastName), trim(src.FirstName),trim(src.MiddleName),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
       Where Not Exists(Select 1 From tblPatInventor dtn Where dtn.LastName=trim(src.LastName) and isnull(dtn.FirstName,'')=trim(isnull(src.FirstName,'')) and isnull(dtn.MiddleInitial,'')=trim(isnull(src.MiddleName,'')))

	   Insert Into tblPatInventorInv(InvId,InventorID,OrderOfEntry,IsApplicant,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select inv.InvId,invtr.InventorID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),IsApplicant,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList list
	        Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Inner Join tblPatInventor invtr on isnull(list.LastName,'')=isnull(invtr.LastName,'') and isnull(list.FirstName,'')=isnull(invtr.FirstName,'') and isnull(list.MiddleName,'')=isnull(invtr.MiddleInitial,'')
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatInventorInv Where invid=inv.invId) currentMax           
		   Where Not Exists(Select 1 From tblPatInventorInv Where InvId=inv.InvId and InventorId=invtr.InventorID)   
	   
	   Insert Into tblPatInventorApp(AppId,InventorID,OrderOfEntry,IsApplicant,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select app.AppId,invtr.InventorID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),IsApplicant,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList list
	        Inner Join tblPatCountryApplication app on app.CaseNumber=list.CaseNumber
			Inner Join tblPatInventor invtr on isnull(list.LastName,'')=isnull(invtr.LastName,'') and isnull(list.FirstName,'')=isnull(invtr.FirstName,'') and isnull(list.MiddleName,'')=isnull(invtr.MiddleInitial,'')
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatInventorApp Where AppId=app.AppId) currentMax           
		   Where Not Exists(Select 1 From tblPatInventorApp Where AppId=app.AppId and InventorId=invtr.InventorID)   

	   Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Keyword]    Script Date: 2/14/2024 3:10:20 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Inv_Keyword]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvKeyword]    Script Date: 2/14/2024 3:10:30 PM ******/
DROP TYPE [dbo].[TVP_DataImport_InvKeyword]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvKeyword]    Script Date: 2/14/2024 3:10:30 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_InvKeyword] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Keyword] [nvarchar](50) NOT NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Keyword]    Script Date: 2/14/2024 3:10:20 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE      PROCEDURE [dbo].[procDataImport_Inv_Keyword] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_InvKeyword readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_InvKeyword 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Keyword, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Keyword Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Keyword,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Keyword=list.Keyword 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s',dupes.CaseNumber,dupes.Keyword),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Keyword,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Keyword) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s',CaseNumber),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatInvention Inv Where Inv.CaseNumber=list.CaseNumber)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatOwnerInv oa Where oa.InvId=inv.InvId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatInventorInv oa Where oa.InvId=inv.InvId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

	       Else 
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You are not allowed to import keyword records',0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End




	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran
	   
	   Insert Into tblPatKeyword(InvId,Keyword,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select Inv.InvId,list.Keyword, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,Keyword Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblPatInvention Inv on Inv.CaseNumber=list.CaseNumber 
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatKeyword Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatKeyword Where InvId=Inv.InvId and Keyword=list.Keyword)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Owner]    Script Date: 2/14/2024 3:11:08 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Inv_Owner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvOwner]    Script Date: 2/14/2024 3:11:18 PM ******/
DROP TYPE [dbo].[TVP_DataImport_InvOwner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvOwner]    Script Date: 2/14/2024 3:11:18 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_InvOwner] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[OwnerCode] [nvarchar](10) NOT NULL,
	[OwnerName] [nvarchar](60) NULL,
	[Percentage] [float] NULL,
	[IsApplicant] [bit] NULL,
	[cpi_rowno] [int] NULL
)
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Owner]    Script Date: 2/14/2024 3:11:08 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE    PROCEDURE [dbo].[procDataImport_Inv_Owner] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_InvOwner readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_InvOwner 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,OwnerCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By CaseNumber,OwnerCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.OwnerCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.OwnerCode=list.OwnerCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s',dupes.CaseNumber,dupes.OwnerCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,OwnerCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,OwnerCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
	    Declare @CaseNumberLabel varchar(100) = 'Case Number'
		Select @CaseNumberLabel = OptionValue From tblPubOptions Where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('%s is not on file: %s',@CaseNumberLabel,CaseNumber),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatInvention inv Where inv.CaseNumber=list.CaseNumber)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else 
		   Begin
		      Declare @OwnerLabel varchar(100) = 'Owner'
		      Select @OwnerLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelOwner'

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, FormatMessage('You are not allowed to import %s records',@OwnerLabel),0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End


	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran

	   Insert Into tblOwner(Owner,OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
       Select Distinct trim(src.OwnerCode), trim(src.OwnerName),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
       Where Not Exists(Select 1 From tblOwner dtn Where dtn.Owner=trim(src.OwnerCode)) 

	   Insert Into tblPatOwnerInv(InvId,OwnerID,OrderOfEntry,Percentage,IsApplicant,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select inv.InvId,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),list.Percentage,list.IsApplicant,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select *,Row_Number() Over (Partition By CaseNumber,OwnerCode Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatOwnerInv Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatOwnerInv Where InvId=inv.InvId and OwnerId=ow.OwnerId)   

       Insert Into tblPatOwnerApp(AppId,OwnerID,OrderOfEntry,Percentage,IsApplicant,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select app.AppId,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),list.Percentage,list.IsApplicant,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select *,Row_Number() Over (Partition By CaseNumber,OwnerCode Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblPatCountryApplication app on app.CaseNumber=list.CaseNumber
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatOwnerApp Where AppId=app.AppId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatOwnerApp Where AppId=app.AppId and OwnerId=ow.OwnerId)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End





GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Product]    Script Date: 2/14/2024 3:11:54 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Inv_Product]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvProduct]    Script Date: 2/14/2024 3:12:04 PM ******/
DROP TYPE [dbo].[TVP_DataImport_InvProduct]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvProduct]    Script Date: 2/14/2024 3:12:04 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_InvProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL,
	[cpi_rowno] [int] NULL
)
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Product]    Script Date: 2/14/2024 3:11:54 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE        PROCEDURE [dbo].[procDataImport_Inv_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_InvProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_InvProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s',dupes.CaseNumber,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s',CaseNumber),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatInvention Inv Where Inv.CaseNumber=list.CaseNumber)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatOwnerInv oa Where oa.InvId=inv.InvId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatInventorInv oa Where oa.InvId=inv.InvId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

	       Else 
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You are not allowed to import product records',0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End




	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran

	   Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
       Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
       Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 
	   
	   Insert Into tblPatProductInv(InvId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select Inv.InvId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblPatInvention Inv on Inv.CaseNumber=list.CaseNumber 
			Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatProductInv Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatProductInv Where InvId=Inv.InvId and ProductId=prd.ProductId)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_OtherParty]    Script Date: 2/14/2024 3:13:11 PM ******/
DROP PROCEDURE [dbo].[procDataImport_OtherParty]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_OtherParty]    Script Date: 2/14/2024 3:13:18 PM ******/
DROP TYPE [dbo].[TVP_DataImport_OtherParty]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_OtherParty]    Script Date: 2/14/2024 3:13:18 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_OtherParty] AS TABLE(
	[OtherParty] [nvarchar](50) NOT NULL,
	[ContactPerson] [nvarchar](50) NULL,
	[ContactTitle] [nvarchar](50) NULL,
	[Greeting] [nvarchar](50) NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[Country] [nvarchar](5) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[POCountry] [nvarchar](5) NULL,
	[Language] [nvarchar](10) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[EMail] [nvarchar](max) NULL,
	[WebSite] [nvarchar](255) NULL,
	[Remarks] [nvarchar](max) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_OtherParty]    Script Date: 2/14/2024 3:13:11 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataImport_OtherParty] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_OtherParty readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_OtherParty 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   
   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select OtherParty, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By OtherParty Having Count(*) > 1
	   Select tmp.OtherParty,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.OtherParty=list.OtherParty

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate %s Code: %s','Other Party',dupes.OtherParty),dupes.MaxRowNo+1 From  
				   (Select OtherParty,Max(RowNo) as MaxRowNo From #dupes group by OtherParty) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From @List list Where Exists(Select 1 From tblGMOtherParty cl Where cl.OtherParty=list.OtherParty))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('%s Code already exists in the database: %s','Other Party',dupes.OtherParty),dupes.RowNo+1 From 
			  (Select OtherParty, RowNo From #tmpDataImportList  list   Where Exists(Select 1 From tblGMOtherParty cl Where cl.OtherParty=list.OtherParty)) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran

		Insert Into tblGMOtherParty(OtherParty, ContactPerson,ContactTitle,	Greeting,Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, 
		                            POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, POState, POZipCode,
									[Language],PhoneNumber,FaxNumber, EMail, MobileNumber, Remarks, WebSite,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
		Select OtherParty, ContactPerson,ContactTitle,	Greeting,Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, 
		                            POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, POState, POZipCode,
									[Language],PhoneNumber,FaxNumber, EMail, MobileNumber, Remarks, WebSite,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate
          From #tmpDataImportList src 
		     Where Not Exists(Select 1 From tblGMOtherParty dtn Where dtn.OtherParty=src.OtherParty) And 
				   Not Exists(Select * From (Select OtherParty,Max(RowNo) as MaxRowNo From #dupes group by OtherParty) dupes Where dupes.OtherParty=src.OtherParty and dupes.MaxRowNo=src.RowNo) 

		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId

	    Commit tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   
   
End




GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Owner]    Script Date: 2/14/2024 3:14:13 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Owner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Owner]    Script Date: 2/14/2024 3:14:19 PM ******/
DROP TYPE [dbo].[TVP_DataImport_Owner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Owner]    Script Date: 2/14/2024 3:14:19 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_Owner] AS TABLE(
	[OwnerCode] [nvarchar](10) NOT NULL,
	[OwnerName] [nvarchar](60) NOT NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[GenAllLetters] [int] NULL,
	[Language] [nvarchar](10) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Owner]    Script Date: 2/14/2024 3:14:13 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[procDataImport_Owner] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_Owner readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_Owner 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   
   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   -- Entity filter
	   If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=3)
	   Begin
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   Select @ImportId,2, 'You are not allowed to import owner records',0 
		   RaisError('Permission issue',12,1)
		   return
	   End

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select OwnerCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By OwnerCode Having Count(*) > 1
	   Select tmp.OwnerCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.OwnerCode=list.OwnerCode

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
		  Declare @OwnerLabel varchar(100) = 'Owner'
		  Select @OwnerLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelOwner'
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate %s Code: %s',@OwnerLabel,dupes.OwnerCode),dupes.MaxRowNo+1 From  
				   (Select OwnerCode,Max(RowNo) as MaxRowNo From #dupes group by OwnerCode) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From @List list Where Exists(Select 1 From tblOwner cl Where cl.Owner=list.OwnerCode))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('%s Code already exists in the database: %s',@OwnerLabel,dupes.OwnerCode),dupes.RowNo+1 From 
			  (Select OwnerCode, RowNo From #tmpDataImportList  list   Where Exists(Select 1 From tblOwner cl Where cl.Owner=list.OwnerCode)) dupes
			  Set @WithError=1
		  End	  

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran
		Insert Into tblOwner(Owner, OwnerName,	Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, EMail, FaxNumber, 
						 GenAllLetters, [Language], MobileNumber, POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, 
						 POState, POZipCode, PhoneNumber, Remarks, WebSite,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
        Select OwnerCode, OwnerName,	Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, EMail, FaxNumber, 
						 GenAllLetters, [Language], MobileNumber, POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, 
						 POState, POZipCode, PhoneNumber, Remarks, WebSite,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate
          From #tmpDataImportList src 
		     Where Not Exists(Select 1 From tblOwner dtn Where dtn.Owner=src.OwnerCode) And 
				   Not Exists(Select * From (Select OwnerCode,Max(RowNo) as MaxRowNo From #dupes group by OwnerCode) dupes Where dupes.OwnerCode=src.OwnerCode and dupes.MaxRowNo=src.RowNo) 

        --Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', JsonData = (Select * From #tmpDataImportList For Json Auto) Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch
   
   
End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Pat_Assignment]    Script Date: 2/14/2024 3:15:09 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Pat_Assignment]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_PatAssignment]    Script Date: 2/14/2024 3:15:19 PM ******/
DROP TYPE [dbo].[TVP_DataImport_PatAssignment]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_PatAssignment]    Script Date: 2/14/2024 3:15:19 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_PatAssignment] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[AssignmentFrom] [nvarchar](50) NOT NULL,
	[AssignmentTo] [nvarchar](50) NOT NULL,
	[AssignmentDate] [datetime2](7) NOT NULL,
	[Reel] [varchar](8) NULL,
	[Frame] [varchar](8) NULL,
	[AssignmentStatus] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Pat_Assignment]    Script Date: 2/14/2024 3:15:09 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE      PROCEDURE [dbo].[procDataImport_Pat_Assignment] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_PatAssignment readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_PatAssignment 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,
	   AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.AssignmentFrom,tmp.AssignmentTo,tmp.AssignmentDate,tmp.Reel,tmp.Frame,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and 
		  tmp.AssignmentFrom=list.AssignmentFrom and tmp.AssignmentTo=list.AssignmentTo and tmp.AssignmentDate=list.AssignmentDate and tmp.Reel=list.Reel and tmp.Frame=list.Frame

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.AssignmentFrom,dupes.AssignmentTo,convert(varchar, dupes.AssignmentDate, 101),dupes.Reel,dupes.Frame),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountryApplication ca Where ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase_)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Assignment Status is not on file: %s',list.AssignmentStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where list.AssignmentStatus > '' and Not Exists(Select 1 From tblPatAssignmentStatus st Where st.AssignmentStatus=list.AssignmentStatus)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where ca.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatOwnerApp oa Where oa.AppId=ca.AppId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatInventorApp oa Where oa.AppId=ca.AppId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End


	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran
	   
	   Insert Into tblPatAssignmentHistory(AppId,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame,AssignmentStatus,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select ca.AppId,list.AssignmentFrom,list.AssignmentTo,list.AssignmentDate,isnull(list.Reel,''),isnull(list.Frame,''),list.AssignmentStatus,list.Remarks, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase_
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatAssignmentHistory Where AppId=ca.AppId and 
		   AssignmentFrom=list.AssignmentFrom and AssignmentTo=list.AssignmentTo and AssignmentDate=list.AssignmentDate and Reel=isnull(list.Reel,'') and Frame=isnull(list.Frame,''))   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_PatAction]    Script Date: 2/14/2024 3:16:23 PM ******/
DROP PROCEDURE [dbo].[procDataImport_PatAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_PatAction]    Script Date: 2/14/2024 3:16:28 PM ******/
DROP TYPE [dbo].[TVP_DataImport_PatAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_PatAction]    Script Date: 2/14/2024 3:16:28 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_PatAction] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[FromCountryLaw] [bit] NULL,
	[ResponsibleAttorney] [nvarchar](5) NULL,
	[Remarks] [nvarchar](max) NULL,
	[ActionDue] [nvarchar](60) NOT NULL,
	[DueDate] [datetime2](7) NOT NULL,
	[Indicator] [nvarchar](20) NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[DueDateRemarks] [nvarchar](max) NULL,
	[DueDateAttorney] [nvarchar](5) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_PatAction]    Script Date: 2/14/2024 3:16:23 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create      PROCEDURE [dbo].[procDataImport_PatAction] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_PatAction readonly
		
) 
As 


If @Action=0
Begin
   Declare @Structure as TVP_DataImport_PatAction 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set SubCase=isnull(SubCase,'')

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase
	   Where ca.AppId is null

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Responsible Attorney is not on file: %s',list.ResponsibleAttorney),list.RowNo+1 From #tmpDataImportList list 
	   Where list.ResponsibleAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.ResponsibleAttorney)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Due Date Attorney is not on file: %s',list.DueDateAttorney),list.RowNo+1 From #tmpDataImportList list 
	   Where list.DueDateAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.DueDateAttorney)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList list
	   Where not Exists(Select 1 From tblPatIndicator id where id.Indicator=list.Indicator)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where ca.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatOwnerApp oa Where oa.AppId=ca.AppId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatInventorApp oa Where oa.AppId=ca.AppId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End


		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End


	   -- log duplicate entries
	   Select CaseNumber,Country, SubCase, ActionType, BaseDate, ActionDue,DueDate, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber,Country, SubCase, ActionType, BaseDate, ActionDue,DueDate Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country, tmp.SubCase, tmp.ActionType, tmp.BaseDate, tmp.ActionDue,tmp.DueDate,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and	tmp.Country=list.Country and tmp.SubCase=list.SubCase and tmp.ActionType=list.ActionType and 
	   tmp.BaseDate=list.BaseDate and tmp.ActionDue=list.ActionDue  and tmp.DueDate=list.DueDate 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s %s %s',dupes.CaseNumber, dupes.Country, dupes.SubCase, dupes.ActionType, Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-'), 
			  dupes.ActionDue, Replace(Convert(Char(11), dupes.DueDate, 113),' ', '-')),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From tblPatActionDue due Inner Join tblPatDueDate dd on due.ActID=dd.ActId
		  Where due.CaseNumber=list.CaseNumber and	due.Country=list.Country and
		            due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate and dd.ActionDue=list.ActionDue and
					dd.DueDate=list.DueDate))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.ActionType,
			  Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-'),dupes.ActionDue, Replace(Convert(Char(11), dupes.DueDate, 113),' ', '-')),dupes.RowNo+1 From 
			  (Select CaseNumber, Country, SubCase, ActionType, BaseDate, ActionDue, DueDate, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From tblPatActionDue due Inner Join tblPatDueDate dd on due.ActID=dd.ActId
		            Where due.CaseNumber=list.CaseNumber and	due.Country=list.Country and
		            due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate and dd.ActionDue=list.ActionDue and
					dd.DueDate=list.DueDate)
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ResponseDate,ComputerGenerated,IsElectronic,ResponsibleID,Remarks,CreatedBy, UpdatedBy,DateCreated,LastUpdate)
       Select Distinct ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,src.ActionType,src.BaseDate,src.ResponseDate,Isnull(src.FromCountryLaw,0),0,respAtty.AttorneyId,src.Remarks,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate           
       From #tmpDataImportList src 
	   Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and ca.SubCase=src.SubCase
	   Left Join tblAttorney respAtty on respAtty.Attorney=src.ResponsibleAttorney
	   Where Not Exists(Select 1 From tblPatActionDue due Inner Join tblPatDueDate dd on due.ActID=dd.ActId
		            Where due.CaseNumber=src.CaseNumber and	due.Country=src.Country and
		            due.SubCase=src.SubCase and due.ActionType=src.ActionType and  due.BaseDate=src.BaseDate and dd.ActionDue=src.ActionDue and
					dd.DueDate=src.DueDate)	and					
					Not Exists(Select * From (Select CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase and 
							   dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.ActionDue=src.ActionDue and
							   dupes.DueDate=src.DueDate and dupes.MaxRowNo=src.RowNo)

        Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,DateTaken,Remarks,AttorneyID,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select Distinct ad.ActId,src.ActionDue, src.DueDate,src.Indicator, src.DateTaken, src.Remarks, ddAtty.AttorneyId,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate           
        From #tmpDataImportList src 
	    Inner Join tblPatActionDue ad on ad.CaseNumber=src.CaseNumber and ad.Country=src.Country and ad.Subcase=src.Subcase and ad.ActionType=src.ActionType and ad.BaseDate=src.BaseDate
		Left Join tblAttorney ddAtty on ddAtty.Attorney=src.DueDateAttorney

		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   

End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_PatInventor]    Script Date: 2/14/2024 3:17:11 PM ******/
DROP PROCEDURE [dbo].[procDataImport_PatInventor]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_PatInventor]    Script Date: 2/14/2024 3:17:18 PM ******/
DROP TYPE [dbo].[TVP_DataImport_PatInventor]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_PatInventor]    Script Date: 2/14/2024 3:17:18 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_PatInventor] AS TABLE(
	[LastName] [nvarchar](25) NOT NULL,
	[FirstName] [nvarchar](25) NULL,
	[MiddleInitial] [nvarchar](25) NULL,
	[Citizenship] [nvarchar](5) NULL,
	[Language] [nvarchar](10) NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](50) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](50) NULL,
	[GenAllLetters] [int] NULL,
	[Greeting] [nvarchar](50) NULL,
	[MobileNumber] [nvarchar](50) NULL,
	[NativeInventorName] [nvarchar](50) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](50) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](50) NULL,
	[Remarks] [nvarchar](max) NULL,
	[EmployeeID] [nvarchar](30) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_PatInventor]    Script Date: 2/14/2024 3:17:11 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE   PROCEDURE [dbo].[procDataImport_PatInventor] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_PatInventor readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_PatInventor 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   
   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try
	   -- Entity filter
	   If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=5)
	   Begin
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   Select @ImportId,2, 'You are not allowed to import agent records',0 
		   RaisError('Permission issue',12,1)
		   return
	   End

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(FirstName, '') As FirstName_, IsNull(MiddleInitial, '') As MiddleInitial_ Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(FirstName, '') As FirstName_, IsNull(MiddleInitial, '') As MiddleInitial_ Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select LastName,IsNull(FirstName, '') As FirstName_, IsNull(MiddleInitial, '') As MiddleInitial_, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By LastName,IsNull(FirstName, ''),IsNull(MiddleInitial, '') Having Count(*) > 1

	   Select tmp.LastName,tmp.FirstName_,tmp.MiddleInitial_,list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.LastName=list.LastName and tmp.FirstName_=list.FirstName_ and tmp.MiddleInitial_=list.MiddleInitial_

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
		  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate Inventor: %s, %s %s',dupes.LastName,dupes.FirstName_,dupes.MiddleInitial_),dupes.MaxRowNo+1 From  
				   (Select LastName,FirstName_,MiddleInitial_,Max(RowNo) as MaxRowNo From #dupes group by LastName,FirstName_,MiddleInitial_) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From tblPatInventor cl Where cl.LastName=list.LastName and ISNULL(cl.FirstName,'')=list.FirstName_ and ISNULL(cl.MiddleInitial,'')=list.MiddleInitial_))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Inventor already exists in the database: %s, %s %s',dupes.LastName,dupes.FirstName_,dupes.MiddleInitial_),dupes.RowNo+1 From 
			  (Select LastName,FirstName_,MiddleInitial_, RowNo From #tmpDataImportList  list   
				Where Exists(Select 1 From tblPatInventor cl Where cl.LastName=list.LastName and ISNULL(cl.FirstName,'')=list.FirstName_ and ISNULL(cl.MiddleInitial,'')=list.MiddleInitial_)) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran

		Insert Into tblPatInventor(LastName, FirstName, MiddleInitial, 
						Citizenship, [Language],
						Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, 
						EMail, FaxNumber, GenAllLetters, LetterSendAs, [Greeting],
						MobileNumber, NativeInventorName,
						POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, POState, POZipCode, 
						PhoneNumber, Remarks, EmployeeID, WebSite,
						CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
                 Select LastName, FirstName, MiddleInitial, 
						Citizenship, [Language],
						Address1,Address2,Address3,Address4,City,Country,[State],ZipCode, 
						EMail, FaxNumber, ISNULL(GenAllLetters,1), 'T' AS LetterSendAs, [Greeting],
						MobileNumber, NativeInventorName,
						POAddress1, POAddress2, POAddress3, POAddress4, POCity, POCountry, POState, POZipCode, 
						PhoneNumber, Remarks, EmployeeID, WebSite,
						@CreatedBy,@CreatedBy,@ImportDate,@ImportDate
          From #tmpDataImportList src 
		     Where Not Exists(Select 1 From tblPatInventor dtn Where dtn.LastName=src.LastName and ISNULL(dtn.FirstName,'')=src.FirstName_ and ISNULL(dtn.MiddleInitial,'')=src.MiddleInitial_) And 
				   Not Exists(Select * From (Select LastName,FirstName_,MiddleInitial_,Max(RowNo) as MaxRowNo From #dupes group by LastName,FirstName_,MiddleInitial_) dupes Where dupes.LastName=src.LastName and dupes.FirstName_=src.FirstName_ and dupes.MiddleInitial_=src.MiddleInitial_ and dupes.MaxRowNo=src.RowNo) 
        
		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId

	    Commit tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   
   
End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Assignment]    Script Date: 2/14/2024 3:19:02 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Tmk_Assignment]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkAssignment]    Script Date: 2/14/2024 3:19:09 PM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkAssignment]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkAssignment]    Script Date: 2/14/2024 3:19:09 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkAssignment] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[AssignmentFrom] [nvarchar](50) NOT NULL,
	[AssignmentTo] [nvarchar](50) NOT NULL,
	[AssignmentDate] [datetime2](7) NOT NULL,
	[Reel] [varchar](8) NULL,
	[Frame] [varchar](8) NULL,
	[AssignmentStatus] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Assignment]    Script Date: 2/14/2024 3:19:02 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE      PROCEDURE [dbo].[procDataImport_Tmk_Assignment] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkAssignment readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkAssignment 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set Reel=isnull(Reel,''),Frame=isnull(Frame,'')

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,
	   AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.AssignmentFrom,tmp.AssignmentTo,tmp.AssignmentDate,tmp.Reel,tmp.Frame,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and 
		  tmp.AssignmentFrom=list.AssignmentFrom and tmp.AssignmentTo=list.AssignmentTo and tmp.AssignmentDate=list.AssignmentDate and tmp.Reel=list.Reel and tmp.Frame=list.Frame

	   If (@IgnoreDupes=0) 
	   Begin
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
		      Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s,%s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.AssignmentFrom,dupes.AssignmentTo,convert(varchar, dupes.AssignmentDate, 101),dupes.Reel,dupes.Frame),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame) dupes
		  End

		   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,AssignmentFrom, AssignmentTo,
                    Case When AssignmentDate is null then '' else Replace(Convert(Char(11), AssignmentDate, 113),' ', '-') end,Reel,Frame),RowNo+1 From #tmpDataImportList list
              Where Exists(Select 1 From tblTmkAssignmentHistory h Inner Join tblTmkTrademark tmk on tmk.TmkId=h.TmkId and tmk.CaseNumber=list.CaseNumber 
			  and tmk.Country=list.Country and tmk.SubCase=list.SubCase_ and h.AssignmentFrom=list.AssignmentFrom and h.AssignmentTo=list.AssignmentTo 
			  and h.AssignmentDate=list.AssignmentDate and isnull(h.Reel,'')=list.Reel and isnull(h.Frame,'')=list.Frame
			  )

          If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademark tmk Where tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Assignment Status is not on file: %s',list.AssignmentStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where list.AssignmentStatus > '' and Not Exists(Select 1 From tblTmkAssignmentStatus st Where st.AssignmentStatus=list.AssignmentStatus)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	    -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase			   
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran
	   
	   Insert Into tblTmkAssignmentHistory(TmkId,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame,AssignmentStatus,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select tmk.TmkId,list.AssignmentFrom,list.AssignmentTo,list.AssignmentDate,list.Reel,list.Frame,list.AssignmentStatus,list.Remarks, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,AssignmentFrom,AssignmentTo,AssignmentDate,Reel,Frame Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_
		   Where list.RowNum=1 And Not Exists(Select 1 From tblTmkAssignmentHistory Where TmkId=tmk.TmkId and 
		   AssignmentFrom=list.AssignmentFrom and AssignmentTo=list.AssignmentTo and AssignmentDate=list.AssignmentDate and isnull(Reel,'')=list.Reel and isnull(Frame,'')=list.Frame)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Goods]    Script Date: 2/14/2024 3:19:52 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Tmk_Goods]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkGoods]    Script Date: 2/14/2024 3:20:02 PM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkGoods]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkGoods]    Script Date: 2/14/2024 3:20:02 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkGoods] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[Class] [varchar](3) NOT NULL,
	[ClassType] [varchar](40) NOT NULL,
	[Goods] [nvarchar](max) NULL,
	[FirstUseDate] [datetime2](7) NULL,
	[FirstUseInCommerce] [datetime2](7) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Goods]    Script Date: 2/14/2024 3:19:52 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE      PROCEDURE [dbo].[procDataImport_Tmk_Goods] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkGoods readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkGoods 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 	   

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,Class,ClassType, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,
	   Class,ClassType Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.Class,tmp.ClassType,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and 
		  tmp.Class = list.Class and tmp.ClassType=list.ClassType

	   If (@IgnoreDupes=0) 
	   Begin
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
 		      Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.Class,dupes.ClassType),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,Class,ClassType,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,Class,ClassType) dupes
			  
		  End

		   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s',CaseNumber,Country,SubCase_,Class, ClassType),RowNo+1 From #tmpDataImportList list
              Where Exists(Select 1 From tblTmkTrademarkClass h Inner Join tblTmkTrademark tmk on tmk.TmkId=h.TmkId Inner Join tblTmkStandardGood sg on sg.ClassId=h.ClassId
			  Where tmk.CaseNumber=list.CaseNumber 
			  and tmk.Country=list.Country and tmk.SubCase=list.SubCase_ and sg.Class=list.Class and sg.ClassType=list.ClassType
			  )

		  If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademark tmk Where tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Standard Good is not on file: %s %s',list.Class,list.ClassType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkStandardGood sg Where sg.Class=list.Class and sg.ClassType=list.ClassType)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

		    -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase			   
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran

       Insert Into tblTmkTrademarkClass(TmkId,ClassId,Goods,FirstUseDate,FirstUseInCommerce,IsStandardGoods,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select tmk.TmkId, sg.ClassId, isnull(list.Goods,sg.StandardGoods), FirstUseDate,FirstUseInCommerce,case when list.Goods is null then 1 else 0 end, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,FirstUseDate,FirstUseInCommerce Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_
			Inner Join tblTmkStandardGood sg on sg.Class=list.Class and sg.ClassType=list.ClassType
		     Where Not Exists(Select 1 From tblTmkTrademarkClass Where TmkId=tmk.TmkId and ClassId=sg.ClassId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Keyword]    Script Date: 2/14/2024 3:21:19 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Tmk_Keyword]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkKeyword]    Script Date: 2/14/2024 3:21:29 PM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkKeyword]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkKeyword]    Script Date: 2/14/2024 3:21:29 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkKeyword] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[Keyword] [nvarchar](50) NOT NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Keyword]    Script Date: 2/14/2024 3:21:19 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE      PROCEDURE [dbo].[procDataImport_Tmk_Keyword] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkKeyword readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkKeyword 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,Keyword, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,Keyword Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.Keyword,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and tmp.Keyword=list.Keyword 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.Keyword),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,Keyword,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,Keyword) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademark tmk Where tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

		    -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase			   
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran
	   
	   Insert Into tblTmkKeyword(TmkId,Keyword,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select Tmk.TmkId,list.Keyword, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,Keyword Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_
		   Where list.RowNum=1 And Not Exists(Select 1 From tblTmkKeyword Where TmkId=Tmk.TmkId and Keyword=list.Keyword)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Owner]    Script Date: 2/14/2024 3:22:15 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Tmk_Owner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkOwner]    Script Date: 2/14/2024 3:22:25 PM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkOwner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkOwner]    Script Date: 2/14/2024 3:22:25 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkOwner] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[OwnerCode] [nvarchar](10) NOT NULL,
	[OwnerName] [nvarchar](60) NULL,
	[Percentage] [float] NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Owner]    Script Date: 2/14/2024 3:22:15 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE        PROCEDURE [dbo].[procDataImport_Tmk_Owner] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkOwner readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkOwner 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try
	   
	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,OwnerCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,OwnerCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.OwnerCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and tmp.OwnerCode=list.OwnerCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.OwnerCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,OwnerCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,OwnerCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademark tmk Where tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else 
		   Begin
		      Declare @OwnerLabel varchar(100) = 'Owner'
		      Select @OwnerLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelOwner'

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, FormatMessage('You are not allowed to import %s records',@OwnerLabel),0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran

	   Insert Into tblOwner(Owner,OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
       Select Distinct trim(src.OwnerCode), trim(src.OwnerName),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
       Where Not Exists(Select 1 From tblOwner dtn Where dtn.Owner=trim(src.OwnerCode)) 

	   Insert Into tblTmkOwner(TmkId,OwnerID,OrderOfEntry,Percentage,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select Tmk.TmkId,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),list.Percentage,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,OwnerCode Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkOwner Where Tmkid=Tmk.TmkId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblTmkOwner Where TmkId=Tmk.TmkId and OwnerId=ow.OwnerId)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Product]    Script Date: 2/14/2024 3:23:15 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Tmk_Product]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkProduct]    Script Date: 2/14/2024 3:23:24 PM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkProduct]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkProduct]    Script Date: 2/14/2024 3:23:24 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Product]    Script Date: 2/14/2024 3:23:15 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE        PROCEDURE [dbo].[procDataImport_Tmk_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademark tmk Where tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		    

		    -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase			   
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran
	   	   
			Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
			Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 	   

			Insert Into tblTmkProduct(TmkId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Select tmk.TmkId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  			(Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
			Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_
			Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkProduct Where TmkId=tmk.TmkId) currentMax           
			Where list.RowNum=1 And Not Exists(Select 1 From tblTmkProduct Where TmkId=tmk.TmkId and ProductId=prd.ProductId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_TmkAction]    Script Date: 2/14/2024 3:24:07 PM ******/
DROP PROCEDURE [dbo].[procDataImport_TmkAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkAction]    Script Date: 2/14/2024 3:24:19 PM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkAction]    Script Date: 2/14/2024 3:24:19 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkAction] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[FromCountryLaw] [bit] NULL,
	[ResponsibleAttorney] [nvarchar](5) NULL,
	[Remarks] [nvarchar](max) NULL,
	[ActionDue] [nvarchar](60) NOT NULL,
	[DueDate] [datetime2](7) NOT NULL,
	[Indicator] [nvarchar](20) NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[DueDateRemarks] [nvarchar](max) NULL,
	[DueDateAttorney] [nvarchar](5) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_TmkAction]    Script Date: 2/14/2024 3:24:07 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE      PROCEDURE [dbo].[procDataImport_TmkAction] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkAction readonly
		
) 
As 


If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkAction 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set SubCase=isnull(SubCase,'')

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='TMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase
	   Where tmk.TmkId is null

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Responsible Attorney is not on file: %s',list.ResponsibleAttorney),list.RowNo+1 From #tmpDataImportList list 
	   Where list.ResponsibleAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.ResponsibleAttorney)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Due Date Attorney is not on file: %s',list.DueDateAttorney),list.RowNo+1 From #tmpDataImportList list 
	   Where list.DueDateAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.DueDateAttorney)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList list
	   Where not Exists(Select 1 From tblTmkIndicator id where id.Indicator=list.Indicator)

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End


	   -- log duplicate entries
	   Select CaseNumber,Country, SubCase, ActionType, BaseDate, ActionDue,DueDate, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber,Country, SubCase, ActionType, BaseDate, ActionDue,DueDate Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country, tmp.SubCase, tmp.ActionType, tmp.BaseDate, tmp.ActionDue,tmp.DueDate,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and	tmp.Country=list.Country and tmp.SubCase=list.SubCase and tmp.ActionType=list.ActionType and 
	   tmp.BaseDate=list.BaseDate and tmp.ActionDue=list.ActionDue  and tmp.DueDate=list.DueDate 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s %s %s',dupes.CaseNumber, dupes.Country, dupes.SubCase, dupes.ActionType, Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-'), 
			  dupes.ActionDue, Replace(Convert(Char(11), dupes.DueDate, 113),' ', '-')),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From tblTmkActionDue due Inner Join tblTmkDueDate dd on due.ActID=dd.ActId
		  Where due.CaseNumber=list.CaseNumber and	due.Country=list.Country and
		            due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate and dd.ActionDue=list.ActionDue and
					dd.DueDate=list.DueDate))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.ActionType, 
			  Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-'),dupes.ActionDue, Replace(Convert(Char(11), dupes.DueDate, 113),' ', '-')),dupes.RowNo+1 From 
			  (Select CaseNumber, Country, SubCase, ActionType, BaseDate, ActionDue, DueDate, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From tblTmkActionDue due Inner Join tblTmkDueDate dd on due.ActID=dd.ActId
		            Where due.CaseNumber=list.CaseNumber and	due.Country=list.Country and
		            due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate and dd.ActionDue=list.ActionDue and
					dd.DueDate=list.DueDate)
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   Insert Into tblTmkActionDue(TmkId,CaseNumber,Country,SubCase,ActionType,BaseDate,ResponseDate,ComputerGenerated,IsElectronic,ResponsibleID,Remarks,CreatedBy, UpdatedBy,DateCreated,LastUpdate)
       Select Distinct tmk.TmkId,tmk.CaseNumber,tmk.Country,tmk.SubCase,src.ActionType,src.BaseDate,src.ResponseDate,Isnull(src.FromCountryLaw,0),0,respAtty.AttorneyId,src.Remarks,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate           
       From #tmpDataImportList src 
	   Inner Join tblTmkTrademark tmk on tmk.CaseNumber=src.CaseNumber and tmk.Country=src.Country and tmk.SubCase=src.SubCase
	   Left Join tblAttorney respAtty on respAtty.Attorney=src.ResponsibleAttorney
	   Where Not Exists(Select 1 From tblTmkActionDue due Inner Join tblTmkDueDate dd on due.ActID=dd.ActId
		            Where due.CaseNumber=src.CaseNumber and	due.Country=src.Country and
		            due.SubCase=src.SubCase and due.ActionType=src.ActionType and  due.BaseDate=src.BaseDate and dd.ActionDue=src.ActionDue and
					dd.DueDate=src.DueDate)	and					
					Not Exists(Select * From (Select CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	Country, SubCase, ActionType, BaseDate, ActionDue, DueDate) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase and 
							   dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.ActionDue=src.ActionDue and
							   dupes.DueDate=src.DueDate and dupes.MaxRowNo=src.RowNo)

        Insert Into tblTmkDueDate(ActId,ActionDue,DueDate,Indicator,DateTaken,Remarks,AttorneyID,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select Distinct ad.ActId,src.ActionDue, src.DueDate,src.Indicator, src.DateTaken, src.Remarks, ddAtty.AttorneyId,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate           
        From #tmpDataImportList src 
	    Inner Join tblTmkActionDue ad on ad.CaseNumber=src.CaseNumber and ad.Country=src.Country and ad.Subcase=src.Subcase and ad.ActionType=src.ActionType and ad.BaseDate=src.BaseDate
		Left Join tblAttorney ddAtty on ddAtty.Attorney=src.DueDateAttorney

		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	    Commit Tran
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

   

End

GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Trademark]    Script Date: 2/14/2024 3:27:13 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Trademark]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Trademark]    Script Date: 2/14/2024 3:27:23 PM ******/
DROP TYPE [dbo].[TVP_DataImport_Trademark]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Trademark]    Script Date: 2/14/2024 3:27:23 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_Trademark] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NOT NULL,
	[TrademarkName] [nvarchar](100) NOT NULL,
	[MarkType] [nvarchar](25) NULL,
	[TrademarkStatus] [nvarchar](20) NOT NULL,
	[TrademarkStatusDate] [datetime2](7) NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[ClientCode] [nvarchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientReferenceNo] [nvarchar](20) NULL,
	[AgentCode] [nvarchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[OwnerCode] [nvarchar](10) NULL,
	[OwnerName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[IntentToUse] [bit] NULL,
	[AllowanceDate] [datetime2](7) NULL,
	[PriorityDate] [datetime2](7) NULL,
	[PriorityNumber] [varchar](20) NULL,
	[PriorityCountry] [varchar](5) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[RegistrationNumber] [nvarchar](20) NULL,
	[RegistrationDate] [datetime2](7) NULL,
	[LastRenewalDate] [datetime2](7) NULL,
	[NextRenewalDate] [datetime2](7) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[Classes] [nvarchar](max) NULL,
	[Remarks] [nvarchar](max) NULL,
	[Keywords] [nvarchar](max) NULL,
	[AssignmentHistory] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[MatterNumber] [nvarchar](14) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[ActionType] [nvarchar](60) NULL,
	[ActionDue] [nvarchar](60) NULL,
	[ActionBaseDate] [datetime2](7) NULL,
	[ActionDueDate] [datetime2](7) NULL,
	[ActionIndicator] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Trademark]    Script Date: 2/14/2024 3:27:13 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[procDataImport_Trademark] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_Trademark readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_Trademark 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @GenCountryLaw bit
   Declare @DueDateCutOff datetime
   Declare @ActiveOnly bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int
   Declare @TmkRowCount int

   Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end
	   Set @GenCountryLaw=case when JSON_VALUE(@Options,'$.GenCountryLaw')= 'true' then 1 else 0 end
	   Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
	   Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

       --update entity codes if only name is specified
       Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''
	   Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''
   	   Update tmp  Set tmp.OwnerCode=ow.Owner From #tmpDataImportList tmp Inner Join tblOwner ow on tmp.OwnerName=ow.OwnerName Where tmp.OwnerCode is null or tmp.OwnerCode=''
	   Update tmp  Set tmp.Attorney1Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney1Name=atty.AttorneyName Where tmp.Attorney1Code is null or tmp.Attorney1Code=''
   	   Update tmp  Set tmp.Attorney2Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney2Name=atty.AttorneyName Where tmp.Attorney2Code is null or tmp.Attorney2Code=''
	   Update tmp  Set tmp.Attorney3Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney3Name=atty.AttorneyName Where tmp.Attorney3Code is null or tmp.Attorney3Code=''
	   Update tmp  Set tmp.Attorney4Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney4Name=atty.AttorneyName Where tmp.Attorney4Code is null or tmp.Attorney4Code=''
	   Update tmp  Set tmp.Attorney5Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney5Name=atty.AttorneyName Where tmp.Attorney5Code is null or tmp.Attorney5Code=''
	   Update tmp  Set tmp.MarkType=null From #tmpDataImportList tmp Where tmp.MarkType=''

	   /* Validation  */

	   If Exists(Select 1 From tblCPiSystems Where SystemType='T' and IsRespOfficeOn=1) 
	   Begin
	       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
           Select @ImportId,2, 'Resp Office is not on file',RowNo+1 From #tmpDataImportList
          Where RespOffice is null or  RespOffice 
		   Not In(
		   Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Trademark' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99)  and username like @CreatedBy + '%')
		   Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username like @CreatedBy + '%')
		   )
	   End

	   --A. Data imported is up to action level (can be mixed with trademark level only)
	   --1. If actiontype has value, basedate and indicator are required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action BaseDate or Indicator is empty',RowNo+1 From #tmpDataImportList
			Where ActionType is not null and ActionType <> '' And (ActionBaseDate is null or ActionIndicator is null)

		--2. If basedate, duedate, or  indicator is not empty, action type is required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Type is empty',RowNo+1 From #tmpDataImportList
			Where (ActionType is null or ActionType = '') And (ActionBaseDate is not null or ActionDueDate is not null or ActionIndicator is not null)

		--3. If indicator is not empty, make sure that it's on file
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList
			Where ActionIndicator is not null and ActionIndicator <> '' and not Exists(Select 1 From tblTmkIndicator where Indicator=ActionIndicator)

	   --B. Trademark Level
	   --1. validate country, casetype, and trademarkstatus
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Country is not on file: %s',list.Country),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCountry ctry Where ctry.Country=list.Country)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Priority Country is not on file: %s',list.PriorityCountry),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCountry ctry Where ctry.Country=list.PriorityCountry)
	   and list.PriorityCountry is not null and list.PriorityCountry <> ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCaseType cType Where cType.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Country and Case Type is not valid: %s, %s',list.Country, list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCountryLaw cLaw Where cLaw.Country=list.Country and cLaw.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Trademark Status is not on file: %s',list.TrademarkStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademarkStatus st Where st.TrademarkStatus=list.TrademarkStatus)

	   
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Mark Type is not on file: %s',list.MarkType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkMarkType st Where st.MarkType=list.MarkType) And list.MarkType is not null

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (ClientCode is null or ClientCode='') and ClientName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (AgentCode is null or AgentCode='') and AgentName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'OwnerCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (OwnerCode is null or OwnerCode='') and OwnerName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney1Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney1Code is null or Attorney1Code='') and Attorney1Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney2Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney2Code is null or Attorney2Code='') and Attorney2Name > ''

   	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney3Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney3Code is null or Attorney3Code='') and Attorney3Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney4Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney4Code is null or Attorney4Code='') and Attorney4Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney5Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney5Code is null or Attorney5Code='') and Attorney5Name > ''

	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	   End		  

	     -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblClient cl on cl.Client=list.ClientCode
			   Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblAgent ag on ag.Agent=list.AgentCode
			   Where list.AgentCode is null or ag.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblOwner ow on ow.[Owner]=list.OwnerCode
			   Where list.OwnerCode is null or ow.OwnerID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Attorney 1, 2, 3, 4, or 5 must be specified',list.RowNo+1 From #tmpDataImportList list
			   Where Attorney1Code is null and Attorney2Code is null and Attorney3Code is null and Attorney4Code is null and Attorney5Code is null

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney1Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney2Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney3Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney4Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney5Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))
		   End
		   
		   If Exists(Select 1 From @tmpError)
	       Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End

		--C. Validate assignment history length and data type
		Declare  @AssignmentHistory Table(
			CaseNumber nvarchar(25) Not Null,
			Country varchar(5) Not Null,
			SubCase nvarchar(8) Not Null,
			AssignmentFrom nvarchar(50)  Null,
			AssignmentTo nvarchar(50)  Null,
			AssignmentDate datetime2(7)  Null,
			Reel varchar(8) NULL,
			Frame varchar(8) NULL,
			AssignmentStatus nvarchar(20) NULL,
			RowNo int
		)
	
	    Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment From, To, Reel, and Frame have a max length limit of 50, 50, 8, and 8 respectively: %s~%s~%s~%s',AsgmtFrom,AsgmtTo,Reel,Frame), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src) as list 
		Where len(trim(AsgmtFrom)) > 50 or len(trim(AsgmtTo)) > 50 or len(trim(Reel)) > 8 or len(trim(Frame)) > 8
	   
	    Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Date is not valid: %s',AsgmtDate), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src) as list 
		Where AsgmtDate is not null and AsgmtDate <> '' and isdate(AsgmtDate)=0

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select Distinct @ImportId,2, 
			FormatMessage('Duplicate Assignment entry on (%s, %s, %s): %s',
			list.CaseNumber,list.Country,list.SubCase_,Assignment),listRowNo+1 
			From
				(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo,  
					Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum 
					From  #tmpDataImportList Where AssignmentHistory is not null) list
				Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Where list.RowNum=1  
			Group By CaseNumber,Country,SubCase_,Assignment,listRowNo
			Having count(*) > 1

	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 2',12,1)
			 Return
	    End		      

		Insert Into @AssignmentHistory(CaseNumber,Country,SubCase,RowNo, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame)		   
		Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase,listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo,  Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src 
		Update @AssignmentHistory Set AssignmentFrom = LTrim(AssignmentFrom), AssignmentTo=LTrim(AssignmentTo),AssignmentStatus=LTrim(AssignmentStatus),Reel=LTrim(Reel),Frame=LTrim(Frame)

        --clean up blank record
		Delete From @AssignmentHistory Where isnull(AssignmentFrom,'')='' and isnull(AssignmentTo,'')='' and AssignmentDate is null and reel is null and frame is null and assignmentstatus is null

	    Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Status is not on file: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentStatus is not null
        and Not Exists(Select 1 From tblTmkAssignmentStatus st Where st.AssignmentStatus=list.AssignmentStatus)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment From is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentFrom is  null
        
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment To is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentTo is  null

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Date is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentDate is  null	

	    --D. Validate classes/goods
		Declare  @Goods Table(
			CaseNumber nvarchar(25) Not Null,
			Country varchar(5) Not Null,
			SubCase nvarchar(8) Not Null,
			Class varchar(3)  Null,
			ClassType varchar(40)  Null,
			FirstUseDate datetime2(7)  Null,
			FirstUseInCommerceDate datetime2(7)  Null,
			Goods nvarchar(max),
			ClassId int,
			RowNo int
		)

        Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Goods Class and ClassType have a max length limit of 3 and 40 respectively: %s~%s',Class,ClassType), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, Class,ClassType,Goods From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS Class,[2] AS ClassType,[3] AS Goods From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.ClassGoods,ClassesFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.ClassGoods Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,Classes, RowNo as listRowNo,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Classes Order By RowNo) as RowNum From  #tmpDataImportList Where Classes is not null) list
			Cross apply (Select Value as ClassGoods FROM STRING_SPLIT(list.Classes, '`')) list2
			Cross apply (Select Value as ClassesFldValue FROM STRING_SPLIT(ClassGoods, '~')) list3
			Where list.RowNum=1 
		) Cls Pivot(
			MAX(ClassesFldValue)
			FOR rn IN([1],[2],[3],[4],[5])  
		) as pvt) src) as list 
		Where len(trim(Class)) > 3 or len(trim(ClassType)) > 40 

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('First Use Date or First Use In Commerce Date is not valid: %s~%s',FirstUseDate,FirstUseInCommerceDate), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, Class,ClassType,Goods,FirstUseDate,FirstUseInCommerceDate From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS Class,[2] AS ClassType,[3] AS Goods,[4] as FirstUseDate, [5] as FirstUseInCommerceDate From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.ClassGoods,ClassesFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.ClassGoods Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,Classes, RowNo as listRowNo,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Classes Order By RowNo) as RowNum From  #tmpDataImportList Where Classes is not null) list
			Cross apply (Select Value as ClassGoods FROM STRING_SPLIT(list.Classes, '`')) list2
			Cross apply (Select Value as ClassesFldValue FROM STRING_SPLIT(ClassGoods, '~')) list3
			Where list.RowNum=1 
		) Cls Pivot(
			MAX(ClassesFldValue)
			FOR rn IN([1],[2],[3],[4],[5])  
		) as pvt) src) as list 
		Where (FirstUseDate is not null and FirstUseDate <> '' and isdate(FirstUseDate)=0) or 
		      (FirstUseInCommerceDate is not null and FirstUseInCommerceDate <> '' and isdate(FirstUseInCommerceDate)=0)

	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			  RaisError('Validation issues: 3',12,1)
			 Return
	    End		     

        Insert Into @Goods(CaseNumber,Country,SubCase,RowNo, Class,ClassType,Goods,FirstUseDate,FirstUseInCommerceDate)		   
		Select CaseNumber,Country,SubCase, listRowNo,trim(Class),Case when isnull(ClassType,'')='' then 'Int.' else ClassType end,Goods,Case when FirstUseDate = '' then null else FirstUseDate end,
		       Case when FirstUseInCommerceDate = '' then null else FirstUseInCommerceDate end From 
		(Select CaseNumber,Country,SubCase, listRowNo,[1] AS Class,[2] AS ClassType,[3] AS Goods,[4] as FirstUseDate, [5] as FirstUseInCommerceDate From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.ClassGoods,ClassesFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.ClassGoods Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,Classes,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Classes Order By RowNo) as RowNum From  #tmpDataImportList Where Classes is not null) list
			Cross apply (Select Value as ClassGoods FROM STRING_SPLIT(list.Classes, '`')) list2
			Cross apply (Select Value as ClassesFldValue FROM STRING_SPLIT(ClassGoods, '~')) list3
			Where list.RowNum=1 
		) Cls Pivot(
			MAX(ClassesFldValue)
			FOR rn IN([1],[2],[3],[4],[5])  
		) as pvt) src
		Update @Goods Set Class = LTrim(Class), ClassType=LTrim(ClassType),Goods=LTrim(Goods)

		Delete from @Goods Where isnull(class,'')='' and isnull(classtype,'')='' and isnull(goods,'')=''

		Update goods Set goods.ClassId=sg.ClassId From @Goods goods Inner Join tblTmkStandardGood sg On sg.Class=goods.Class and sg.ClassType=goods.ClassType

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Class/ClassType is not on file: %s, %s',list.Class,list.ClassType),RowNo+1 From @Goods list
        Where Not Exists(Select 1 From tblTmkStandardGood sg Where sg.Class=list.Class and sg.ClassType=list.ClassType)

		-- check goods duplicates
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select Distinct @ImportId,2, FormatMessage('Duplicate Class-ClassType entry on (%s, %s, %s): %s, %s',list.CaseNumber,list.Country,list.SubCase,list.Class,list.ClassType),RowNo+1 
		From @Goods list
		Group By CaseNumber,Country,SubCase,Class,ClassType,RowNo Having Count(*) > 1

		--keyword length
  	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
       Select Distinct @ImportId,2, FormatMessage('Keyword has a max length limit of 50: %s',Keyword), listRowNo+1 From 
	   (Select listKwds.Keyword,listRowNo From
	       (Select Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and len(keyword) > 50) keywords 

	   -- check keyword duplicates
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select Distinct @ImportId,2, FormatMessage('Duplicate keyword entry on (%s, %s, %s): %s',kwDupes.CaseNumber,kwDupes.Country,kwDupes.SubCase_,kwDupes.Keyword),kwDupes.listRowNo+1 
		From (Select CaseNumber, Country, SubCase_,listKwds.Keyword, listRowNo, Count(*) as kwDupeCount 
				From
					(Select CaseNumber, Country, SubCase_,Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum 
						From #tmpDataImportList Where Keywords is not null) list
					Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
				Where list.RowNum=1 And Keyword is not null and Keyword <> ''
				Group By CaseNumber, Country, SubCase_,Keyword, listRowNo
				Having Count(*) > 1) As kwDupes


	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
		     RaisError('Validation issues: 4',12,1)
			 Return
	   End   
	   
       -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, Count(*) as DupeCount Into #tmpDataImportActionDupes From #tmpDataImportList 
			 Group By CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ActionType, tmp.ActionDue, tmp.ActionBaseDate, tmp.ActionDueDate, list.RowNo Into #dupes From #tmpDataImportActionDupes tmp Inner Join #tmpDataImportList list 
		  On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase_=list.SubCase_ and isnull(tmp.ActionType,'')=isnull(list.ActionType,'') and isnull(tmp.ActionBaseDate,'1/1/1900')=isnull(list.ActionBaseDate,'1/1/1900')
		  and isnull(tmp.ActionDue,'')=isnull(list.ActionDue,'') and isnull(tmp.ActionDueDate,'1/1/1900')=isnull(list.ActionDueDate,'1/1/1900')

	   If (@IgnoreDupes=0) 
	   Begin
	  
		  If Exists(Select 1 From #tmpDataImportActionDupes) 
		  Begin
			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,ActionType, ActionDue, 
					 Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end), dupes.RowNo+1 
			  From  (Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, RowNo From #dupes dupe Where Not Exists(Select 1 From
					   (Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate) noDupe
					   Where dupe.CaseNumber=noDupe.CaseNumber and dupe.Country=noDupe.Country and dupe.SubCase_=noDupe.SubCase_ and dupe.ActionType=noDupe.ActionType 
					   and dupe.ActionBaseDate=noDupe.ActionBaseDate and dupe.RowNo=noDupe.MinRowNo)) dupes
		  End

		   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,ActionType, ActionDue,
                    Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end),RowNo+1 From #tmpDataImportList list
              Where Exists(Select 1 From (Select tmk.CaseNumber,tmk.Country, tmk.SubCase,ad.ActionType, ad.BaseDate, dd.ActionDue, dd.DueDate  From tblTmkTrademark tmk
					 Inner Join tblTmkActionDue ad On tmk.TmkId=ad.TmkId Inner Join tblTmkDueDate dd on dd.ActId=ad.ActId) existing Where existing.CaseNumber=list.CaseNumber and existing.Country=list.Country
					 And existing.SubCase=list.SubCase_ And existing.ActionType=list.ActionType and existing.BaseDate=list.ActionBaseDate 
					 And existing.ActionDue=list.ActionDue and existing.DueDate=list.ActionDueDate)

		  If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
	     
	   End

       Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   -- auto add aux tables
	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)
	   
	    Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)
	   
	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

		Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

		Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

         Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)

	   Insert Into tblOwner([Owner],OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select OwnerCode,OwnerName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	      From (Select OwnerCode, Min(OwnerName) as OwnerName From #tmpDataImportList  Group By  OwnerCode) entity            
			  Where isnull(OwnerCode,'') <> '' and isnull(OwnerName,'') <> '' And Not Exists(Select 1 From tblOwner Where [Owner]=OwnerCode)

  	   Insert Into tblOwner([Owner],OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct OwnerCode,OwnerCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(OwnerCode,'') <> '' and isnull(OwnerName,'') = '' And Not Exists(Select 1 From tblOwner Where [Owner]=OwnerCode)

       Declare @TmkIds as TVP_TmkActGen
       Insert Into dbo.tblTmkTrademark
           (CaseNumber,Country,SubCase,CaseType, TrademarkName, MarkType, TrademarkStatus,
		   Attorney1ID,Attorney2ID,Attorney3ID,Attorney4ID,Attorney5ID,
		   ClientId,ClientRef,AgentID,AgentRef,IntentToUse,AllowanceDate,PriCountry,PriNumber,PriDate,AppNumber,
		   FilDate,PubNumber,PubDate,RegNumber,RegDate,LastRenewalDate,NextRenewalDate,
		   Remarks,MatterNumber, RespOffice, OldCaseNumber, ParentAppNumber,ParentFilDate,TrademarkStatusDate,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.TmkId Into @TmkIds(TmkId)          
           Select tmk.CaseNumber,tmk.Country,tmk.SubCase_,tmk.CaseType,tmk.TrademarkName,tmk.MarkType,tmk.TrademarkStatus,
		   atty1.AttorneyId,atty2.AttorneyId,atty3.AttorneyId,atty4.AttorneyId,atty5.AttorneyId,
		   cl.ClientId,tmk.ClientReferenceNo,ag.AgentId,tmk.AgentReference, isnull(tmk.IntentToUse,0),tmk.AllowanceDate,tmk.PriorityCountry, tmk.PriorityNumber,tmk.PriorityDate, 
	       tmk.ApplicationNumber,tmk.FilingDate, tmk.PublicationNumber,tmk.PublicationDate,tmk.RegistrationNumber,tmk.RegistrationDate,
		   tmk.LastRenewalDate,tmk.NextRenewalDate,tmk.Remarks,tmk.MatterNumber, tmk.RespOffice, tmk.OldCaseNumber, 
		   tmk.ParentApplicationNumber,tmk.ParentFilingDate,tmk.TrademarkStatusDate,
		   @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From		   
		    (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) tmk
			Left Join tblAttorney atty1 on atty1.Attorney=tmk.Attorney1Code
		    Left Join tblAttorney atty2 on atty2.Attorney=tmk.Attorney2Code
		    Left Join tblAttorney atty3 on atty3.Attorney=tmk.Attorney3Code
			Left Join tblAttorney atty4 on atty4.Attorney=tmk.Attorney4Code
			Left Join tblAttorney atty5 on atty5.Attorney=tmk.Attorney5Code
			Left Join tblClient cl on cl.Client=tmk.ClientCode
		    Left Join tblAgent ag on ag.Agent=tmk.AgentCode
			Where tmk.RowNum=1 And Not Exists(Select 1 From tblTmkTrademark Where CaseNumber=tmk.CaseNumber and Country=tmk.Country and SubCase=tmk.SubCase_)
       
	   Set @TmkRowCount=@@RowCount

	   If @GenCountryLaw=1 
       Begin
	      If @ActiveOnly=1
		     Delete Ids From @TmkIds Ids Where Not 
			       Exists(Select 1 From tblTmkTrademark tmk Inner Join tblTmkTrademarkStatus st on st.TrademarkStatus=tmk.TrademarkStatus Where tmk.TmkId=Ids.TmkId and st.ActiveSwitch=1)

		  If Exists(Select 1 From @TmkIds)
		  Begin
		     Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'ScrAdd', @DueDateCutOff = @DueDateCutOff, @CreatedBy = @CreatedBy
			 Update tmk Set tmk.NextRenewalDate = ren.DueDate From tblTmkTrademark tmk Inner Join @TmkIds tmp on tmp.TmkId=tmk.TmkId
			 Inner Join(Select ad.TmkId, Min(DueDate) as DueDate From tbltmkDueDate dd Inner Join tblTmkActionDue ad on ad.ActId=dd.ActId 
			            Inner Join @TmkIds tmp on tmp.TmkId=ad.TmkId Where dd.Indicator='Ren/Due' Group By ad.TmkId) ren on ren.TmkId=tmk.TmkId
                Where tmk.NextRenewalDate is null
          End
	   End
	   
	   Declare @ActIds as TVP_RecId
	   Insert Into tblTmkActionDue
	       (TmkId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.ActId Into @ActIds          
		   Select tmk.TmkId, tmk.CaseNumber,tmk.Country,tmk.SubCase,actDue.ActionType,actDue.ActionBaseDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
			(Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionBaseDate Order By RowNo) as RowNum From #tmpDataImportList) actDue
			Inner Join tblTmkTrademark tmk on tmk.CaseNumber=actDue.CaseNumber and tmk.Country=actDue.Country and  tmk.SubCase=actDue.SubCase_
			Where actDue.ActionType is not null and actDue.ActionBaseDate is not null and  
			     actDue.RowNum=1 And Not Exists(Select 1 From tblTmkActionDue Where CaseNumber=actDue.CaseNumber and Country=actDue.Country and SubCase=actDue.SubCase_ 
			      And ActionType=actDue.ActionType and BaseDate=actDue.ActionBaseDate)
       Set @RowCount=@@RowCount

       Insert Into tblTmkDueDate
	       (ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
		   Select actDues.ActId,case when list.ActionDue > '' then list.ActionDue else actDues.ActionType end,list.ActionDueDate,list.ActionIndicator, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @ActIds ids Inner Join tblTmkActionDue actDues On actDues.ActId=ids.Id
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionDue,ActionBaseDate,ActionDueDate Order By RowNo) as RowNum From #tmpDataImportList) list
			On list.CaseNumber=actDues.CaseNumber and list.Country=actDues.Country and list.SubCase_=actDues.SubCase and 
			   list.ActionType=actDues.ActionType and list.ActionBaseDate=actDues.BaseDate
			Where list.RowNum=1 

       Insert Into tblTmkAssignmentHistory(TmkId,AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, CreatedBy,UpdatedBy,DateCreated,LastUpdate)		   
		Select tmk.TmkId, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @AssignmentHistory src
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=src.CaseNumber and tmk.Country=src.Country and  tmk.SubCase=src.SubCase
		Where Not Exists(Select 1 From tblTmkAssignmentHistory Where TmkId=tmk.TmkId and AssignmentFrom=src.AssignmentFrom and AssignmentTo=src.AssignmentTo 
			      And AssignmentDate=src.AssignmentDate and Reel=src.Reel and Frame=src.Frame)

	   Insert Into tblTmkOwner(TmkId,OwnerID,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select tmk.TmkID,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,Country,SubCase_,OwnerCode,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList Where OwnerCode is not null) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_ 
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkOwner Where TmkId=tmk.TmkId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblTmkOwner Where TmkId=tmk.TmkId and OwnerId=ow.OwnerId)   

	   Insert Into tblTmkKeyword(TmkId,Keyword,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select tmk.TmkId,listKwds.Keyword, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,Country,SubCase_,Keywords,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_ 
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
			--Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkKeyword Where invid=tmk.invId) currentMax           
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and Not Exists(Select 1 From tblTmkKeyword Where TmkId=tmk.TmkId and Keyword=listKwds.Keyword)   
				   
       Insert Into tblTmkTrademarkClass(TmkId,ClassId,Goods,FirstUseDate,FirstUseInCommerce,IsStandardGoods,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select tmk.TmkId, src.ClassId, isnull(src.Goods,sg.StandardGoods), FirstUseDate,FirstUseInCommerceDate,1, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Goods src
		     Inner Join tblTmkTrademark tmk on tmk.CaseNumber=src.CaseNumber and tmk.Country=src.Country and  tmk.SubCase=src.SubCase
			 Inner Join tblTmkStandardGood sg on sg.Class=src.Class and sg.ClassType=src.ClassType
		     Where Not Exists(Select 1 From tblTmkTrademarkClass Where TmkId=tmk.TmkId and ClassId=src.ClassId)

		--Update tblDataImportHistory Set NoOfRecordsImported=case when @RowCount > 0 then @RowCount else @TmkRowCount end,Status='Imported',Error='' Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@TmkRowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
	If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		  values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch
   
End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Trademark_ClientMatter]    Script Date: 2/14/2024 3:28:11 PM ******/
DROP PROCEDURE [dbo].[procDataImport_Trademark_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Trademark_ClientMatter]    Script Date: 2/14/2024 3:28:22 PM ******/
DROP TYPE [dbo].[TVP_DataImport_Trademark_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_Trademark_ClientMatter]    Script Date: 2/14/2024 3:28:22 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_Trademark_ClientMatter] AS TABLE(
	[ClientCode] [nvarchar](10) NOT NULL,
	[ClientName] [nvarchar](60) NULL,
	[MatterNumber] [nvarchar](14) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NOT NULL,
	[TrademarkName] [nvarchar](100) NOT NULL,
	[MarkType] [nvarchar](25) NULL,
	[TrademarkStatus] [nvarchar](20) NOT NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[ClientReferenceNo] [nvarchar](20) NULL,
	[AgentCode] [nvarchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[OwnerCode] [nvarchar](10) NULL,
	[OwnerName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[IntentToUse] [bit] NULL,
	[AllowanceDate] [datetime2](7) NULL,
	[PriorityDate] [datetime2](7) NULL,
	[PriorityNumber] [varchar](20) NULL,
	[PriorityCountry] [varchar](5) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[RegistrationNumber] [nvarchar](20) NULL,
	[RegistrationDate] [datetime2](7) NULL,
	[LastRenewalDate] [datetime2](7) NULL,
	[NextRenewalDate] [datetime2](7) NULL,
	[Classes] [nvarchar](max) NULL,
	[Remarks] [nvarchar](max) NULL,
	[Keywords] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[AssignmentHistory] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[ActionType] [nvarchar](60) NULL,
	[ActionDue] [nvarchar](60) NULL,
	[ActionBaseDate] [datetime2](7) NULL,
	[ActionDueDate] [datetime2](7) NULL,
	[ActionIndicator] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Trademark_ClientMatter]    Script Date: 2/14/2024 3:28:11 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create PROCEDURE [dbo].[procDataImport_Trademark_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_DataImport_Trademark_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_Trademark_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='TMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @Trademark as TVP_DataImport_Trademark
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataImport_Trademark') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @Trademark
   Exec(@Sql)

   exec procDataImport_Trademark 
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@Trademark

End
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_Agent]    Script Date: 2/14/2024 3:39:28 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Agent]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Agent]    Script Date: 2/14/2024 3:39:39 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Agent]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Agent]    Script Date: 2/14/2024 3:39:39 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Agent] AS TABLE(
	[AgentCode] [nvarchar](10) NOT NULL,
	[AgentName] [nvarchar](60) NOT NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[GenAllLetters] [int] NULL,
	[Greeting] [nvarchar](50) NULL,
	[Language] [nvarchar](10) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_Agent]    Script Date: 2/14/2024 3:39:28 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE   PROCEDURE [dbo].[procDataUpdate_Agent] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_Agent readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataUpdate_Agent 
   Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @ImportDate datetime
   
	Set @ImportDate=getdate()
	Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end

	Begin Try
		-- Entity filter
		If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=2)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,2, 'You are not allowed to update agent records',0 
			RaisError('Permission issue',12,1)
			return
		End

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		-- log duplicate entries
		Select AgentCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By AgentCode Having Count(*) > 1
		Select tmp.AgentCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.AgentCode=list.AgentCode

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data			
		Declare @AgentLabel varchar(100) = 'Agent'
		Select @AgentLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelAgent'
	  
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate %s Code: %s',@AgentLabel,dupes.AgentCode),dupes.MaxRowNo+1 From  
				(Select AgentCode,Max(RowNo) as MaxRowNo From #dupes group by AgentCode) dupes
			
			RaisError('Duplicate Entry',12,1)
			return
		End	

		If (@IgnoreOrphans=0) 
		Begin		 
			Declare @WithError bit
			If Exists(Select 1 From @List list Where Not Exists(Select 1 From tblAgent cl Where cl.Agent=list.AgentCode))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('%s Code doesn''t exists in the database: %s',@AgentLabel,dupes.AgentCode),dupes.RowNo+1 From 
				(Select AgentCode, RowNo From #tmpDataImportList list Where Not Exists(Select 1 From tblAgent cl Where cl.Agent=list.AgentCode)) dupes
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran

		Update dtn
		Set 
			dtn.AgentName = ISNULL(src.AgentName, dtn.AgentName),	
			dtn.Address1 = ISNULL(src.Address1, dtn.Address1), dtn.Address2 = ISNULL(src.Address2, dtn.Address2),
			dtn.Address3 = ISNULL(src.Address3, dtn.Address3), dtn.Address4 = ISNULL(src.Address4, dtn.Address4),
			dtn.City = ISNULL(src.City, dtn.City), dtn.Country = ISNULL(src.Country, dtn.Country), dtn.[State] = ISNULL(src.[State], dtn.[State]),
			dtn.ZipCode = ISNULL(src.ZipCode, dtn.ZipCode), dtn.EMail = ISNULL(src.EMail, dtn.EMail), 
			dtn.FaxNumber = ISNULL(src.FaxNumber, dtn.FaxNumber), dtn.GenAllLetters = ISNULL(src.GenAllLetters, dtn.GenAllLetters), 
			dtn.[Language] = ISNULL(src.[Language], dtn.[Language]), dtn.Greeting = ISNULL(src.Greeting, dtn.Greeting), 
			dtn.MobileNumber = ISNULL(src.MobileNumber, dtn.MobileNumber), 
			dtn.POAddress1 = ISNULL(src.POAddress1, dtn.POAddress1), dtn.POAddress2 = ISNULL(src.POAddress2, dtn.POAddress2),
			dtn.POAddress3 = ISNULL(src.POAddress3, dtn.POAddress3), dtn.POAddress4 = ISNULL(src.POAddress4, dtn.POAddress4), 
			dtn.POCity = ISNULL(src.POCity, dtn.POCity), dtn.POCountry = ISNULL(src.POCountry, dtn.POCountry), 
			dtn.POState = ISNULL(src.POState, dtn.POState), dtn.POZipCode = ISNULL(src.POZipCode, dtn.POZipCode), 
			dtn.PhoneNumber = ISNULL(src.PhoneNumber, dtn.PhoneNumber), dtn.Remarks = ISNULL(dtn.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''), 
			dtn.WebSite = ISNULL(src.WebSite, dtn.WebSite), dtn.UpdatedBy = @CreatedBy,	dtn.LastUpdate = @ImportDate
		From tblAgent dtn
		Inner Join #tmpDataImportList src on dtn.Agent = src.AgentCode
				Where --Exists(Select 1 From tblAgent dtn Where dtn.Agent=src.AgentCode) And 
					Not Exists(Select * From (Select AgentCode,Max(RowNo) as MaxRowNo From #dupes group by AgentCode) dupes 
								Where dupes.AgentCode=src.AgentCode and dupes.MaxRowNo=src.RowNo) 
		
		Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit tran
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch 
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_Client]    Script Date: 2/14/2024 3:40:20 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Client]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Client]    Script Date: 2/14/2024 3:40:27 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Client]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Client]    Script Date: 2/14/2024 3:40:27 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Client] AS TABLE(
	[ClientCode] [nvarchar](10) NOT NULL,
	[ClientName] [nvarchar](60) NOT NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[GenAllLetters] [int] NULL,
	[Language] [nvarchar](10) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[TaxSchedule] [nvarchar](3) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_Client]    Script Date: 2/14/2024 3:40:20 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE   PROCEDURE [dbo].[procDataUpdate_Client] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_Client readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataUpdate_Client 
   Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @ImportDate datetime
   
	Set @ImportDate=getdate()
	Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end

	Begin Try
		-- Entity filter
		If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=1)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,2, 'You are not allowed to update client records',0 
			RaisError('Permission issue',12,1)
			return
		End

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		-- log duplicate entries
		Select ClientCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By ClientCode Having Count(*) > 1
		Select tmp.ClientCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.ClientCode=list.ClientCode

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data		
		Declare @ClientLabel varchar(100) = 'Client'
		Select @ClientLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelClient'
	  
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate %s Code: %s',@ClientLabel,dupes.ClientCode),dupes.MaxRowNo+1 From  
				(Select ClientCode,Max(RowNo) as MaxRowNo From #dupes group by ClientCode) dupes
			
			RaisError('Duplicate Entry',12,1)
			return
		End

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit	
			If Exists(Select 1 From @List list Where Not Exists(Select 1 From tblClient cl Where cl.Client=list.ClientCode))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('%s Code doesn''t exist in the database: %s',@ClientLabel,ghosts.ClientCode),ghosts.RowNo+1 From 
				(Select ClientCode, RowNo From #tmpDataImportList list Where Not Exists(Select 1 From tblClient cl Where cl.Client=list.ClientCode)) ghosts
				Set @WithError=1
			End	 

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran
			Update dtn
			Set 
				dtn.ClientName = ISNULL(src.ClientName, dtn.ClientName),
				dtn.Address1 = ISNULL(src.Address1, dtn.Address1), dtn.Address2 = ISNULL(src.Address2, dtn.Address2),
				dtn.Address3 = ISNULL(src.Address3, dtn.Address3), dtn.Address4 = ISNULL(src.Address4, dtn.Address4),
				dtn.City = ISNULL(src.City, dtn.City), dtn.Country = ISNULL(src.Country, dtn.Country), 
				dtn.[State] = ISNULL(src.[State], dtn.[State]), dtn.ZipCode = ISNULL(src.ZipCode, dtn.ZipCode), 
				dtn.EMail = ISNULL(src.EMail, dtn.EMail), dtn.FaxNumber = ISNULL(src.FaxNumber, dtn.FaxNumber), 
				dtn.GenAllLetters = ISNULL(src.GenAllLetters, dtn.GenAllLetters), dtn.[Language] = ISNULL(src.[Language], dtn.[Language]),
				dtn.MobileNumber = ISNULL(src.MobileNumber, dtn.MobileNumber), 
				dtn.POAddress1 = ISNULL(src.POAddress1, dtn.POAddress1), dtn.POAddress2 = ISNULL(src.POAddress2, dtn.POAddress2),
				dtn.POAddress3 = ISNULL(src.POAddress3, dtn.POAddress3), dtn.POAddress4 = ISNULL(src.POAddress4, dtn.POAddress4), 
				dtn.POCity = ISNULL(src.POCity, dtn.POCity), dtn.POCountry = ISNULL(src.POCountry, dtn.POCountry),
				dtn.POState = ISNULL(src.POState, dtn.POState), dtn.POZipCode = ISNULL(src.POZipCode, dtn.POZipCode), 
				dtn.PhoneNumber = ISNULL(src.PhoneNumber, dtn.PhoneNumber), 
				dtn.Remarks = ISNULL(dtn.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''), 
				dtn.TaxSchedule = ISNULL(src.TaxSchedule, dtn.TaxSchedule), dtn.WebSite = ISNULL(src.WebSite, dtn.WebSite),
				dtn.UpdatedBy = @CreatedBy,	dtn.LastUpdate = @ImportDate
			From tblClient dtn
			Inner Join #tmpDataImportList src on dtn.Client = src.ClientCode
				Where --Exists(Select 1 From tblClient dtn Where dtn.Client=src.ClientCode) And 
					Not Exists(Select * From (Select ClientCode,Max(RowNo) as MaxRowNo From #dupes group by ClientCode) dupes 
								Where dupes.ClientCode=src.ClientCode and dupes.MaxRowNo=src.RowNo) 
        
			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit Tran
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch  
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_CountryApp]    Script Date: 2/14/2024 3:41:05 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_CountryApp]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_CountryApp]    Script Date: 2/14/2024 3:41:12 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_CountryApp]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_CountryApp]    Script Date: 2/14/2024 3:41:12 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_CountryApp] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[ApplicationStatus] [nvarchar](15) NULL,
	[ApplicationStatusDate] [datetime2](7) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[ParentFilingCountry] [varchar](5) NULL,
	[ParentPatentNumber] [nvarchar](20) NULL,
	[ParentIssueDate] [datetime2](7) NULL,
	[PCTNumber] [nvarchar](20) NULL,
	[PCTDate] [datetime2](7) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[ConfirmationNumber] [nvarchar](6) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[PatentNumber] [nvarchar](20) NULL,
	[IssueDate] [datetime2](7) NULL,
	[ExpirationDate] [datetime2](7) NULL,
	[PatentTermAdjustment] [smallint] NULL,
	[TaxSchedule] [nvarchar](3) NULL,
	[ApplicationTitle] [nvarchar](255) NULL,
	[AppClientReference] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[OtherReferenceNumber] [varchar](25) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_CountryApp]    Script Date: 2/14/2024 3:41:05 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[procDataUpdate_CountryApp] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_CountryApp readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_CountryApp 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @GenCountryLaw bit
	Declare @DueDateCutOff datetime
	Declare @ActiveOnly bit
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @RowCount int
	Declare @CtryAppRowCount int

	Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

	Begin Try

		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @GenCountryLaw=case when JSON_VALUE(@Options,'$.GenCountryLaw')= 'true' then 1 else 0 end
		Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
		Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

		--update entity codes if only name is specified       
		Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''
   	      
		/* Validations  */
		If Exists(Select 1 From tblCPiSystems Where SystemType='P' and IsRespOfficeOn=1) 
		Begin
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,2, 'Resp. Office is not on file',RowNo+1 From #tmpDataImportList
			Where RespOffice is null or  RespOffice 
			Not In(
			Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Patent' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99) and username like @CreatedBy + '%')
			Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username  like @CreatedBy + '%')
			)
		End
				
	   --Country App Level
		--1. validate country, casetype, and applicationstatus
		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, FormatMessage('Country is not on file: %s',list.Country),list.RowNo+1 From #tmpDataImportList list 
		--Where Not Exists(Select 1 From tblPatCountry ctry Where ctry.Country=list.Country)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.CaseType)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, FormatMessage('Country and Case Type is not valid: %s, %s',list.Country, list.CaseType),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblPatCountryLaw cLaw Where cLaw.Country=list.Country and cLaw.CaseType=list.CaseType)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, FormatMessage('Application Status is not on file: %s',list.ApplicationStatus),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblPatApplicationStatus st Where st.ApplicationStatus=list.ApplicationStatus)
				
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (AgentCode is null or AgentCode='') and AgentName > ''
			   
		If Exists(Select 1 From @tmpError)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			RaisError('Validation issues: 1',12,1)
			Return
		End		     

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin

			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Inner Join tblPatInvention inv on app.InvId = inv.InvId				
				Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
	    
			Else If @EntityFilterType=2
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Where app.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
		
			Else If @EntityFilterType=3
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Where not Exists(Select 1 From tblPatOwnerApp oa Where oa.AppID=app.AppId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
			End			   
           
			Else If @EntityFilterType=4
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Inner Join tblPatInvention inv on app.InvId=inv.InvId
				Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Inner Join tblPatInvention inv on app.InvId=inv.InvId
				Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Inner Join tblPatInvention inv on app.InvId=inv.InvId
				Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Inner Join tblPatInvention inv on app.InvId=inv.InvId
				Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication app on list.CaseNumber = app.CaseNumber and app.Country = list.Country and app.SubCase = list.SubCase
				Inner Join tblPatInvention inv on app.InvId=inv.InvId
				Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End

			Else If @EntityFilterType=5
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You are not allowed to update records',0 
			End

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter  issues',12,1)
				Return
			End	
		End
				
		-- log duplicate entries
		Select CaseNumber,Country,SubCase_, Count(*) as DupeCount 
		Into #tmpDataImportDupes 
		From #tmpDataImportList Group By CaseNumber,Country,SubCase_ Having Count(*) > 1 

		Select tmp.CaseNumber,tmp.Country,tmp.SubCase_, list.RowNo Into #dupes
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase_=list.SubCase_

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s',CaseNumber,Country,SubCase_), dupes.RowNo+1 
			From  (Select CaseNumber,Country,SubCase_, RowNo From #dupes dupe Where Not Exists(Select 1 From
					(Select CaseNumber,Country,SubCase_, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,Country,SubCase_) noDupe
					Where dupe.CaseNumber=noDupe.CaseNumber and dupe.Country=noDupe.Country and dupe.SubCase_=noDupe.SubCase_ and dupe.RowNo=noDupe.MinRowNo)) dupes

			RaisError('Duplicate Entry',12,1)
			Return
		End

		If (@IgnoreOrphans=0) 
		Begin  
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Entry doesn''t exist: %s, %s %s',CaseNumber,Country,SubCase_),RowNo+1 From #tmpDataImportList list
			Where Not Exists(Select 1 From (Select ca.CaseNumber,ca.Country, ca.SubCase  From tblPatCountryApplication ca) existing 
							Where existing.CaseNumber=list.CaseNumber and existing.Country=list.Country And existing.SubCase=list.SubCase_ )

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,[RowNo] From @tmpError
				RaisError('Entry doesn''t exist',12,1)
				Return
			End	     
		End
	   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
		Begin Tran

			-- auto add aux tables	   
			Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
					Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
			Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
					Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
			  
			-- country application
			Declare @AppIds as TVP_RecId			    
			Update ca
			Set 
				ca.CaseType = ISNULL(src.CaseType, ca.CaseType),
				ca.AgentID = ISNULL(ag.AgentID, ca.AgentID),
				ca.AgentRef = ISNULL(src.AgentReference, ca.AgentRef),
				ca.ApplicationStatus = ISNULL(src.ApplicationStatus, ca.ApplicationStatus),
				ca.ApplicationStatusDate = ISNULL(src.ApplicationStatusDate, ca.ApplicationStatusDate),
				ca.ParentAppNumber = ISNULL(src.ParentApplicationNumber, ca.ParentAppNumber),
				ca.ParentFilDate = ISNULL(src.ParentFilingDate, ca.ParentFilDate),
				ca.ParentFilCountry = ISNULL(src.ParentFilingCountry, ca.ParentFilCountry),
				ca.ParentPatNumber = ISNULL(src.ParentPatentNumber, ca.ParentPatNumber),
				ca.ParentIssDate = ISNULL(src.ParentIssueDate, ca.ParentIssDate),
				ca.PCTNumber = ISNULL(src.PCTNumber, ca.PCTNumber),
				ca.PCTDate = ISNULL(src.PCTDate, ca.PCTDate),
				ca.AppNumber = ISNULL(src.ApplicationNumber, ca.AppNumber),
				ca.FilDate = ISNULL(src.FilingDate, ca.FilDate),
				ca.ConfirmationNumber = ISNULL(src.ConfirmationNumber, ca.ConfirmationNumber),
				ca.PubNumber = ISNULL(src.PublicationNumber, ca.PubNumber),
				ca.PubDate = ISNULL(src.PublicationDate, ca.PubDate),
				ca.PatNumber = ISNULL(src.PatentNumber, ca.PatNumber),
				ca.IssDate = ISNULL(src.IssueDate, ca.IssDate),
				ca.ExpDate = ISNULL(src.ExpirationDate, ca.ExpDate),
				ca.PatentTermAdj = ISNULL(src.PatentTermAdjustment, ca.PatentTermAdj),
				ca.TaxSchedule = ISNULL(src.TaxSchedule, ca.TaxSchedule), 
				ca.AppTitle = ISNULL(src.ApplicationTitle, ca.AppTitle),
				ca.AppClientRef = ISNULL(src.AppClientReference, ca.AppClientRef),
				ca.Remarks = ISNULL(ca.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''),										
				ca.OldCaseNumber = ISNULL(src.OldCaseNumber, ca.OldCaseNumber),	
				ca.RespOffice = ISNULL(src.RespOffice, ca.RespOffice),
				ca.OtherReferenceNumber = ISNULL(src.OtherReferenceNumber, ca.OtherReferenceNumber),
				ca.UpdatedBy = @CreatedBy, ca.LastUpdate = @ImportDate
			Output inserted.AppId Into @AppIds
			From tblPatCountryApplication ca
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) src
				On src.CaseNumber = ca.CaseNumber and src.Country = ca.Country and src.SubCase_ = ca.SubCase
			Left Join tblAgent ag on ag.Agent=src.AgentCode
			Where src.RowNum=1 
			--And Exists(Select 1 From tblPatCountryApplication Where CaseNumber=ca.CaseNumber and Country=ca.Country and SubCase=ca.SubCase_)
       
			Set @CtryAppRowCount=@@RowCount		
    
			If @GenCountryLaw=1 
			Begin

				If @ActiveOnly=1
					Delete Ids From @AppIds Ids Where Not 
						Exists(Select 1 From tblPatCountryApplication ca Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus Where ca.AppId=Ids.Id and st.ActiveSwitch=1)

				If Exists(Select 1 From @AppIds)
				Begin
					Declare	@IsChgFilDate as bit=1, 
							@IsChgPubDate as bit=1, 
							@IsChgIssDate as bit=1,
							@IsChgParentFilDate as bit =1, 
							@IsChgParentIssDate as bit =1, 
							@IsChgPCTDate as bit =1, 
							@IsChgPriorityDate as bit=1
		
					exec procPatCL_CalcActions @AppIds=@AppIds,
							@IsChgCaseType=0, @IsChgFilDate=@IsChgFilDate, @IsChgPubDate=@IsChgPubDate, @IsChgIssDate=@IsChgIssDate,
							@IsChgParentFilDate=@IsChgParentFilDate, @IsChgParentIssDate=@IsChgParentIssDate, @IsChgPCTDate=@IsChgPCTDate, @IsChgPriorityDate=@IsChgPriorityDate,
							@DueDateCutOff = @DueDateCutOff,  @UpdatedBy = @CreatedBy
				End
			End
	   
			Update tblDataImportHistory Set NoOfRecordsImported=@CtryAppRowCount,Status='Updated',Error='' Where ImportId=@ImportId

		Commit Tran
		
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

		Declare @lineNumber varchar(10)
		Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
		Set @procedureName = isnull(error_procedure(),'')

		Declare @msg varchar(max)
		Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Update Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
	End Catch
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_CountryApp_ClientMatter]    Script Date: 2/14/2024 3:42:06 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_CountryApp_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_CountryApp_ClientMatter]    Script Date: 2/14/2024 3:42:12 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_CountryApp_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_CountryApp_ClientMatter]    Script Date: 2/14/2024 3:42:12 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_CountryApp_ClientMatter] AS TABLE(
	[ClientCode] [varchar](10) NOT NULL,
	[ClientName] [nvarchar](60) NULL,
	[MatterNumber] [varchar](14) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[ApplicationStatus] [nvarchar](15) NULL,
	[ApplicationStatusDate] [datetime2](7) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[ParentFilingCountry] [varchar](5) NULL,
	[ParentPatentNumber] [nvarchar](20) NULL,
	[ParentIssueDate] [datetime2](7) NULL,
	[PCTNumber] [nvarchar](20) NULL,
	[PCTDate] [datetime2](7) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[ConfirmationNumber] [nvarchar](6) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[PatentNumber] [nvarchar](20) NULL,
	[IssueDate] [datetime2](7) NULL,
	[ExpirationDate] [datetime2](7) NULL,
	[PatentTermAdjustment] [smallint] NULL,
	[TaxSchedule] [nvarchar](3) NULL,
	[ApplicationTitle] [nvarchar](255) NULL,
	[AppClientReference] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[OtherReferenceNumber] [varchar](25) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_CountryApp_ClientMatter]    Script Date: 2/14/2024 3:42:06 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_CountryApp_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_CountryApp_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataUpdate_CountryApp_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='PMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @CtryApp as TVP_DataUpdate_CountryApp
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataUpdate_CountryApp') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @CtryApp
   Exec(@Sql)

   exec procDataUpdate_CountryApp 
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@CtryApp

End

GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_GeneralMatter]    Script Date: 2/14/2024 3:44:06 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_GeneralMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_GeneralMatter]    Script Date: 2/14/2024 3:44:13 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_GeneralMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_GeneralMatter]    Script Date: 2/14/2024 3:44:13 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_GeneralMatter] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[MatterType] [nvarchar](20) NULL,
	[MatterTitle] [nvarchar](255) NULL,
	[ReferenceNumber] [nvarchar](20) NULL,
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientRef] [nvarchar](20) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[MatterStatus] [nvarchar](20) NOT NULL,
	[MatterStatusDate] [datetime2](7) NULL,
	[EffectiveOpenDate] [datetime2](7) NULL,
	[TerminationEndDate] [datetime2](7) NULL,
	[ResultRoyalty] [nvarchar](max) NULL,
	[AgreementType] [nvarchar](20) NULL,
	[Extent] [nvarchar](20) NULL,
	[Court] [nvarchar](50) NULL,
	[CourtDocketNumber] [nvarchar](50) NULL,
	[CourtJudgeMagistrate] [nvarchar](50) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[CustomField1] [nvarchar](max) NULL,
	[CustomField2] [nvarchar](max) NULL,
	[CustomField3] [nvarchar](max) NULL,
	[CustomField4] [datetime2](7) NULL,
	[CustomField5] [datetime2](7) NULL,
	[CustomField6] [bit] NULL,
	[ProjectName] [nvarchar](50) NULL,
	[Program] [nvarchar](50) NULL,
	[IsNDA] [bit] NULL,
	[IsAmendment] [bit] NULL,
	[IsObligationContinue] [bit] NULL,
	[ObligationLength] [int] NULL,
	[TerminationNotice] [int] NULL,
	[OtherReferenceNumber] [varchar](25) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_GeneralMatter]    Script Date: 2/14/2024 3:44:06 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_GeneralMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_GeneralMatter readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_GeneralMatter
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @DueDateCutOff datetime
	Declare @ActiveOnly bit
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @RowCount int
	Declare @GMRowCount int

	Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

	Begin Try

		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
		Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

		--update entity codes if only name is specified
		Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''
		Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''
   	   
		/* Validation  */
		If Exists(Select 1 From tblCPiSystems Where SystemType='G' and IsRespOfficeOn=1) 
		Begin
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,2, 'Resp Office is not on file',RowNo+1 From #tmpDataImportList
			Where RespOffice is null or  RespOffice 
			Not In(
			Select RespOffice From tblCPiUserSystemRoles Where  SystemId='GeneralMatter' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType <> 3 and username like @CreatedBy + '%')
			Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType = 3 and username like @CreatedBy + '%')
			)
		End
	   
		--GM Level
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select @ImportId,2, FormatMessage('Matter Type is not on file: %s',list.MatterType),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblGMMatterType cType Where cType.MatterType=list.MatterType)
		and list.MatterType is not null and list.MatterType <> ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select @ImportId,2, FormatMessage('Matter Status is not on file: %s',list.MatterStatus),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblGMMatterStatus st Where st.MatterStatus=list.MatterStatus)
		and list.MatterStatus is not null and list.MatterStatus <> ''	     

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (ClientCode is null or ClientCode='') and ClientName > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (AgentCode is null or AgentCode='') and AgentName > ''

		If Exists(Select 1 From @tmpError)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			RaisError('Validation issues: 1',12,1)
			Return
		End		  

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin
			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Left Join tblClient cl on cl.Client=list.ClientCode
				Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
			Else If @EntityFilterType=2
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Left Join tblAgent ag on ag.Agent=list.AgentCode
				Where list.AgentCode is null or ag.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End			
			
			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter issues',12,1)
				Return
			End		
		End
	   
		-- log duplicate entries
		Select CaseNumber,SubCase_, Count(*) as DupeCount Into #tmpDataImportDupes 
		From #tmpDataImportList Group By CaseNumber,SubCase_ Having Count(*) > 1 
	   
		Select tmp.CaseNumber,tmp.SubCase_, list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list 
		On tmp.CaseNumber=list.CaseNumber and tmp.SubCase_=list.SubCase_

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s',CaseNumber,SubCase_), dupes.RowNo+1 
			From  (Select CaseNumber,SubCase_, RowNo From #dupes dupe Where Not Exists(Select 1 From
					(Select CaseNumber,SubCase_, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,SubCase_) noDupe
					Where dupe.CaseNumber=noDupe.CaseNumber and dupe.SubCase_=noDupe.SubCase_ and dupe.RowNo=noDupe.MinRowNo)) dupes

			RaisError('Duplicate Entry',12,1)
			Return
		End

		If (@IgnoreOrphans=0) 
		Begin  
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Entry doesn''t exist: %s, %s',CaseNumber,SubCase_),RowNo+1 From #tmpDataImportList list
			Where Not Exists(Select 1 From (Select gm.CaseNumber, gm.SubCase From tblGMMatter gm) existing 
						Where existing.CaseNumber=list.CaseNumber And existing.SubCase=list.SubCase_ )

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entry doesn''t exist',12,1)
				Return
			End	     
		End

		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
		Begin Tran

			-- auto add aux tables
			Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
			Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

			Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

			Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
			Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
			Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
	

			Declare @MatIds as TVP_RecId
			Update gm
			Set
				gm.OldCaseNumber = ISNULL(src.OldCaseNumber, gm.OldCaseNumber), 
				gm.MatterType = ISNULL(src.MatterType, gm.MatterType),
				gm.MatterTitle = ISNULL(src.MatterTitle, gm.MatterTitle),
				gm.ReferenceNumber = ISNULL(src.ReferenceNumber, gm.ReferenceNumber),
				gm.ClientID = ISNULL(cl.ClientID, gm.ClientID),
				gm.ClientRef = ISNULL(src.ClientRef, gm.ClientRef),
				gm.AgentID = ISNULL(ag.AgentID, gm.AgentID),
				gm.MatterStatus = ISNULL(src.MatterStatus, gm.MatterStatus),
				gm.MatterStatusDate = ISNULL(src.MatterStatusDate, gm.MatterStatusDate),
				gm.EffectiveOpenDate = ISNULL(src.EffectiveOpenDate, gm.EffectiveOpenDate),
				gm.TerminationEndDate = ISNULL(src.TerminationEndDate, gm.TerminationEndDate),
				gm.ResultRoyalty = ISNULL(src.ResultRoyalty, gm.ResultRoyalty),
				gm.AgreementType = ISNULL(src.AgreementType, gm.AgreementType),
				gm.Extent = ISNULL(src.Extent, gm.Extent),
				gm.Court = ISNULL(src.Court, gm.Court),
				gm.CourtDocketNumber = ISNULL(src.CourtDocketNumber, gm.CourtDocketNumber),
				gm.CourtJudgeMagistrate = ISNULL(src.CourtJudgeMagistrate, gm.CourtJudgeMagistrate),				
				gm.Remarks = ISNULL(gm.Remarks,'') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''),	
				gm.RespOffice = ISNULL(src.RespOffice, gm.RespOffice), 
				gm.CustomField1 = ISNULL(src.CustomField1, gm.CustomField1),
				gm.CustomField2 = ISNULL(src.CustomField2, gm.CustomField2),
				gm.CustomField3 = ISNULL(src.CustomField3, gm.CustomField3),
				gm.CustomField4 = ISNULL(src.CustomField4, gm.CustomField4),
				gm.CustomField5 = ISNULL(src.CustomField5, gm.CustomField5),
				gm.CustomField6 = ISNULL(src.CustomField6, gm.CustomField6),
				gm.ProjectName = ISNULL(src.ProjectName, gm.ProjectName),
				gm.Program = ISNULL(src.Program, gm.Program),
				gm.IsNDA = ISNULL(src.IsNDA, gm.IsNDA),
				gm.IsAmendment = ISNULL(src.IsAmendment, gm.IsAmendment),
				gm.IsObligationContinue = ISNULL(src.IsObligationContinue, gm.IsObligationContinue),
				gm.ObligationLength = ISNULL(src.ObligationLength, gm.ObligationLength),
				gm.TerminationNotice= ISNULL(src.TerminationNotice, gm.TerminationNotice),
				gm.OtherReferenceNumber = ISNULL(src.OtherReferenceNumber, gm.OtherReferenceNumber),
				gm.UpdatedBy = @CreatedBy,
				gm.LastUpdate = @ImportDate 					
			From tblGMMatter gm		   
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) src 
				On gm.CaseNumber = src.CaseNumber and gm.SubCase = src.SubCase_
			Left Join tblClient cl on cl.Client=src.ClientCode
			Left Join tblAgent ag on ag.Agent=src.AgentCode
			Where src.RowNum=1 
			--And Exists(Select 1 From tblGMMatter Where CaseNumber=gm.CaseNumber and SubCase=gm.SubCase_)

			Set @GMRowCount=@@RowCount   
	   
			Update tblDataImportHistory Set NoOfRecordsImported=@GMRowCount,Status='Updated',Error='' Where ImportId=@ImportId

		Commit Tran
		
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

		Declare @lineNumber varchar(10)
		Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
		Set @procedureName = isnull(error_procedure(),'')

		Declare @msg varchar(max)
		Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Update Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
	End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:44:59 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_GeneralMatter_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:45:05 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_GeneralMatter_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:45:05 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_GeneralMatter_ClientMatter] AS TABLE(
	[MatterNumber] [nvarchar](19) NULL,
	[SubCase] [nvarchar](8) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[MatterType] [nvarchar](20) NULL,
	[MatterTitle] [nvarchar](255) NULL,
	[ReferenceNumber] [nvarchar](20) NULL,
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientRef] [nvarchar](20) NULL,
	[AgentCode] [varchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[MatterStatus] [nvarchar](20) NOT NULL,
	[MatterStatusDate] [datetime2](7) NULL,
	[EffectiveOpenDate] [datetime2](7) NULL,
	[TerminationEndDate] [datetime2](7) NULL,
	[ResultRoyalty] [nvarchar](max) NULL,
	[AgreementType] [nvarchar](20) NULL,
	[Extent] [nvarchar](20) NULL,
	[Court] [nvarchar](50) NULL,
	[CourtDocketNumber] [nvarchar](50) NULL,
	[CourtJudgeMagistrate] [nvarchar](50) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[CustomField1] [nvarchar](max) NULL,
	[CustomField2] [nvarchar](max) NULL,
	[CustomField3] [nvarchar](max) NULL,
	[CustomField4] [datetime2](7) NULL,
	[CustomField5] [datetime2](7) NULL,
	[CustomField6] [bit] NULL,
	[ProjectName] [nvarchar](50) NULL,
	[Program] [nvarchar](50) NULL,
	[IsNDA] [bit] NULL,
	[IsAmendment] [bit] NULL,
	[IsObligationContinue] [bit] NULL,
	[ObligationLength] [int] NULL,
	[TerminationNotice] [int] NULL,
	[OtherReferenceNumber] [varchar](25) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_GeneralMatter_ClientMatter]    Script Date: 2/14/2024 3:44:59 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE PROCEDURE [dbo].[procDataUpdate_GeneralMatter_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_GeneralMatter_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataUpdate_GeneralMatter_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='GMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @GM as TVP_DataUpdate_GeneralMatter
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataUpdate_GeneralMatter') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @GM
   Exec(@Sql)

   exec procDataUpdate_GeneralMatter
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@GM

End

GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_GMAction]    Script Date: 2/14/2024 3:46:27 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_GMAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_GMAction]    Script Date: 2/14/2024 3:46:35 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_GMAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_GMAction]    Script Date: 2/14/2024 3:46:35 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_GMAction] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[ResponsibleAttorney] [nvarchar](5) NULL,
	[Remarks] [nvarchar](max) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_GMAction]    Script Date: 2/14/2024 3:46:27 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_GMAction] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_GMAction readonly		
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_GMAction 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @GenDueDate bit
	Declare @DueDateCutOff datetime
	Declare @ActiveOnly bit
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @CaseNumberLabel varchar(50)
		
	Begin Try
		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @GenDueDate=case when JSON_VALUE(@Options,'$.GenDueDate')= 'true' then 1 else 0 end
		Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
		Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		Update #tmpDataImportList Set SubCase=isnull(SubCase,'')

		Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='GMS' and OptionSubKey='LabelCaseNumber'

		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, IsNull(@CaseNumberLabel,'Case Number') + ' + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
		--Left Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and gm.SubCase=list.SubCase
		--Where gm.MatId is null

		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, FormatMessage('Responsible Attorney is not on file: %s',list.ResponsibleAttorney),list.RowNo+1 From #tmpDataImportList list 
		--Where list.ResponsibleAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.ResponsibleAttorney)
				
		--If Exists(Select 1 From @tmpError)
		--Begin
		--	Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		--	Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
		--	RaisError('Validation issues: 1',12,1)
		--	Return
		--End		     

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin
			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblGMMatter gm on list.CaseNumber =gm.CaseNumber and list.SubCase =gm.SubCase
				Where gm.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
	    
			Else If @EntityFilterType=2
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblGMMatter gm on list.CaseNumber =gm.CaseNumber and list.SubCase =gm.SubCase
				Where gm.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End

			Else If @EntityFilterType=4
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Attorney is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblGMMatter gm on list.CaseNumber =gm.CaseNumber and list.SubCase =gm.SubCase
				Where Not Exists(Select 1 from tblGMMatterAttorney atty Where atty.MatId =gm.MatId And atty.AttorneyID in(Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
			End
	       
			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter  issues',12,1)
				Return
			End	
		End

		-- log duplicate entries
		Select CaseNumber, SubCase, ActionType, BaseDate, Count(*) as DupeCount Into #tmpDataImportDupes 
		From #tmpDataImportList Group By CaseNumber, SubCase, ActionType, BaseDate Having Count(*) > 1

		Select tmp.CaseNumber,tmp.SubCase, tmp.ActionType, tmp.BaseDate, list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.CaseNumber=list.CaseNumber and tmp.SubCase=list.SubCase 
		and tmp.ActionType=list.ActionType and tmp.BaseDate=list.BaseDate 

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s',dupes.CaseNumber, dupes.SubCase, dupes.ActionType, Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-')),dupes.MaxRowNo+1 From  
				(Select CaseNumber,	 SubCase, ActionType, BaseDate,Max(RowNo) as MaxRowNo From #dupes 
				group by CaseNumber,	 SubCase, ActionType, BaseDate) dupes

			RaisError('Duplicate Entry',12,1)
			return
		End

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit			
	
			If Exists(Select 1 From #tmpDataImportList list Where Not Exists(Select 1 From tblGMActionDue due
				Where due.CaseNumber=list.CaseNumber and due.SubCase=list.SubCase and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('Record doesn''t exist in the database: %s %s %s %s',dupes.CaseNumber, dupes.SubCase, dupes.ActionType,
				Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-')),dupes.RowNo+1 From 
				(Select CaseNumber,  SubCase, ActionType, BaseDate, RowNo From #tmpDataImportList  list   
				Where Not Exists(Select 1 From tblGMActionDue due
					Where due.CaseNumber=list.CaseNumber and due.SubCase=list.SubCase and due.ActionType=list.ActionType and due.BaseDate=list.BaseDate)
				) dupes
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')

		Begin Tran
			
			SELECT ad.ActId, ad.ResponseDate INTO #tmpActGen
			FROM tblGMActionDue ad 
			INNER JOIN #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.SubCase = src.SubCase 
												and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			WHERE (ad.ResponseDate Is Null AND src.ResponseDate Is Not Null) OR (ad.ResponseDate Is Not Null AND src.ResponseDate Is Null) OR ad.ResponseDate <> src.ResponseDate
			AND Not Exists(Select * From (Select CaseNumber, SubCase, ActionType, BaseDate, Max(RowNo) as MaxRowNo From #dupes 
									group by CaseNumber, SubCase, ActionType, BaseDate) dupes 
									Where dupes.CaseNumber=src.CaseNumber and dupes.SubCase=src.SubCase 
									and dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.MaxRowNo=src.RowNo)

			Declare @ActIds as TVP_ActGen

			Update ad
			Set 
				ad.ResponseDate = ISNULL(src.ResponseDate, ad.ResponseDate),
				ad.ResponsibleID = ISNULL(respAtty.AttorneyId, ad.ResponsibleID),
				ad.Remarks = ISNULL(ad.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''),
				ad.UpdatedBy = @CreatedBy,
				ad.LastUpdate = @ImportDate	
			Output inserted.ActId Into @ActIds (ActId)
			From tblGMActionDue ad
			Inner Join #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.SubCase = src.SubCase and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate 
			Left Join tblAttorney respAtty on respAtty.Attorney=src.ResponsibleAttorney
			Where Not Exists(Select * From (Select CaseNumber, SubCase, ActionType, BaseDate,Max(RowNo) as MaxRowNo From #dupes 
									group by CaseNumber, SubCase, ActionType, BaseDate) dupes 
									Where dupes.CaseNumber=src.CaseNumber and dupes.SubCase=src.SubCase 
									and dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.MaxRowNo=src.RowNo)			
			
			--Close outstanding due dates
			UPDATE dd
			SET dd.DateTaken = ISNULL(src.ResponseDate, dd.DateTaken)
			FROM tblGMDueDate dd
			INNER JOIN @ActIds Ids ON dd.ActId = Ids.ActId
			INNER JOIN tblGMActionDue ad on Ids.ActId = ad.ActId
			INNER JOIN #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.SubCase = src.SubCase 
											and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			WHERE dd.DateTaken IS NULL AND src.ResponseDate IS NOT NULL

			If @GenDueDate=1 
			Begin
				DELETE tmp
				FROM @ActIds tmp 
				RIGHT JOIN #tmpActGen src ON tmp.ActId = src.ActId
				WHERE src.ActId IS NULL

				UPDATE tmp
				SET tmp.OldResponseDate = act.ResponseDate
				FROM @ActIds tmp
				INNER JOIN #tmpActGen act ON tmp.ActId = act.ActId							

				If @ActiveOnly=1
					Delete Ids 
					From @ActIds Ids Where Not 
						Exists(Select 1 From tblGMMatter mat
								Inner Join tblGMMatterStatus st on st.MatterStatus=mat.MatterStatus 
								Inner Join tblGMActionDue ad on mat.MatId = ad.MatId
								Where ad.ActId=Ids.ActId and st.ActiveSwitch=1)

				If Exists(Select 1 From @ActIds)
				Begin		
					exec procGMAction_Gen_FollowUp @ActIds=@ActIds, @DueDateCutOff = @DueDateCutOff, @UserId = @CreatedBy
				End
			End	

			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit Tran
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_Invention]    Script Date: 2/14/2024 3:49:44 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Invention]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Invention]    Script Date: 2/14/2024 3:49:53 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Invention]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Invention]    Script Date: 2/14/2024 3:49:53 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Invention] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[FamilyNumber] [nvarchar](25) NULL,
	[Title] [nvarchar](255) NULL,
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientRef] [nvarchar](20) NULL,
	[DisclosureDate] [datetime2](7) NULL,
	[DisclosureStatus] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[CustomField1] [nvarchar](max) NULL,
	[CustomField2] [nvarchar](max) NULL,
	[CustomField3] [nvarchar](max) NULL,
	[CustomField4] [nvarchar](max) NULL,
	[CustomField5] [datetime2](7) NULL,
	[CustomField6] [bit] NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_Invention]    Script Date: 2/14/2024 3:49:44 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_Invention] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_Invention readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_Invention 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit   
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @RowCount int
	Declare @InvRowCount int

	Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

	Begin Try

		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
	   

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo  Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo  Into #tmpDataImportList  from @List 

		--update entity codes if only name is specified
		Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''	   
		Update tmp  Set tmp.Attorney1Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney1Name=atty.AttorneyName Where tmp.Attorney1Code is null or tmp.Attorney1Code=''
		Update tmp  Set tmp.Attorney2Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney2Name=atty.AttorneyName Where tmp.Attorney2Code is null or tmp.Attorney2Code=''
		Update tmp  Set tmp.Attorney3Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney3Name=atty.AttorneyName Where tmp.Attorney3Code is null or tmp.Attorney3Code=''
		Update tmp  Set tmp.Attorney4Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney4Name=atty.AttorneyName Where tmp.Attorney4Code is null or tmp.Attorney4Code=''
		Update tmp  Set tmp.Attorney5Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney5Name=atty.AttorneyName Where tmp.Attorney5Code is null or tmp.Attorney5Code=''

	  
		/* Validations  */
		If Exists(Select 1 From tblCPiSystems Where SystemType='P' and IsRespOfficeOn=1) 
		Begin
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,2, 'Resp. Office is not on file',RowNo+1 From #tmpDataImportList
			Where RespOffice is null or  RespOffice 
			Not In(
			Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Patent' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99) and username like @CreatedBy + '%')
			Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username  like @CreatedBy + '%')
			)
		End
	   	   
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (ClientCode is null or ClientCode='') and ClientName > ''
	   	  
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney1Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney1Code is null or Attorney1Code='') and Attorney1Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney2Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney2Code is null or Attorney2Code='') and Attorney2Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney3Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney3Code is null or Attorney3Code='') and Attorney3Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney4Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney4Code is null or Attorney4Code='') and Attorney4Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney5Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney5Code is null or Attorney5Code='') and Attorney5Name > ''
			   
		If Exists(Select 1 From @tmpError)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			RaisError('Validation issues: 1',12,1)
			Return
		End		     

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin

			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Left Join tblClient cl on cl.Client=list.ClientCode
				Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
	    		   
			Else If @EntityFilterType=4
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Attorney 1, 2 , 3, 4, or 5 must be specified',list.RowNo+1 From #tmpDataImportList list
				Where Attorney1Code is null and Attorney2Code is null and Attorney3Code is null and Attorney4Code is null and Attorney5Code is null

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney1Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney2Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney3Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney4Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney5Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End

			Else If @EntityFilterType=5
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You are not allowed to update records',0 
			End

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter issues',12,1)
				Return
			End		
		End
	   	   
		-- log duplicate entries
		Select CaseNumber, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
				Group By CaseNumber Having Count(*) > 1 

		Select tmp.CaseNumber, list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.CaseNumber=list.CaseNumber 

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entry: %s',CaseNumber), dupes.RowNo+1 
			From (Select CaseNumber, RowNo From #dupes dupe Where Not Exists(Select 1 From
					(Select CaseNumber, Min(RowNo) As MinRowNo From #dupes group by CaseNumber) noDupe
					Where dupe.CaseNumber=noDupe.CaseNumber and dupe.RowNo=noDupe.MinRowNo)) dupes

			RaisError('Duplicate Entry',12,1)
			Return
		End

		If (@IgnoreOrphans=0) 
		Begin  
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Entry doesn''t exist: %s',CaseNumber),RowNo+1 From #tmpDataImportList list
			Where Not Exists(Select 1 From (Select inv.CaseNumber From tblPatInvention inv) existing Where existing.CaseNumber=list.CaseNumber)

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,[RowNo] From @tmpError
				RaisError('Entry doesn''t exist',12,1)
				Return
			End	     
		End
	   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
		Begin Tran

			-- auto add aux tables
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)
	   
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)
	   
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

			Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
					Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)
			Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
					Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)
			  	   
			Insert Into tblPatDisclosureStatus(DisclosureStatus,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct DisclosureStatus,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList list Where DisclosureStatus is not null and DisclosureStatus <> '' And Not Exists(Select 1 From tblPatDisclosureStatus ds Where ds.DisclosureStatus=list.DisclosureStatus)
			  	
			UPDATE inv 
			SET 
				inv.FamilyNumber = ISNULL(src.FamilyNumber, inv.FamilyNumber),
				inv.InvTitle = ISNULL(src.Title, inv.InvTitle),
				inv.ClientID = ISNULL(cl.ClientID, inv.ClientID),
				inv.ClientRef = ISNULL(src.ClientRef, inv.ClientRef),			
				inv.DisclosureDate = ISNULL(src.DisclosureDate, inv.DisclosureDate),
				inv.DisclosureStatus = ISNULL(src.DisclosureStatus, inv.DisclosureStatus),
				inv.Remarks = ISNULL(inv.Remarks, '') + CHAR(13) + CHAR(10) + ISNULL(src.Remarks, ''),
				inv.RespOffice = ISNULL(src.RespOffice, inv.RespOffice),
				inv.Attorney1ID = ISNULL(atty1.AttorneyID, inv.Attorney1ID),
				inv.Attorney2ID = ISNULL(atty2.AttorneyID, inv.Attorney2ID),
				inv.Attorney3ID = ISNULL(atty3.AttorneyID, inv.Attorney3ID),
				inv.Attorney4ID = ISNULL(atty4.AttorneyID, inv.Attorney4ID),
				inv.Attorney5ID = ISNULL(atty5.AttorneyID, inv.Attorney5ID),
				inv.CustomField1 = ISNULL(src.CustomField1, inv.CustomField1),
				inv.CustomField2 = ISNULL(src.CustomField2, inv.CustomField2),
				inv.CustomField3 = ISNULL(src.CustomField3, inv.CustomField3),
				inv.CustomField4 = ISNULL(src.CustomField4, inv.CustomField4),
				inv.CustomField5 = ISNULL(src.CustomField5, inv.CustomField5),
				inv.CustomField6 = ISNULL(src.CustomField6, inv.CustomField6),
				inv.UpdatedBy = @CreatedBy, inv.LastUpdate = @ImportDate
			FROM tblPatInvention inv
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber Order By RowNo) as RowNum From #tmpDataImportList) src On inv.CaseNumber = src.CaseNumber
			Left Join tblClient cl on cl.Client=src.ClientCode
			Left Join tblAttorney atty1 on atty1.Attorney=src.Attorney1Code
			Left Join tblAttorney atty2 on atty2.Attorney=src.Attorney2Code
			Left Join tblAttorney atty3 on atty3.Attorney=src.Attorney3Code
			Left Join tblAttorney atty4 on atty4.Attorney=src.Attorney4Code
			Left Join tblAttorney atty5 on atty5.Attorney=src.Attorney5Code			
			Where src.RowNum=1 
			--And Exists(Select 1 From tblPatInvention Where CaseNumber=src.CaseNumber)

			Set @InvRowCount=@@RowCount	  
		
			Update tblDataImportHistory Set NoOfRecordsImported=@InvRowCount,Status='Updated',Error='' Where ImportId=@ImportId

		Commit Tran
		
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

		Declare @lineNumber varchar(10)
		Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
		Set @procedureName = isnull(error_procedure(),'')

		Declare @msg varchar(max)
		Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
		Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Update Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
	End Catch
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_Invention_ClientMatter]    Script Date: 2/14/2024 3:50:45 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Invention_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Invention_ClientMatter]    Script Date: 2/14/2024 3:50:53 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Invention_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Invention_ClientMatter]    Script Date: 2/14/2024 3:50:53 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Invention_ClientMatter] AS TABLE(
	[ClientCode] [varchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[MatterNumber] [varchar](14) NOT NULL,
	[FamilyNumber] [nvarchar](25) NULL,
	[Title] [nvarchar](255) NULL,
	[ClientRef] [nvarchar](20) NULL,
	[DisclosureDate] [datetime2](7) NULL,
	[DisclosureStatus] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[CustomField1] [nvarchar](max) NULL,
	[CustomField2] [nvarchar](max) NULL,
	[CustomField3] [nvarchar](max) NULL,
	[CustomField4] [nvarchar](max) NULL,
	[CustomField5] [datetime2](7) NULL,
	[CustomField6] [bit] NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_Invention_ClientMatter]    Script Date: 2/14/2024 3:50:45 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_Invention_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_Invention_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataUpdate_Invention_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='PMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @Inventions as TVP_DataUpdate_Invention
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataUpdate_Invention') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @Inventions
   Exec(@Sql)

   exec procDataUpdate_Invention
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@Inventions

End

GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_OtherParty]    Script Date: 2/14/2024 3:52:22 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_OtherParty]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_OtherParty]    Script Date: 2/14/2024 3:52:27 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_OtherParty]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_OtherParty]    Script Date: 2/14/2024 3:52:27 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_OtherParty] AS TABLE(
	[OtherParty] [nvarchar](50) NOT NULL,
	[ContactPerson] [nvarchar](50) NULL,
	[ContactTitle] [nvarchar](50) NULL,
	[Greeting] [nvarchar](50) NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[Country] [nvarchar](5) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[POCountry] [nvarchar](5) NULL,
	[Language] [nvarchar](10) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[EMail] [nvarchar](max) NULL,
	[WebSite] [nvarchar](255) NULL,
	[Remarks] [nvarchar](max) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_OtherParty]    Script Date: 2/14/2024 3:52:22 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[procDataUpdate_OtherParty] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_OtherParty readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_OtherParty 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @ImportDate datetime
   
	Set @ImportDate=getdate()
	Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end

	Begin Try

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		-- log duplicate entries
		Select OtherParty, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By OtherParty Having Count(*) > 1
		Select tmp.OtherParty,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.OtherParty=list.OtherParty

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate %s Code: %s','Other Party',dupes.OtherParty),dupes.MaxRowNo+1 From  
				(Select OtherParty,Max(RowNo) as MaxRowNo From #dupes group by OtherParty) dupes
			RaisError('Duplicate Entry',12,1)
			return
		End	

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit  
			If Exists(Select 1 From @List list Where Not Exists(Select 1 From tblGMOtherParty cl Where cl.OtherParty=list.OtherParty))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('%s Code doesn''t exists in the database: %s','Other Party',ghosts.OtherParty),ghosts.RowNo+1 From 
				(Select OtherParty, RowNo From #tmpDataImportList list Where Not Exists(Select 1 From tblGMOtherParty cl Where cl.OtherParty=list.OtherParty)) ghosts
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran
			Update op
			SET 
				op.ContactPerson = ISNULL(src.ContactPerson, op.ContactPerson), op.ContactTitle = ISNULL(src.ContactTitle, op.ContactTitle),
				op.Greeting = ISNULL(src.Greeting, op.Greeting),
				op.Address1 = ISNULL(src.Address1, op.Address1), op.Address2 = ISNULL(src.Address2, op.Address2),
				op.Address3 = ISNULL(src.Address3, op.Address3), op.Address4 = ISNULL(src.Address4, op.Address4),
				op.City = ISNULL(src.City, op.City), op.Country = ISNULL(src.Country, op.Country), 
				op.[State] = ISNULL(src.[State], op.[State]), op.ZipCode = ISNULL(src.ZipCode, op.ZipCode),
				op.POAddress1 = ISNULL(src.POAddress1, op.POAddress1), op.POAddress2 = ISNULL(src.POAddress2, op.POAddress2), 
				op.POAddress3 = ISNULL(src.POAddress3, op.POAddress3), op.POAddress4 = ISNULL(src.POAddress4, op.POAddress4), 
				op.POCity = ISNULL(src.POCity, op.POCity), op.POCountry = ISNULL(src.POCountry, op.POCountry), 
				op.POState = ISNULL(src.POState, op.POState), op.POZipCode = ISNULL(src.POZipCode, op.POZipCode),
				op.[Language] = ISNULL(src.[Language], op.[Language]), op.PhoneNumber = ISNULL(src.PhoneNumber, op.PhoneNumber),
				op.FaxNumber = ISNULL(src.FaxNumber, op.FaxNumber), op.EMail = ISNULL(src.EMail, op.Email), op.MobileNumber = ISNULL(src.MobileNumber, op.MobileNumber), 
				op.Remarks = ISNULL(op.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''), 
				op.WebSite = ISNULL(src.WebSite, op.WebSite), op.UpdatedBy = @CreatedBy, op.LastUpdate = @ImportDate
			  From tblGMOtherParty op
			  Inner Join #tmpDataImportList src on op.OtherParty = src.OtherParty
				 Where --Exists(Select 1 From tblGMOtherParty dtn Where dtn.OtherParty=src.OtherParty) And 
					   Not Exists(Select * From (Select OtherParty,Max(RowNo) as MaxRowNo From #dupes group by OtherParty) dupes 
									Where dupes.OtherParty=src.OtherParty and dupes.MaxRowNo=src.RowNo) 

			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit tran
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_Owner]    Script Date: 2/14/2024 3:53:07 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Owner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Owner]    Script Date: 2/14/2024 3:53:12 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Owner]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Owner]    Script Date: 2/14/2024 3:53:12 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Owner] AS TABLE(
	[OwnerCode] [nvarchar](10) NOT NULL,
	[OwnerName] [nvarchar](60) NOT NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](40) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](20) NULL,
	[GenAllLetters] [int] NULL,
	[Language] [nvarchar](10) NULL,
	[MobileNumber] [nvarchar](20) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](40) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Remarks] [nvarchar](max) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_Owner]    Script Date: 2/14/2024 3:53:07 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_Owner] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_Owner readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_Owner 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @ImportDate datetime
   
	Set @ImportDate=getdate()
	Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end

	Begin Try

		-- Entity filter
		If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=3)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,2, 'You are not allowed to update owner records',0 
			RaisError('Permission issue',12,1)
			return
		End

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		-- log duplicate entries
		Select OwnerCode, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By OwnerCode Having Count(*) > 1
		Select tmp.OwnerCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On tmp.OwnerCode=list.OwnerCode

		Declare @OwnerLabel varchar(100) = 'Owner'
		Select @OwnerLabel = OptionValue From tblPubOptions Where OptionKey='General' and OptionSubKey='LabelOwner'
	  
		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate %s Code: %s',@OwnerLabel,dupes.OwnerCode),dupes.MaxRowNo+1 From  
				(Select OwnerCode,Max(RowNo) as MaxRowNo From #dupes group by OwnerCode) dupes
			RaisError('Duplicate Entry',12,1)
			return
		End

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit		  
			If Exists(Select 1 From @List list Where Not Exists(Select 1 From tblOwner cl Where cl.Owner=list.OwnerCode))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('%s Code doesn''t exist in the database: %s',@OwnerLabel,ghosts.OwnerCode),ghosts.RowNo+1 From 
				(Select OwnerCode, RowNo From #tmpDataImportList list Where Not Exists(Select 1 From tblOwner cl Where cl.Owner=list.OwnerCode)) ghosts
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran
			Update o
			Set o.OwnerName = ISNULL(src.OwnerName, o.OwnerName),
			o.Address1 = ISNULL(src.Address1, o.Address1), o.Address2 = ISNULL(src.Address2, o.Address2),
			o.Address3 = ISNULL(src.Address3, o.Address3), o.Address4 = ISNULL(src.Address4, o.Address4),
			o.City = ISNULL(src.City, o.City), o.Country = ISNULL(src.Country, o.Country), 
			o.[State] = ISNULL(src.[State], o.[State]), o.ZipCode = ISNULL(src.ZipCode, o.ZipCode), 
			o.EMail = ISNULL(src.EMail, o.EMail), o.FaxNumber = ISNULL(src.FaxNumber, o.FaxNumber), o.GenAllLetters = ISNULL(src.GenAllLetters, o.GenAllLetters), 
			o.[Language] = ISNULL(src.[Language], o.[Language]), o.MobileNumber = ISNULL(src.MobileNumber, o.MobileNumber), 
			o.POAddress1 = ISNULL(src.POAddress1, o.POAddress1), o.POAddress2 = ISNULL(src.POAddress2, o.POAddress2),
			o.POAddress3 = ISNULL(src.POAddress3, o.POAddress3), o.POAddress4 = ISNULL(src.POAddress4, o.POAddress4), 
			o.POCity = ISNULL(src.POCity, o.POCity), o.POCountry = ISNULL(src.POCountry, o.POCountry), o.POState = ISNULL(src.POState, o.POState), 
			o.POZipCode = ISNULL(src.POZipCode, o.POZipCode), o.PhoneNumber = ISNULL(src.PhoneNumber, o.PhoneNumber),
			o.Remarks = ISNULL(o.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''), o.WebSite = ISNULL(src.WebSite, o.WebSite),
			o.UpdatedBy = @CreatedBy, o.LastUpdate = @ImportDate
				From tblOwner o
				Inner Join #tmpDataImportList src on o.[Owner] = src.OwnerCode
					Where --Exists(Select 1 From tblOwner dtn Where dtn.Owner=src.OwnerCode) And 
						Not Exists(Select * From (Select OwnerCode,Max(RowNo) as MaxRowNo From #dupes group by OwnerCode) dupes 
									Where dupes.OwnerCode=src.OwnerCode and dupes.MaxRowNo=src.RowNo) 

			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId
		Commit Tran
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch   
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_PatAction]    Script Date: 2/14/2024 3:53:57 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_PatAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_PatAction]    Script Date: 2/14/2024 3:54:02 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_PatAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_PatAction]    Script Date: 2/14/2024 3:54:02 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_PatAction] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[ResponsibleAttorney] [nvarchar](5) NULL,
	[Remarks] [nvarchar](max) NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataUpdate_PatAction]    Script Date: 2/14/2024 3:53:57 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create PROCEDURE [dbo].[procDataUpdate_PatAction] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_PatAction readonly		
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_PatAction 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @GenDueDate bit
	Declare @DueDateCutOff datetime
	Declare @ActiveOnly bit
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @CaseNumberLabel varchar(50)
	Declare @OldResponseDate datetime2(7), @OldBaseDate datetime2(7)
		
	Begin Try
		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @GenDueDate=case when JSON_VALUE(@Options,'$.GenDueDate')= 'true' then 1 else 0 end
		Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
		Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end


		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		Update #tmpDataImportList Set SubCase=isnull(SubCase,'')

		Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
		--Left Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase
		--Where ca.AppId is null

		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, FormatMessage('Responsible Attorney is not on file: %s',list.ResponsibleAttorney),list.RowNo+1 From #tmpDataImportList list 
		--Where list.ResponsibleAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.ResponsibleAttorney)
		
		--If Exists(Select 1 From @tmpError)
	 --   Begin
		--	 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		--	 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
		--	 RaisError('Validation issues: 1',12,1)
		--	 Return
	 --   End		     

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin
			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
				Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
	    
			Else If @EntityFilterType=2
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
				Where ca.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			End
		
			Else If @EntityFilterType=3
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
				Where not Exists(Select 1 From tblPatOwnerApp oa Where oa.AppId=ca.AppId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
			End			   
           
			Else If @EntityFilterType=4
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
				Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   				Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
				Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   				Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
				Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
				Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   				Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
				Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End

			Else If @EntityFilterType=5
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
   				Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
				Where not Exists(Select 1 From tblPatInventorApp oa Where oa.AppId=ca.AppId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
			End

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter  issues',12,1)
				Return
			End
		End

		-- log duplicate entries
		Select CaseNumber,Country, SubCase, ActionType, BaseDate, Count(*) as DupeCount Into #tmpDataImportDupes 
		From #tmpDataImportList 
		Group By CaseNumber,Country, SubCase, ActionType, BaseDate 
		Having Count(*) > 1

		Select tmp.CaseNumber,tmp.Country, tmp.SubCase, tmp.ActionType, tmp.BaseDate,list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase=list.SubCase 
				and tmp.ActionType=list.ActionType and tmp.BaseDate=list.BaseDate

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s',dupes.CaseNumber, dupes.Country, dupes.SubCase, dupes.ActionType, Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-')),dupes.MaxRowNo+1 From  
				(Select CaseNumber,	Country, SubCase, ActionType, BaseDate, Max(RowNo) as MaxRowNo From #dupes 
				group by CaseNumber, Country, SubCase, ActionType, BaseDate) dupes
			
			RaisError('Duplicate Entry',12,1)
			return
		End	

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit
			
			If Exists(Select 1 From #tmpDataImportList list Where Not Exists(Select 1 From tblPatActionDue due
						Where due.CaseNumber=list.CaseNumber and due.Country=list.Country and due.SubCase=list.SubCase 
							and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('Record doesn''t exist in the database: %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.ActionType,
				Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-')),dupes.RowNo+1 From 
				(Select CaseNumber, Country, SubCase, ActionType, BaseDate, RowNo From #tmpDataImportList  list   
				Where Not Exists(Select 1 From tblPatActionDue due
					Where due.CaseNumber=list.CaseNumber and due.Country=list.Country and due.SubCase=list.SubCase 
						and due.ActionType=list.ActionType and  due.BaseDate=list.BaseDate)
				) dupes
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End
	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   
		Begin Tran

			SELECT ad.ActId, ad.ResponseDate INTO #tmpActGen
			FROM tblPatActionDue ad 
			INNER JOIN #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.Country = src.Country and ad.SubCase = src.SubCase 
												and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			WHERE (ad.ResponseDate Is Null AND src.ResponseDate Is Not Null) OR (ad.ResponseDate Is Not Null AND src.ResponseDate Is Null) OR ad.ResponseDate <> src.ResponseDate
			AND Not Exists(Select * From (Select CaseNumber, Country, SubCase, ActionType, BaseDate, Max(RowNo) as MaxRowNo From #dupes 
									group by CaseNumber, Country, SubCase, ActionType, BaseDate) dupes 
									Where dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase 
									and dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.MaxRowNo=src.RowNo)

			Declare @ActIds as TVP_ActGen

			Update ad
			Set 
				ad.ResponseDate =  ISNULL(src.ResponseDate, ad.ResponseDate),
				ad.ResponsibleID = ISNULL(respAtty.AttorneyId, ad.ResponsibleID),
				ad.Remarks = ISNULL(ad.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''),
				ad.UpdatedBy = @CreatedBy,
				ad.LastUpdate = @ImportDate
			Output inserted.ActId Into @ActIds (ActId)
			From tblPatActionDue ad
			Inner Join #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.Country = src.Country and ad.SubCase = src.SubCase 
												and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			Left Join tblAttorney respAtty on respAtty.Attorney=src.ResponsibleAttorney					
			Where Not Exists(Select * From (Select CaseNumber, Country, SubCase, ActionType, BaseDate, Max(RowNo) as MaxRowNo From #dupes 
									group by CaseNumber, Country, SubCase, ActionType, BaseDate) dupes 
									Where dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase 
									and dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.MaxRowNo=src.RowNo)
		
			--Close outstanding due dates
			UPDATE dd
			SET dd.DateTaken = ISNULL(src.ResponseDate, dd.DateTaken)
			FROM tblPatDueDate dd
			INNER JOIN @ActIds Ids ON dd.ActId = Ids.ActId
			INNER JOIN tblPatActionDue ad on Ids.ActId = ad.ActId
			INNER JOIN #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.Country = src.Country and ad.SubCase = src.SubCase 
											and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			WHERE dd.DateTaken IS NULL AND src.ResponseDate IS NOT NULL

			If @GenDueDate=1 
			Begin
				DELETE tmp
				FROM @ActIds tmp 
				RIGHT JOIN #tmpActGen src ON tmp.ActId = src.ActId
				WHERE src.ActId IS NULL

				UPDATE tmp
				SET tmp.OldResponseDate = act.ResponseDate
				FROM @ActIds tmp
				INNER JOIN #tmpActGen act ON tmp.ActId = act.ActId							

				If @ActiveOnly=1
					Delete Ids 
					From @ActIds Ids Where Not 
						Exists(Select 1 From tblPatCountryApplication ca 
								Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus 
								Inner Join tblPatActionDue ad on ca.AppId = ad.AppId
								Where ad.ActId=Ids.ActId and st.ActiveSwitch=1)

				If Exists(Select 1 From @ActIds)
				Begin		
					exec procPatAction_Gen_FollowUp @ActIds=@ActIds, @DueDateCutOff = @DueDateCutOff, @UserId = @CreatedBy
				End
			End				
			
			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit Tran

	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch 

End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_PatInventor]    Script Date: 2/14/2024 3:54:41 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_PatInventor]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_PatInventor]    Script Date: 2/14/2024 3:54:45 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_PatInventor]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_PatInventor]    Script Date: 2/14/2024 3:54:45 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_PatInventor] AS TABLE(
	[LastName] [nvarchar](25) NOT NULL,
	[FirstName] [nvarchar](25) NULL,
	[MiddleInitial] [nvarchar](25) NULL,
	[Citizenship] [nvarchar](5) NULL,
	[Language] [nvarchar](10) NULL,
	[Address1] [nvarchar](50) NULL,
	[Address2] [nvarchar](50) NULL,
	[Address3] [nvarchar](50) NULL,
	[Address4] [nvarchar](50) NULL,
	[City] [nvarchar](50) NULL,
	[Country] [varchar](5) NULL,
	[State] [nvarchar](50) NULL,
	[ZipCode] [nvarchar](20) NULL,
	[EMail] [nvarchar](150) NULL,
	[FaxNumber] [nvarchar](50) NULL,
	[GenAllLetters] [int] NULL,
	[Greeting] [nvarchar](50) NULL,
	[MobileNumber] [nvarchar](50) NULL,
	[NativeInventorName] [nvarchar](50) NULL,
	[POAddress1] [nvarchar](50) NULL,
	[POAddress2] [nvarchar](50) NULL,
	[POAddress3] [nvarchar](50) NULL,
	[POAddress4] [nvarchar](50) NULL,
	[POCity] [nvarchar](50) NULL,
	[POCountry] [varchar](5) NULL,
	[POState] [nvarchar](50) NULL,
	[POZipCode] [nvarchar](20) NULL,
	[PhoneNumber] [nvarchar](50) NULL,
	[Remarks] [nvarchar](max) NULL,
	[EmployeeID] [nvarchar](30) NULL,
	[WebSite] [nvarchar](255) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_PatInventor]    Script Date: 2/14/2024 3:54:41 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE   PROCEDURE [dbo].[procDataUpdate_PatInventor] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_PatInventor readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_PatInventor 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @ImportDate datetime
   
	Set @ImportDate=getdate()
	Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end

	Begin Try
		-- Entity filter
		If Exists(Select 1 From tblCPiUsers Where UserName=@CreatedBy And EntityFilterType=5)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,2, 'You are not allowed to update agent records',0 
			RaisError('Permission issue',12,1)
			return
		End

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(FirstName, '') As FirstName_, IsNull(MiddleInitial, '') As MiddleInitial_ Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo, IsNull(FirstName, '') As FirstName_, IsNull(MiddleInitial, '') As MiddleInitial_ Into #tmpDataImportList  from @List 

		-- log duplicate entries
		Select LastName,IsNull(FirstName, '') As FirstName_, IsNull(MiddleInitial, '') As MiddleInitial_, Count(*) as DupeCount Into #tmpDataImportDupes From @List Group By LastName,IsNull(FirstName, ''),IsNull(MiddleInitial, '') Having Count(*) > 1

		Select tmp.LastName,tmp.FirstName_,tmp.MiddleInitial_,list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.LastName=list.LastName and tmp.FirstName_=list.FirstName_ and tmp.MiddleInitial_=list.MiddleInitial_

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate Inventor: %s, %s %s',dupes.LastName,dupes.FirstName_,dupes.MiddleInitial_),dupes.MaxRowNo+1 From  
				(Select LastName,FirstName_,MiddleInitial_,Max(RowNo) as MaxRowNo From #dupes group by LastName,FirstName_,MiddleInitial_) dupes
			
			RaisError('Duplicate Entry',12,1)
			return
		End	

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit		  
			If Exists(Select 1 From #tmpDataImportList list Where Not Exists(Select 1 From tblPatInventor cl Where cl.LastName=list.LastName and ISNULL(cl.FirstName,'')=list.FirstName_ and ISNULL(cl.MiddleInitial,'')=list.MiddleInitial_))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('Inventor doesn''t exist in the database: %s, %s %s',dupes.LastName,dupes.FirstName_,dupes.MiddleInitial_),dupes.RowNo+1 From 
				(Select LastName,FirstName_,MiddleInitial_, RowNo From #tmpDataImportList list   
				Where Not Exists(Select 1 From tblPatInventor cl Where cl.LastName=list.LastName and ISNULL(cl.FirstName,'')=list.FirstName_ and ISNULL(cl.MiddleInitial,'')=list.MiddleInitial_)) dupes
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
		Begin Tran
			Update i
			SET
				i.Citizenship = ISNULL(src.Citizenship, i.Citizenship), i.[Language] = ISNULL(src.[Language], i.[Language]),
				i.Address1 = ISNULL(src.Address1, i.Address1), i.Address2 = ISNULL(src.Address2, i.Address2), 
				i.Address3 = ISNULL(src.Address3, i.Address3), i.Address4 = ISNULL(src.Address4, i.Address4),
				i.City = ISNULL(src.City, i.City), i.Country = ISNULL(src.Country, i.Country), 
				i.[State] = ISNULL(src.[State], i.[State]), i.ZipCode = ISNULL(src.ZipCode, i.ZipCode), 
				i.EMail = ISNULL(src.EMail, i.Email), i.FaxNumber = ISNULL(src.FaxNumber, i.FaxNumber), i.GenAllLetters = ISNULL(src.GenAllLetters, i.GenAllLetters), 
				i.[Greeting] = ISNULL(src.[Greeting], i.[Greeting]), i.MobileNumber = ISNULL(src.MobileNumber, i.MobileNumber), 
				i.NativeInventorName = ISNULL(src.NativeInventorName, i.NativeInventorName),
				i.POAddress1 = ISNULL(src.POAddress1, i.POAddress1), i.POAddress2 = ISNULL(src.POAddress2, i.POAddress2), 
				i.POAddress3 = ISNULL(src.POAddress3, i.POAddress3), i.POAddress4 = ISNULL(src.POAddress4, i.POAddress4), 
				i.POCity = ISNULL(src.POCity, i.POCity), i.POCountry = ISNULL(src.POCountry, i.POCountry), 
				i.POState = ISNULL(src.POState, i.POState), i.POZipCode = ISNULL(src.POZipCode, i.POZipCode), 
				i.PhoneNumber = ISNULL(src.PhoneNumber, i.PhoneNumber), 
				i.Remarks = ISNULL(i.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''), 
				i.EmployeeID = ISNULL(src.EmployeeID, i.EmployeeID), i.WebSite = ISNULL(src.WebSite, i.WebSite),
				i.UpdatedBy = @CreatedBy, i.LastUpdate = @ImportDate
			From tblPatInventor i
			Inner Join #tmpDataImportList src on i.LastName = src.LastName and ISNULL(i.FirstName, '') = src.FirstName_ and ISNULL(i.MiddleInitial, '') = src.MiddleInitial_
				Where --Exists(Select 1 From tblPatInventor dtn Where dtn.LastName=src.LastName and ISNULL(dtn.FirstName,'')=src.FirstName_ and ISNULL(dtn.MiddleInitial,'')=src.MiddleInitial_) And 
					Not Exists(Select * From (Select LastName,FirstName_,MiddleInitial_,Max(RowNo) as MaxRowNo From #dupes group by LastName,FirstName_,MiddleInitial_) dupes Where dupes.LastName=src.LastName and dupes.FirstName_=src.FirstName_ and dupes.MiddleInitial_=src.MiddleInitial_ and dupes.MaxRowNo=src.RowNo) 
        
			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit tran
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch 
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_TmkAction]    Script Date: 2/14/2024 3:55:32 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_TmkAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_TmkAction]    Script Date: 2/14/2024 3:55:40 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_TmkAction]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_TmkAction]    Script Date: 2/14/2024 3:55:40 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_TmkAction] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[ResponsibleAttorney] [nvarchar](5) NULL,
	[Remarks] [nvarchar](max) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_TmkAction]    Script Date: 2/14/2024 3:55:32 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


create PROCEDURE [dbo].[procDataUpdate_TmkAction] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_TmkAction readonly		
) 
As 


If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_TmkAction 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @GenDueDate bit
	Declare @DueDateCutOff datetime
	Declare @ActiveOnly bit
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @CaseNumberLabel varchar(50)
		
	Begin Try
		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @GenDueDate=case when JSON_VALUE(@Options,'$.GenDueDate')= 'true' then 1 else 0 end
		Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
		Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

		Update #tmpDataImportList Set SubCase=isnull(SubCase,'')

		Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='TMS' and OptionSubKey='LabelCaseNumber'

		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
		--Left Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase
		--Where tmk.TmkId is null

		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select  @ImportId,2, FormatMessage('Responsible Attorney is not on file: %s',list.ResponsibleAttorney),list.RowNo+1 From #tmpDataImportList list 
		--Where list.ResponsibleAttorney > '' and Not Exists(Select 1 From tblAttorney atty Where atty.Attorney=list.ResponsibleAttorney)

	   
		--If Exists(Select 1 From @tmpError)
		--Begin
		--	Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		--	Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
		--	RaisError('Validation issues: 1',12,1)
		--	Return
		--End		     

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin

			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
				Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
	    
			Else If @EntityFilterType=2
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
				Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			End
		
			Else If @EntityFilterType=3
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
				Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
			End
			   
           
			Else If @EntityFilterType=4
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
				Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
							Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
				Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
				Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
				Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to update record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber 
				Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter  issues',12,1)
				Return
			End		

		End

		-- log duplicate entries
		Select CaseNumber,Country, SubCase, ActionType, BaseDate, Count(*) as DupeCount Into #tmpDataImportDupes 
		From #tmpDataImportList 
		Group By CaseNumber,Country, SubCase, ActionType, BaseDate 
		Having Count(*) > 1

		Select tmp.CaseNumber,tmp.Country, tmp.SubCase, tmp.ActionType, tmp.BaseDate,list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase=list.SubCase 
			and tmp.ActionType=list.ActionType and tmp.BaseDate=list.BaseDate

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s',dupes.CaseNumber, dupes.Country, dupes.SubCase, dupes.ActionType, Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-')),dupes.MaxRowNo+1 From  
				(Select CaseNumber,	Country, SubCase, ActionType, BaseDate, Max(RowNo) as MaxRowNo From #dupes 
				group by CaseNumber, Country, SubCase, ActionType, BaseDate) dupes

			RaisError('Duplicate Entry',12,1)
			return
		End	

		If (@IgnoreOrphans=0) 
		Begin
			Declare @WithError bit
	    
			If Exists(Select 1 From #tmpDataImportList list Where Not Exists(Select 1 From tblTmkActionDue due
						Where due.CaseNumber=list.CaseNumber and due.Country=list.Country and due.SubCase=list.SubCase 
							and due.ActionType=list.ActionType and due.BaseDate=list.BaseDate))
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select @ImportId,4, FormatMessage('Record doesn''t exist in the database: %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.ActionType, 
				Replace(Convert(Char(11), dupes.BaseDate, 113),' ', '-')),dupes.RowNo+1 From 
				(Select CaseNumber, Country, SubCase, ActionType, BaseDate, RowNo From #tmpDataImportList  list   
				Where Not Exists(Select 1 From tblTmkActionDue due
					Where due.CaseNumber=list.CaseNumber and due.Country=list.Country and due.SubCase=list.SubCase 
						and due.ActionType=list.ActionType and due.BaseDate=list.BaseDate)
				) dupes
				Set @WithError=1
			End	  

			If (@WithError=1) 
			Begin
				RaisError('Entry doesn''t exist',12,1)
				return
			End	     
		End
   
		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
		
		Begin Tran
			
			SELECT ad.ActId, ad.ResponseDate INTO #tmpActGen
			FROM tblTmkActionDue ad 
			INNER JOIN #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.Country = src.Country and ad.SubCase = src.SubCase 
												and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			WHERE (ad.ResponseDate Is Null AND src.ResponseDate Is Not Null) OR (ad.ResponseDate Is Not Null AND src.ResponseDate Is Null) OR ad.ResponseDate <> src.ResponseDate
			AND Not Exists(Select * From (Select CaseNumber, Country, SubCase, ActionType, BaseDate, Max(RowNo) as MaxRowNo From #dupes 
									group by CaseNumber, Country, SubCase, ActionType, BaseDate) dupes 
									Where dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase 
									and dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.MaxRowNo=src.RowNo)

			Declare @ActIds as TVP_ActGen

			Update ad
			Set
				ad.ResponseDate = ISNULL(src.ResponseDate, ad.ResponseDate),
				ad.ResponsibleID = ISNULL(respAtty.AttorneyId, ad.ResponsibleID),
				ad.Remarks = ISNULL(ad.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''),
				ad.UpdatedBy = @CreatedBy,
				ad.LastUpdate = @ImportDate	
			Output inserted.ActId Into @ActIds (ActId)
			From tblTmkActionDue ad
			Inner Join #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.Country = src.Country and ad.SubCase = src.SubCase 
												and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate			
			Left Join tblAttorney respAtty on respAtty.Attorney=src.ResponsibleAttorney		
			Where Not Exists(Select * From (Select CaseNumber,	Country, SubCase, ActionType, BaseDate,Max(RowNo) as MaxRowNo From #dupes 
									group by CaseNumber, Country, SubCase, ActionType, BaseDate) dupes 
									Where dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase 
									and dupes.ActionType=src.ActionType and dupes.BaseDate=src.BaseDate and dupes.MaxRowNo=src.RowNo)		
			
			--Close outstanding due dates
			UPDATE dd
			SET dd.DateTaken = ISNULL(src.ResponseDate, dd.DateTaken)
			FROM tblTmkDueDate dd
			INNER JOIN @ActIds Ids ON dd.ActId = Ids.ActId
			INNER JOIN tblTmkActionDue ad on Ids.ActId = ad.ActId
			INNER JOIN #tmpDataImportList src on ad.CaseNumber = src.CaseNumber and ad.Country = src.Country and ad.SubCase = src.SubCase 
											and ad.ActionType = src.ActionType and ad.BaseDate = src.BaseDate
			WHERE dd.DateTaken IS NULL AND src.ResponseDate IS NOT NULL

			If @GenDueDate=1 
			Begin
				DELETE tmp
				FROM @ActIds tmp 
				RIGHT JOIN #tmpActGen src ON tmp.ActId = src.ActId
				WHERE src.ActId IS NULL

				UPDATE tmp
				SET tmp.OldResponseDate = act.ResponseDate
				FROM @ActIds tmp
				INNER JOIN #tmpActGen act ON tmp.ActId = act.ActId							

				If @ActiveOnly=1
					Delete Ids 
					From @ActIds Ids Where Not 
						Exists(Select 1 From tblTmkTrademark tmk 
								Inner Join tblTmkTrademarkStatus st on st.TrademarkStatus=tmk.TrademarkStatus 
								Inner Join tblTmkActionDue ad on tmk.TmkId = ad.TmkId
								Where ad.ActId=Ids.ActId and st.ActiveSwitch=1)

				If Exists(Select 1 From @ActIds)
				Begin		
					exec procTmkAction_Gen_FollowUp @ActIds=@ActIds, @DueDateCutOff = @DueDateCutOff, @UserId = @CreatedBy
				End
			End			

			Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Updated', Error='' Where ImportId=@ImportId

		Commit Tran

	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Update Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
	End Catch
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_Trademark]    Script Date: 2/14/2024 3:56:16 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Trademark]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Trademark]    Script Date: 2/14/2024 3:56:22 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Trademark]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Trademark]    Script Date: 2/14/2024 3:56:22 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Trademark] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NULL,
	[MarkType] [nvarchar](25) NULL,
	[TrademarkName] [nvarchar](100) NULL,
	[TrademarkStatus] [nvarchar](20) NULL,
	[TrademarkStatusDate] [datetime2](7) NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[ClientCode] [nvarchar](10) NULL,
	[ClientName] [nvarchar](60) NULL,
	[ClientReference] [nvarchar](20) NULL,
	[AgentCode] [nvarchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[IntentToUse] [bit] NULL,
	[AllowanceDate] [datetime2](7) NULL,
	[PriorityDate] [datetime2](7) NULL,
	[PriorityNumber] [varchar](20) NULL,
	[PriorityCountry] [varchar](5) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[RegistrationNumber] [nvarchar](20) NULL,
	[RegistrationDate] [datetime2](7) NULL,
	[LastRenewalDate] [datetime2](7) NULL,
	[NextRenewalDate] [datetime2](7) NULL,
	[Remarks] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[LastRenewalNumber] [nvarchar](20) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[CustomField1] [nvarchar](max) NULL,
	[CustomField2] [nvarchar](max) NULL,
	[CustomField3] [nvarchar](max) NULL,
	[CustomField4] [datetime2](7) NULL,
	[CustomField5] [datetime2](7) NULL,
	[CustomField6] [bit] NULL,
	[OtherReferenceNumber] [varchar](25) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_Trademark]    Script Date: 2/14/2024 3:56:16 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[procDataUpdate_Trademark] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataUpdate_Trademark readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataUpdate_Trademark 
	Select * From @Structure
End

Else If @Action=1
Begin
	Declare @IgnoreOrphans bit
	Declare @GenCountryLaw bit
	Declare @DueDateCutOff datetime
	Declare @ActiveOnly bit
	Declare @ImportDate datetime
	Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
	Declare @RowCount int
	Declare @TmkRowCount int

	Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

	Begin Try

		Set @ImportDate=getdate()
		Set @IgnoreOrphans=case when JSON_VALUE(@Options,'$.IgnoreOrphans') = 'true' then 1 else 0 end
		Set @GenCountryLaw=case when JSON_VALUE(@Options,'$.GenCountryLaw')= 'true' then 1 else 0 end
		Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
		Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

		--Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
		Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

		--update entity codes if only name is specified
		Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''
		Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''   	   
		Update tmp  Set tmp.Attorney1Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney1Name=atty.AttorneyName Where tmp.Attorney1Code is null or tmp.Attorney1Code=''
		Update tmp  Set tmp.Attorney2Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney2Name=atty.AttorneyName Where tmp.Attorney2Code is null or tmp.Attorney2Code=''
		Update tmp  Set tmp.Attorney3Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney3Name=atty.AttorneyName Where tmp.Attorney3Code is null or tmp.Attorney3Code=''
		Update tmp  Set tmp.Attorney4Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney4Name=atty.AttorneyName Where tmp.Attorney4Code is null or tmp.Attorney4Code=''
		Update tmp  Set tmp.Attorney5Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney5Name=atty.AttorneyName Where tmp.Attorney5Code is null or tmp.Attorney5Code=''
		Update tmp  Set tmp.MarkType=null From #tmpDataImportList tmp Where tmp.MarkType=''

		/* Validation  */
		If Exists(Select 1 From tblCPiSystems Where SystemType='T' and IsRespOfficeOn=1) 
		Begin
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,2, 'Resp Office is not on file',RowNo+1 From #tmpDataImportList
			Where RespOffice is null or  RespOffice 
			Not In(
			Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Trademark' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99)  and username like @CreatedBy + '%')
			Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username like @CreatedBy + '%')
			)
		End
	   
		--Trademark Level
		--1. validate country, casetype, and trademarkstatus
		--Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		--Select @ImportId,2, FormatMessage('Country is not on file: %s',list.Country),list.RowNo+1 From #tmpDataImportList list 
		--Where Not Exists(Select 1 From tblTmkCountry ctry Where ctry.Country=list.Country)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select @ImportId,2, FormatMessage('Priority Country is not on file: %s',list.PriorityCountry),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblTmkCountry ctry Where ctry.Country=list.PriorityCountry)
		and list.PriorityCountry is not null and list.PriorityCountry <> ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblTmkCaseType cType Where cType.CaseType=list.CaseType)
		and list.CaseType is not null and list.CaseType <> ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, FormatMessage('Country and Case Type is not valid: %s, %s',list.Country, list.CaseType),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblTmkCountryLaw cLaw Where cLaw.Country=list.Country and cLaw.CaseType=list.CaseType)
		and list.CaseType is not null and list.CaseType <> '' and list.Country is not null and list.Country <> ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select @ImportId,2, FormatMessage('Trademark Status is not on file: %s',list.TrademarkStatus),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblTmkTrademarkStatus st Where st.TrademarkStatus=list.TrademarkStatus)
		and list.TrademarkStatus is not null and list.TrademarkStatus <> ''
	   	   
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select @ImportId,2, FormatMessage('Mark Type is not on file: %s',list.MarkType),list.RowNo+1 From #tmpDataImportList list 
		Where Not Exists(Select 1 From tblTmkMarkType st Where st.MarkType=list.MarkType) And list.MarkType is not null
		and list.MarkType is not null and list.MarkType <> ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (ClientCode is null or ClientCode='') and ClientName > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (AgentCode is null or AgentCode='') and AgentName > ''
			   
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney1Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney1Code is null or Attorney1Code='') and Attorney1Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney2Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney2Code is null or Attorney2Code='') and Attorney2Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney3Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney3Code is null or Attorney3Code='') and Attorney3Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney4Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney4Code is null or Attorney4Code='') and Attorney4Name > ''

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select  @ImportId,2, 'Attorney5Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
		Where (Attorney5Code is null or Attorney5Code='') and Attorney5Name > ''

		If Exists(Select 1 From @tmpError)
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			RaisError('Validation issues: 1',12,1)
			Return
		End		  

		-- Entity filter
		Declare @EntityFilterType int
		Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
		If (@EntityFilterType <> 0)
		Begin
			If @EntityFilterType=1
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Left Join tblClient cl on cl.Client=list.ClientCode
				Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
			End
	    
			Else If @EntityFilterType=2
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
				Left Join tblAgent ag on ag.Agent=list.AgentCode
				Where list.AgentCode is null or ag.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			End	
           
			Else If @EntityFilterType=4
			Begin
				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'Attorney 1, 2, 3, 4, or 5 must be specified',list.RowNo+1 From #tmpDataImportList list
				Where Attorney1Code is null and Attorney2Code is null and Attorney3Code is null and Attorney4Code is null and Attorney5Code is null

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney1Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney2Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney3Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney4Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

				Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
				Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
				Inner Join tblAttorney atty on atty.Attorney =list.Attorney5Code
				Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))
			End
		   
			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entity filter  issues',12,1)
				Return
			End		
		End		
	   
		-- log duplicate entries
		Select CaseNumber,Country,SubCase_, Count(*) as DupeCount Into #tmpDataImportDupes 
		From #tmpDataImportList Group By CaseNumber,Country,SubCase_ Having Count(*) > 1 

		Select tmp.CaseNumber,tmp.Country,tmp.SubCase_, list.RowNo Into #dupes 
		From #tmpDataImportDupes tmp 
		Inner Join #tmpDataImportList list On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase_=list.SubCase_

		-- abort if there are duplicates from incoming data
		-- can't have dupes since this is updating data	
		If Exists(Select 1 From #tmpDataImportDupes) 
		Begin
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s',CaseNumber,Country,SubCase_), dupes.RowNo+1 
			From  (Select CaseNumber,Country,SubCase_, RowNo From #dupes dupe Where Not Exists(Select 1 From
					(Select CaseNumber,Country,SubCase_, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,Country,SubCase_) noDupe
					Where dupe.CaseNumber=noDupe.CaseNumber and dupe.Country=noDupe.Country and dupe.SubCase_=noDupe.SubCase_ and dupe.RowNo=noDupe.MinRowNo)) dupes

			RaisError('Duplicate Entry',12,1)
			Return
		End

		If (@IgnoreOrphans=0) 
		Begin
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Entry doesn''t exist: %s, %s %s',CaseNumber,Country,SubCase_),RowNo+1 From #tmpDataImportList list
			Where Not Exists(Select 1 From (Select tmk.CaseNumber,tmk.Country, tmk.SubCase  From tblTmkTrademark tmk) existing 
							Where existing.CaseNumber=list.CaseNumber and existing.Country=list.Country And existing.SubCase=list.SubCase_)

			If Exists(Select 1 From @tmpError)
			Begin
				Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
				Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
				RaisError('Entry doesn''t exist',12,1)
			Return
			End	     
		End

		Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
		Begin Tran

			-- auto add aux tables
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney1Code,Attorney1Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney1Code,Attorney1Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)
	   
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney2Code,Attorney2Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney2Code,Attorney2Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)
	   
			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney3Code,Attorney3Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney3Code,Attorney3Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney4Code,Attorney4Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney4Code,Attorney4Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney5Code,Attorney5Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

			Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Attorney5Code,Attorney5Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From #tmpDataImportList Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

			Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
			Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

			Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

			Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
			From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
			Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
			Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)

			Declare @TmkIds as TVP_TmkActGen
			Update tmk
			Set
				tmk.CaseType = ISNULL(src.CaseType, tmk.CaseType),
				tmk.TrademarkName = ISNULL(src.TrademarkName, tmk.TrademarkName),
				tmk.MarkType = ISNULL(src.MarkType, tmk.MarkType),
				tmk.TrademarkStatus = ISNULL(src.TrademarkStatus, tmk.TrademarkStatus),
				tmk.TrademarkStatusDate = ISNULL(src.TrademarkStatusDate, tmk.TrademarkStatusDate),
				tmk.Attorney1ID = ISNULL(atty1.AttorneyId, tmk.Attorney1ID),
				tmk.Attorney2ID = ISNULL(atty2.AttorneyId, tmk.Attorney2ID),
				tmk.Attorney3ID = ISNULL(atty3.AttorneyId, tmk.Attorney3ID),
				tmk.Attorney4ID = ISNULL(atty4.AttorneyId, tmk.Attorney4ID),
				tmk.Attorney5ID = ISNULL(atty5.AttorneyId, tmk.Attorney5ID),
				tmk.ClientID = ISNULL(cl.ClientId, tmk.ClientID),
				tmk.ClientRef = ISNULL(src.ClientReference, tmk.ClientRef),
				tmk.AgentID = ISNULL(ag.AgentId, tmk.AgentID),
				tmk.AgentRef = ISNULL(src.AgentReference, tmk.AgentRef),
				tmk.IntentToUse = ISNULL(src.IntentToUse, tmk.IntentToUse),
				tmk.AllowanceDate = ISNULL(src.AllowanceDate, tmk.AllowanceDate),
				tmk.PriCountry = ISNULL(src.PriorityCountry, tmk.PriCountry),
				tmk.PriNumber = ISNULL(src.PriorityNumber, tmk.PriNumber),
				tmk.PriDate = ISNULL(src.PriorityDate, tmk.PriDate),
				tmk.AppNumber = ISNULL(src.ApplicationNumber, tmk.AppNumber),
				tmk.FilDate = ISNULL(src.FilingDate, tmk.FilDate),
				tmk.PubNumber = ISNULL(src.PublicationNumber, tmk.PubNumber),
				tmk.PubDate = ISNULL(src.PublicationDate, tmk.PubDate),
				tmk.RegNumber = ISNULL(src.RegistrationNumber, tmk.RegNumber),
				tmk.RegDate = ISNULL(src.RegistrationDate, tmk.RegDate),
				tmk.LastRenewalDate = ISNULL(src.LastRenewalDate, tmk.LastRenewalDate),
				tmk.NextRenewalDate = ISNULL(src.NextRenewalDate, tmk.NextRenewalDate),
				tmk.Remarks = ISNULL(tmk.Remarks, '') + CHAR(13)+CHAR(10)+ ISNULL(src.Remarks, ''),			 
				tmk.RespOffice = ISNULL(src.RespOffice, tmk.RespOffice),
				tmk.LastRenewalNumber = ISNULL(src.LastRenewalNumber, tmk.LastRenewalNumber),
				tmk.OldCaseNumber = ISNULL(src.OldCaseNumber, tmk.OldCaseNumber),
				tmk.ParentAppNumber = ISNULL(src.ParentApplicationNumber, tmk.ParentAppNumber),
				tmk.ParentFilDate = ISNULL(src.ParentFilingDate, tmk.ParentFilDate),	
				tmk.CustomField1 = ISNULL(src.CustomField1, tmk.CustomField1),
				tmk.CustomField2 = ISNULL(src.CustomField2, tmk.CustomField2),
				tmk.CustomField3 = ISNULL(src.CustomField3, tmk.CustomField3),
				tmk.CustomField4 = ISNULL(src.CustomField4, tmk.CustomField4),
				tmk.CustomField5 = ISNULL(src.CustomField5, tmk.CustomField5),
				tmk.CustomField6 = ISNULL(src.CustomField6, tmk.CustomField6),
				tmk.UpdatedBy = @CreatedBy,
				tmk.LastUpdate = @ImportDate 
			Output inserted.TmkId Into @TmkIds (TmkId)
			From tblTmkTrademark tmk
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) src
				On tmk.CaseNumber = src.CaseNumber and tmk.Country = src.Country and tmk.SubCase = src.SubCase_
			Left Join tblAttorney atty1 on atty1.Attorney=src.Attorney1Code
			Left Join tblAttorney atty2 on atty2.Attorney=src.Attorney2Code
			Left Join tblAttorney atty3 on atty3.Attorney=src.Attorney3Code
			Left Join tblAttorney atty4 on atty4.Attorney=src.Attorney4Code
			Left Join tblAttorney atty5 on atty5.Attorney=src.Attorney5Code
			Left Join tblClient cl on cl.Client=src.ClientCode
			Left Join tblAgent ag on ag.Agent=src.AgentCode
			Where src.RowNum=1 
			--And Exists(Select 1 From tblTmkTrademark Where CaseNumber=tmk.CaseNumber and Country=tmk.Country and SubCase=tmk.SubCase_)
       
			Set @TmkRowCount=@@RowCount

			If @GenCountryLaw=1 
			Begin
				If @ActiveOnly=1
					Delete Ids From @TmkIds Ids Where Not 
					Exists(Select 1 From tblTmkTrademark tmk Inner Join tblTmkTrademarkStatus st on st.TrademarkStatus=tmk.TrademarkStatus Where tmk.TmkId=Ids.TmkId and st.ActiveSwitch=1)

				If Exists(Select 1 From @TmkIds)
				Begin
					Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'ScrAdd', @DueDateCutOff = @DueDateCutOff, @CreatedBy = @CreatedBy
					Update tmk Set tmk.NextRenewalDate = ren.DueDate From tblTmkTrademark tmk Inner Join @TmkIds tmp on tmp.TmkId=tmk.TmkId
					Inner Join(Select ad.TmkId, Min(DueDate) as DueDate From tbltmkDueDate dd Inner Join tblTmkActionDue ad on ad.ActId=dd.ActId 
					Inner Join @TmkIds tmp on tmp.TmkId=ad.TmkId Where dd.Indicator='Ren/Due' Group By ad.TmkId) ren on ren.TmkId=tmk.TmkId
					Where tmk.NextRenewalDate is null
				End
			End
	   
	  
			Update tblDataImportHistory Set NoOfRecordsImported=@TmkRowCount,Status='Updated',Error='' Where ImportId=@ImportId
		Commit Tran
		
	End Try
	Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

		Declare @lineNumber varchar(10)
		Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
		Set @procedureName = isnull(error_procedure(),'')

		Declare @msg varchar(max)
		Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
			Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Update Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)

	End Catch   
End
GO



/****** Object:  StoredProcedure [dbo].[procDataUpdate_Trademark_ClientMatter]    Script Date: 2/14/2024 3:57:05 PM ******/
DROP PROCEDURE [dbo].[procDataUpdate_Trademark_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Trademark_ClientMatter]    Script Date: 2/14/2024 3:57:10 PM ******/
DROP TYPE [dbo].[TVP_DataUpdate_Trademark_ClientMatter]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataUpdate_Trademark_ClientMatter]    Script Date: 2/14/2024 3:57:10 PM ******/
CREATE TYPE [dbo].[TVP_DataUpdate_Trademark_ClientMatter] AS TABLE(
	[ClientCode] [nvarchar](10) NOT NULL,
	[ClientName] [nvarchar](60) NULL,
	[MatterNumber] [nvarchar](14) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CaseType] [varchar](3) NULL,
	[MarkType] [nvarchar](25) NULL,
	[TrademarkName] [nvarchar](100) NULL,
	[TrademarkStatus] [nvarchar](20) NULL,
	[TrademarkStatusDate] [datetime2](7) NULL,
	[Attorney1Code] [varchar](5) NULL,
	[Attorney2Code] [varchar](5) NULL,
	[Attorney3Code] [varchar](5) NULL,
	[Attorney4Code] [varchar](5) NULL,
	[Attorney5Code] [varchar](5) NULL,
	[Attorney1Name] [nvarchar](60) NULL,
	[Attorney2Name] [nvarchar](60) NULL,
	[Attorney3Name] [nvarchar](60) NULL,
	[Attorney4Name] [nvarchar](60) NULL,
	[Attorney5Name] [nvarchar](60) NULL,
	[ClientReference] [nvarchar](20) NULL,
	[AgentCode] [nvarchar](10) NULL,
	[AgentName] [nvarchar](60) NULL,
	[AgentReference] [nvarchar](20) NULL,
	[IntentToUse] [bit] NULL,
	[AllowanceDate] [datetime2](7) NULL,
	[PriorityDate] [datetime2](7) NULL,
	[PriorityNumber] [varchar](20) NULL,
	[PriorityCountry] [varchar](5) NULL,
	[ApplicationNumber] [nvarchar](20) NULL,
	[FilingDate] [datetime2](7) NULL,
	[PublicationNumber] [nvarchar](20) NULL,
	[PublicationDate] [datetime2](7) NULL,
	[RegistrationNumber] [nvarchar](20) NULL,
	[RegistrationDate] [datetime2](7) NULL,
	[LastRenewalDate] [datetime2](7) NULL,
	[NextRenewalDate] [datetime2](7) NULL,
	[Remarks] [nvarchar](max) NULL,
	[OldCaseNumber] [nvarchar](25) NULL,
	[RespOffice] [nvarchar](10) NULL,
	[LastRenewalNumber] [nvarchar](20) NULL,
	[ParentApplicationNumber] [nvarchar](20) NULL,
	[ParentFilingDate] [datetime2](7) NULL,
	[CustomField1] [nvarchar](max) NULL,
	[CustomField2] [nvarchar](max) NULL,
	[CustomField3] [nvarchar](max) NULL,
	[CustomField4] [datetime2](7) NULL,
	[CustomField5] [datetime2](7) NULL,
	[CustomField6] [bit] NULL,
	[OtherReferenceNumber] [varchar](25) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataUpdate_Trademark_ClientMatter]    Script Date: 2/14/2024 3:57:05 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



create PROCEDURE [dbo].[procDataUpdate_Trademark_ClientMatter] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_DataUpdate_Trademark_ClientMatter readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataUpdate_Trademark_ClientMatter 
   Select * From @Structure
End

Else If @Action=1
Begin
   
   Declare @Divider Varchar
   Select @Divider = OptionValue From tblPubOptions Where OptionKey='TMS' AND OptionSubKey = 'ClientMatter_Divider' 

   Declare @Trademark as TVP_DataUpdate_Trademark
   Select ClientCode + @Divider + MatterNumber As CaseNumber, * Into #tmp  From @List

   Declare @Fields as varchar(max);
   Set @Fields = '';
		  Select @Fields = concat(@Fields, stru.ColumnName + ',' )  from 
				 (Select ColumnName From vwDataImportTypeColumns Where TableType='TVP_DataUpdate_Trademark') stru
   Set @Fields = Substring(@Fields,1,len(@Fields)-1)
   Declare @Sql varchar(max)

   Set @Fields = @Fields + ',cpi_rowno'

   Set @Sql = 'Select ' + @Fields + ' From #tmp'
   Insert Into @Trademark
   Exec(@Sql)

   exec procDataUpdate_Trademark 
        @Action=1,
		@ImportId=@ImportId,
		@Options=@Options,
		@CreatedBy=@CreatedBy,
		@List=@Trademark

End
GO


/****** Object:  StoredProcedure [dbo].[procGmCostImport]    Script Date: 2/14/2024 4:16:23 PM ******/
DROP PROCEDURE [dbo].[procGmCostImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_GMCostImport]    Script Date: 2/14/2024 4:16:31 PM ******/
DROP TYPE [dbo].[TVP_GMCostImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_GMCostImport]    Script Date: 2/14/2024 4:16:31 PM ******/
CREATE TYPE [dbo].[TVP_GMCostImport] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CostType] [nvarchar](30) NOT NULL,
	[InvoiceDate] [datetime2](7) NOT NULL,
	[InvoiceNumber] [nvarchar](50) NOT NULL,
	[PayDate] [datetime2](7) NULL,
	[InvoiceAmount] [money] NULL,
	[AgentCode] [varchar](10) NULL,
	[Remarks] [nvarchar](max) NULL,
	[CurrencyType] [nvarchar](3) NULL,
	[ExchangeRate] [float] NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procGmCostImport]    Script Date: 2/14/2024 4:16:23 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO






CREATE       PROCEDURE [dbo].[procGmCostImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_GMCostImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_GMCostImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  

   Update tblGMCostImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpGMCostImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpGMCostImportList  from @List 
   
	   UPDATE #tmpGMCostImportList
	   SET CurrencyType = 'USD'
	   WHERE CurrencyType IS NULL OR CurrencyType LIKE ''

	   /* Validation  */	   
	   --1. Check for required fields: CaseNumber, CostType, InvoiceDate, and InvoiceNumber 
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Cost Type, Invoice Date, or Invoice Number is empty',RowNo+1 From #tmpGMCostImportList
			Where (CaseNumber is null or CaseNumber = '') OR (CostType is null or CostType = '') OR (InvoiceDate is null) OR (InvoiceNumber is null or InvoiceNumber = '')			   

	   --2. validate currency type
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Currency type is not on file: %s',list.CurrencyType),list.RowNo+1 From #tmpGMCostImportList list 
	   Where Not Exists(Select 1 From tblCurrencyType ct Where ct.CurrencyType=list.CurrencyType)

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblGMCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select CaseNumber,SubCase_,CostType, InvoiceNumber, InvoiceDate, Count(*) as DupeCount Into #tmpGMCostImportDupes From #tmpGMCostImportList 
			 Group By CaseNumber,SubCase_,CostType, InvoiceNumber, InvoiceDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.SubCase_, tmp.CostType, tmp.InvoiceNumber, tmp.InvoiceDate, list.RowNo Into #dupes 
		From #tmpGMCostImportDupes tmp 
		Inner Join #tmpGMCostImportList list On tmp.CaseNumber=list.CaseNumber 												
												and tmp.SubCase_=list.SubCase_ 
												and tmp.CostType=list.CostType 
												and tmp.InvoiceNumber=list.InvoiceNumber
												and tmp.InvoiceDate=list.InvoiceDate

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpGMCostImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s',CaseNumber,SubCase_,CostType, 
					Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),dupes.RowNo+1 
			From  (Select CaseNumber,SubCase_,CostType, InvoiceDate, InvoiceNumber,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select CaseNumber,SubCase_,CostType, InvoiceDate, InvoiceNumber,Min(RowNo) As MinRowNo 
												From #dupes group by CaseNumber,SubCase_,CostType, InvoiceDate, InvoiceNumber) noDupe
										Where dupe.CaseNumber=noDupe.CaseNumber 											
											and dupe.SubCase_=noDupe.SubCase_ 
											and dupe.CostType=noDupe.CostType 
											and dupe.InvoiceDate=noDupe.InvoiceDate 
											and dupe.InvoiceNumber=noDupe.InvoiceNumber 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s',CaseNumber,SubCase_,CostType, 
					 Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),RowNo+1 
				From #tmpGMCostImportList list
				Where Exists(Select 1 From (Select mat.CaseNumber, mat.SubCase,ct.CostType, ct.InvoiceDate, ct.InvoiceNumber
											From tblGMMatter mat 
												Inner Join tblGMCostTracking ct On mat.MatId=ct.MatId) existing 
								Where existing.CaseNumber=list.CaseNumber 
								And existing.SubCase=list.SubCase_ 
								And existing.CostType=list.CostType 
								and existing.InvoiceDate=list.InvoiceDate
								and existing.InvoiceNumber=list.InvoiceNumber
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblGMCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		  
	   End


	   --Records from import list match with existing main record
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('No existing entry: %s, %s',list.CaseNumber,list.SubCase_),RowNo+1 
				From #tmpGMCostImportList list
				Left Join tblGMMatter mat ON list.CaseNumber = mat.CaseNumber AND list.SubCase_ = mat.SubCase
				Where mat.CaseNumber IS NULL AND mat.SubCase IS NULL
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblGMCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Missing Entry',12,1)
			 Return
		  End
		  

   
	   Begin Tran

	   -- auto add aux tables  
		Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpGMCostImportList 
				Where AgentCode is not null and AgentCode <> '' And Not Exists(Select 1 From tblAgent Where tblAgent.Agent=#tmpGMCostImportList.AgentCode)
	
		Insert Into tblGMCostType(CostType,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate,DefaultCost) 
			Select Distinct CostType, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate, 0.00  
			From #tmpGMCostImportList 
			  Where CostType is not null and CostType <> '' And Not Exists(Select 1 From tblGMCostType Where tblGMCostType.CostType=#tmpGMCostImportList.CostType)
	 
       
	   --Append to tblGMCostTracking	  

	   Insert Into tblGMCostTracking
	       (MatId,CaseNumber,SubCase,
			CostType,InvoiceDate,InvoiceNumber,PayDate,InvoiceAmount,AgentID,Remarks,ExchangeRate,CurrencyType,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate)         
		   
			Select 
				mat.MatId,mat.CaseNumber,mat.SubCase,
				ct.CostType,cost.InvoiceDate,cost.InvoiceNumber,cost.PayDate,ISNULL(cost.InvoiceAmount, 0.00),ag.AgentID,cost.Remarks,ISNULL(cost.ExchangeRate,1), cost.CurrencyType,
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By CaseNumber,SubCase_,CostType,InvoiceDate,InvoiceNumber Order By RowNo) as RowNum 
						From #tmpGMCostImportList) cost
				Inner Join tblGMMatter mat on mat.CaseNumber=cost.CaseNumber and  mat.SubCase=cost.SubCase_
				Left Join tblAgent ag on ag.Agent=cost.AgentCode
				Left Join tblGMCostType ct on ct.CostType=cost.CostType
				Where cost.CostType is not null 
					and cost.InvoiceDate is not null 
					and cost.InvoiceNumber is not null 
					and cost.RowNum = 1 And Not Exists(Select 1 From tblGMCostTracking 
																Where CaseNumber=cost.CaseNumber 																
																and SubCase=cost.SubCase_ 
																and CostType=cost.CostType 
																and InvoiceDate=cost.InvoiceDate
																and InvoiceNumber=cost.InvoiceNumber);
       Set @RowCount=@@RowCount     

		Update tblGMCostImportHistory Set NoOfRecordsImported=@RowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		Update tblGMCostImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procPatCostImport]    Script Date: 2/14/2024 4:17:39 PM ******/
DROP PROCEDURE [dbo].[procPatCostImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_PatCostImport]    Script Date: 2/14/2024 4:17:48 PM ******/
DROP TYPE [dbo].[TVP_PatCostImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_PatCostImport]    Script Date: 2/14/2024 4:17:48 PM ******/
CREATE TYPE [dbo].[TVP_PatCostImport] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CostType] [nvarchar](30) NOT NULL,
	[InvoiceDate] [datetime2](7) NOT NULL,
	[InvoiceNumber] [nvarchar](50) NOT NULL,
	[PayDate] [datetime2](7) NULL,
	[InvoiceAmount] [money] NULL,
	[AgentCode] [varchar](10) NULL,
	[Remarks] [nvarchar](max) NULL,
	[CurrencyType] [nvarchar](3) NULL,
	[ExchangeRate] [float] NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procPatCostImport]    Script Date: 2/14/2024 4:17:39 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO





CREATE     PROCEDURE [dbo].[procPatCostImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_PatCostImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_PatCostImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  

   Update tblPatCostImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpPatCostImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpPatCostImportList  from @List 
	  
	   UPDATE #tmpPatCostImportList
	   SET CurrencyType = 'USD'
	   WHERE CurrencyType IS NULL OR CurrencyType LIKE ''

	   /* Validation  */	   
	   --1. Check for required fields: CaseNumber, Country, CostType, InvoiceDate, and InvoiceNumber 
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Cost Type, Invoice Date, or Invoice Number is empty',RowNo+1 From #tmpPatCostImportList
			Where (CaseNumber is null or CaseNumber = '') OR (Country is null or Country = '') OR (CostType is null or CostType = '') OR (InvoiceDate is null) OR (InvoiceNumber is null or InvoiceNumber = '')			   
	   
	   --2. validate currency type
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Currency type is not on file: %s',list.CurrencyType),list.RowNo+1 From #tmpPatCostImportList list 
	   Where Not Exists(Select 1 From tblCurrencyType ct Where ct.CurrencyType=list.CurrencyType)

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate, Count(*) as DupeCount Into #tmpPatCostImportDupes From #tmpPatCostImportList 
			 Group By CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_, tmp.CostType, tmp.InvoiceNumber, tmp.InvoiceDate, list.RowNo Into #dupes 
		From #tmpPatCostImportDupes tmp 
		Inner Join #tmpPatCostImportList list On tmp.CaseNumber=list.CaseNumber 
												and tmp.Country=list.Country 
												and tmp.SubCase_=list.SubCase_ 
												and tmp.CostType=list.CostType 
												and tmp.InvoiceNumber=list.InvoiceNumber
												and tmp.InvoiceDate=list.InvoiceDate

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpPatCostImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),dupes.RowNo+1 
			From  (Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,Min(RowNo) As MinRowNo 
												From #dupes group by CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber) noDupe
										Where dupe.CaseNumber=noDupe.CaseNumber 
											and dupe.Country=noDupe.Country 
											and dupe.SubCase_=noDupe.SubCase_ 
											and dupe.CostType=noDupe.CostType 
											and dupe.InvoiceDate=noDupe.InvoiceDate 
											and dupe.InvoiceNumber=noDupe.InvoiceNumber 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					 Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),RowNo+1 
				From #tmpPatCostImportList list
				Where Exists(Select 1 From (Select ca.CaseNumber,ca.Country, ca.SubCase,ct.CostType, ct.InvoiceDate, ct.InvoiceNumber
											From tblPatCountryApplication ca 
												Inner Join tblPatCostTracking ct On ca.AppId=ct.AppId) existing 
								Where existing.CaseNumber=list.CaseNumber 
								and existing.Country=list.Country 
								And existing.SubCase=list.SubCase_ 
								And existing.CostType=list.CostType 
								and existing.InvoiceDate=list.InvoiceDate
								and existing.InvoiceNumber=list.InvoiceNumber
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		   
	   End

	   --Records from import list match with existing main record
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('No existing entry: %s, %s %s',list.CaseNumber,list.Country,list.SubCase_),RowNo+1 
				From #tmpPatCostImportList list
				Left Join tblPatCountryApplication app ON list.CaseNumber = app.CaseNumber AND list.Country = app.Country AND list.SubCase_ = app.SubCase
				Where app.CaseNumber IS NULL AND app.Country IS NULL AND app.SubCase IS NULL
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Missing Entry',12,1)
			 Return
		  End
		  
   
	   Begin Tran

	   -- auto add aux tables  
		Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPatCostImportList 
				Where AgentCode is not null and AgentCode <> '' And Not Exists(Select 1 From tblAgent Where tblAgent.Agent=#tmpPatCostImportList.AgentCode)
	
		Insert Into tblPatCostType(CostType,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate,DefaultCost) 
			Select Distinct CostType, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate, 0.00  
			From #tmpPatCostImportList 
			  Where CostType is not null and CostType <> '' And Not Exists(Select 1 From tblPatCostType Where tblPatCostType.CostType=#tmpPatCostImportList.CostType)
	 
       
	   --Append to tblPatCostTracking

	   Insert Into tblPatCostTracking
	       (AppId,CaseNumber,Country,SubCase,
			CostType,InvoiceDate,InvoiceNumber,PayDate,InvoiceAmount,AgentID,Remarks,ExchangeRate,CurrencyType,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate)         
		   
			Select 
				ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,
				ct.CostType,cost.InvoiceDate,cost.InvoiceNumber,cost.PayDate,ISNULL(cost.InvoiceAmount, 0.00),ag.AgentID,cost.Remarks,ISNULL(cost.ExchangeRate,1), cost.CurrencyType,
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,CostType,InvoiceDate,InvoiceNumber Order By RowNo) as RowNum 
						From #tmpPatCostImportList) cost
				Inner Join tblPatCountryApplication ca on ca.CaseNumber=cost.CaseNumber and ca.Country=cost.Country and  ca.SubCase=cost.SubCase_
				Left Join tblAgent ag on ag.Agent=cost.AgentCode
				Left Join tblPatCostType ct on ct.CostType=cost.CostType
				Where cost.CostType is not null 
					and cost.InvoiceDate is not null 
					and cost.InvoiceNumber is not null 
					and cost.RowNum = 1 And Not Exists(Select 1 From tblPatCostTracking 
																Where CaseNumber=cost.CaseNumber 
																and Country=cost.Country 
																and SubCase=cost.SubCase_ 
																and CostType=cost.CostType 
																and InvoiceDate=cost.InvoiceDate
																and InvoiceNumber=cost.InvoiceNumber);
       Set @RowCount=@@RowCount     
				   
		Update tblPatCostImportHistory Set NoOfRecordsImported=@RowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		Update tblPatCostImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End
GO



/****** Object:  StoredProcedure [dbo].[procTmkCostImport]    Script Date: 2/14/2024 4:18:29 PM ******/
DROP PROCEDURE [dbo].[procTmkCostImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_TmkCostImport]    Script Date: 2/14/2024 4:18:39 PM ******/
DROP TYPE [dbo].[TVP_TmkCostImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_TmkCostImport]    Script Date: 2/14/2024 4:18:39 PM ******/
CREATE TYPE [dbo].[TVP_TmkCostImport] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[CostType] [nvarchar](30) NOT NULL,
	[InvoiceDate] [datetime2](7) NOT NULL,
	[InvoiceNumber] [nvarchar](50) NOT NULL,
	[PayDate] [datetime2](7) NULL,
	[InvoiceAmount] [money] NULL,
	[AgentCode] [varchar](10) NULL,
	[Remarks] [nvarchar](max) NULL,
	[CurrencyType] [nvarchar](3) NULL,
	[ExchangeRate] [float] NULL,
	[cpi_rowno] [int] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procTmkCostImport]    Script Date: 2/14/2024 4:18:29 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO






CREATE       PROCEDURE [dbo].[procTmkCostImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_TmkCostImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_TmkCostImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  

   Update tblTmkCostImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpTmkCostImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpTmkCostImportList  from @List 
   
	   UPDATE #tmpTmkCostImportList
	   SET CurrencyType = 'USD'
	   WHERE CurrencyType IS NULL OR CurrencyType LIKE ''

	   /* Validation  */	   
	   --1. Check for required fields: CaseNumber, Country, CostType, InvoiceDate, and InvoiceNumber 
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Cost Type, Invoice Date, or Invoice Number is empty',RowNo+1 From #tmpTmkCostImportList
			Where (CaseNumber is null or CaseNumber = '') OR (Country is null or Country = '') OR (CostType is null or CostType = '') OR (InvoiceDate is null) OR (InvoiceNumber is null or InvoiceNumber = '')			   

	   --2. validate currency type
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Currency type is not on file: %s',list.CurrencyType),list.RowNo+1 From #tmpTmkCostImportList list 
	   Where Not Exists(Select 1 From tblCurrencyType ct Where ct.CurrencyType=list.CurrencyType)

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblTmkCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate, Count(*) as DupeCount Into #tmpTmkCostImportDupes From #tmpTmkCostImportList 
			 Group By CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_, tmp.CostType, tmp.InvoiceNumber, tmp.InvoiceDate, list.RowNo Into #dupes 
		From #tmpTmkCostImportDupes tmp 
		Inner Join #tmpTmkCostImportList list On tmp.CaseNumber=list.CaseNumber 
												and tmp.Country=list.Country 
												and tmp.SubCase_=list.SubCase_ 
												and tmp.CostType=list.CostType 
												and tmp.InvoiceNumber=list.InvoiceNumber
												and tmp.InvoiceDate=list.InvoiceDate

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpTmkCostImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),dupes.RowNo+1 
			From  (Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,Min(RowNo) As MinRowNo 
												From #dupes group by CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber) noDupe
										Where dupe.CaseNumber=noDupe.CaseNumber 
											and dupe.Country=noDupe.Country 
											and dupe.SubCase_=noDupe.SubCase_ 
											and dupe.CostType=noDupe.CostType 
											and dupe.InvoiceDate=noDupe.InvoiceDate 
											and dupe.InvoiceNumber=noDupe.InvoiceNumber 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					 Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),RowNo+1 
				From #tmpTmkCostImportList list
				Where Exists(Select 1 From (Select tmk.CaseNumber,tmk.Country, tmk.SubCase,ct.CostType, ct.InvoiceDate, ct.InvoiceNumber
											From tblTmkTrademark tmk 
												Inner Join tblTmkCostTracking ct On tmk.TmkId=ct.TmkId) existing 
								Where existing.CaseNumber=list.CaseNumber 
								and existing.Country=list.Country 
								And existing.SubCase=list.SubCase_ 
								And existing.CostType=list.CostType 
								and existing.InvoiceDate=list.InvoiceDate
								and existing.InvoiceNumber=list.InvoiceNumber
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblTmkCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		  
	   End

	   --Records from import list match with existing main record
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('No existing entry: %s, %s %s',list.CaseNumber,list.Country,list.SubCase_),RowNo+1 
				From #tmpTmkCostImportList list
				Left Join tblTmkTrademark tmk ON list.CaseNumber = tmk.CaseNumber AND list.Country = tmk.Country AND list.SubCase_ = tmk.SubCase
				Where tmk.CaseNumber IS NULL AND tmk.Country IS NULL AND tmk.SubCase IS NULL
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblTmkCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Missing Entry',12,1)
			 Return
		  End

   
	   Begin Tran

	   -- auto add aux tables  
		Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpTmkCostImportList 
				Where AgentCode is not null and AgentCode <> '' And Not Exists(Select 1 From tblAgent Where tblAgent.Agent=#tmpTmkCostImportList.AgentCode)
	
		Insert Into tblTmkCostType(CostType,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate,DefaultCost) 
			Select Distinct CostType, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate, 0.00  
			From #tmpTmkCostImportList 
			  Where CostType is not null and CostType <> '' And Not Exists(Select 1 From tblTmkCostType Where tblTmkCostType.CostType=#tmpTmkCostImportList.CostType)
	 
       
	   --Append to tblTmkCostTracking	  

	   Insert Into tblTmkCostTracking
	       (TmkId,CaseNumber,Country,SubCase,
			CostType,InvoiceDate,InvoiceNumber,PayDate,InvoiceAmount,AgentID,Remarks,ExchangeRate,CurrencyType,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate)         
		   
			Select 
				tmk.TmkId,tmk.CaseNumber,tmk.Country,tmk.SubCase,
				ct.CostType,cost.InvoiceDate,cost.InvoiceNumber,cost.PayDate,ISNULL(cost.InvoiceAmount, 0.00),ag.AgentID,cost.Remarks,ISNULL(cost.ExchangeRate,1), cost.CurrencyType,
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,CostType,InvoiceDate,InvoiceNumber Order By RowNo) as RowNum 
						From #tmpTmkCostImportList) cost
				Inner Join tblTmkTrademark tmk on tmk.CaseNumber=cost.CaseNumber and tmk.Country=cost.Country and  tmk.SubCase=cost.SubCase_
				Left Join tblAgent ag on ag.Agent=cost.AgentCode
				Left Join tblTmkCostType ct on ct.CostType=cost.CostType
				Where cost.CostType is not null 
					and cost.InvoiceDate is not null 
					and cost.InvoiceNumber is not null 
					and cost.RowNum = 1 And Not Exists(Select 1 From tblTmkCostTracking 
																Where CaseNumber=cost.CaseNumber 
																and Country=cost.Country 
																and SubCase=cost.SubCase_ 
																and CostType=cost.CostType 
																and InvoiceDate=cost.InvoiceDate
																and InvoiceNumber=cost.InvoiceNumber);
       Set @RowCount=@@RowCount     

		Update tblTmkCostImportHistory Set NoOfRecordsImported=@RowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		Update tblTmkCostImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End
GO


/****** Object:  StoredProcedure [dbo].[procPrdProductImport]    Script Date: 2/14/2024 4:36:45 PM ******/
DROP PROCEDURE [dbo].[procPrdProductImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_PrdProductImport]    Script Date: 2/14/2024 4:37:00 PM ******/
DROP TYPE [dbo].[TVP_PrdProductImport]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_PrdProductImport]    Script Date: 2/14/2024 4:37:00 PM ******/
CREATE TYPE [dbo].[TVP_PrdProductImport] AS TABLE(
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL,
	[Description] [nvarchar](255) NULL,
	[Active] [bit] NULL,
	[ProductGroup] [nvarchar](25) NULL,
	[ProductCategory] [nvarchar](25) NULL,
	[Brand] [nvarchar](25) NULL,
	[Supplier] [nvarchar](100) NULL,
	[Manufacturer] [nvarchar](100) NULL,
	[Country] [nvarchar](50) NULL,
	[Year] [int] NULL,
	[SaleCountry] [nvarchar](50) NULL,
	[Q1] [money] NULL,
	[Q2] [money] NULL,
	[Q3] [money] NULL,
	[Q4] [money] NULL,
	[CurrencyType] [nvarchar](3) NULL,
	[cpi_rowno] [int] NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procPrdProductImport]    Script Date: 2/14/2024 4:36:45 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE         PROCEDURE [dbo].[procPrdProductImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_PrdProductImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_PrdProductImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @UpdateProducts bit
   Declare @UpdateSales bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  
   Declare @RowUpdated int = 0
   Declare @SaleCount int
   Declare @SaleUpdated int = 0

   Update tblPrdProductImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  
	   Set @UpdateProducts=case when JSON_VALUE(@Options,'$.UpdateProducts') = 'true' then 1 else 0 end	  
	   Set @UpdateSales=case when JSON_VALUE(@Options,'$.UpdateSales') = 'true' then 1 else 0 end	  

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(ProductName,'') as ProductName_  Into #tmpPrdProductImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(ProductName,'') as ProductName_  Into #tmpPrdProductImportList  from @List 
   
	   /* Validation  */	   
	   --1. Check for required fields: ProductCode
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Product Code is empty',RowNo+1 From #tmpPrdProductImportList
			Where (ProductCode is null or ProductCode = '')			   


	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblPrdProductImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select ProductCode, Count(*) as DupeCount Into #tmpPrdProductImportDupes From #tmpPrdProductImportList 
			 Group By ProductCode Having Count(*) > 1 

	   Select tmp.ProductCode, list.RowNo Into #dupes 
		From #tmpPrdProductImportDupes tmp 
		Inner Join #tmpPrdProductImportList list On tmp.ProductCode=list.ProductCode 

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0 AND @UpdateProducts=0 AND @UpdateSales=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpPrdProductImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s',ProductCode),dupes.RowNo+1 
			From  (Select ProductCode,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select ProductCode,Min(RowNo) As MinRowNo 
												From #dupes group by ProductCode) noDupe
										Where dupe.ProductCode=noDupe.ProductCode 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s',ProductCode),RowNo+1 
				From #tmpPrdProductImportList list
				Where Exists(Select 1 From (Select prd.ProductCode
											From tblPrdProduct prd) existing 
								Where existing.ProductCode=list.ProductCode 								
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPrdProductImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		  
	   End

   
	   Begin Tran

	   -- auto add product-aux tables  
		Insert Into tblPrdProductGroup(ProductGroup,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct ProductGroup, 'Added from Product import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPrdProductImportList 
				Where ProductGroup is not null and ProductGroup <> '' 
				And Not Exists(Select 1 From tblPrdProductGroup Where tblPrdProductGroup.ProductGroup=#tmpPrdProductImportList.ProductGroup)

		Insert Into tblPrdProductCategory(ProductCategory,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct ProductCategory, 'Added from Product import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPrdProductImportList 
				Where ProductCategory is not null and ProductCategory <> '' 
				And Not Exists(Select 1 From tblPrdProductCategory Where tblPrdProductCategory.ProductCategory=#tmpPrdProductImportList.ProductCategory)

		Insert Into tblPrdBrand(Brand,BrandType,[Remarks],CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Brand,'Product','Added from Product import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPrdProductImportList 
				Where Brand is not null and Brand <> '' 
				And Not Exists(Select 1 From tblPrdBrand Where tblPrdBrand.Brand=#tmpPrdProductImportList.Brand)	
		
	   
	   --Update tblPrdProduct where ProductCode matches with existing ones
	   If (@UpdateProducts=1)
	   Begin
			Update tblPrdProduct
			Set ProductName = product.ProductName,
			[Description] = product.[Description],
			Active = product.Active,
			ProductGroup = product.ProductGroup,
			ProductCategory = product.ProductCategory,
			Brand = product.Brand,
			Supplier = product.Supplier,
			Manufacturer = product.Manufacturer,
			Country = ctry.Country,
			CountryName = ctry.CountryName,
			UpdatedBy = @CreatedBy,
			LastUpdate = @ImportDate
			From (Select *,Row_Number() Over (Partition By ProductCode Order By RowNo) as RowNum 
						From #tmpPrdProductImportList) product				
				Left Join tblPatCountry ctry ON ctry.Country = product.Country OR ctry.CountryName = product.Country
				Where product.RowNum = 1 And tblPrdProduct.ProductCode=product.ProductCode;

			Set @RowUpdated = @@ROWCOUNT
	   End

	   --Append to tblPrdProduct where ProductCode doesn't exist
	   Insert Into tblPrdProduct
	       (ProductCode,ProductName,[Description],Active, ProductGroup, ProductCategory, Brand, Supplier, Manufacturer, Country, CountryName,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select 
				product.ProductCode, Case When product.ProductName_ like '' Then product.ProductCode else product.ProductName_ end,
				product.[Description],ISNULL(product.Active,1),product.ProductGroup,product.ProductCategory,product.Brand,product.Supplier,product.Manufacturer, 
				ctry.Country, ctry.CountryName,			
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By ProductCode Order By RowNo) as RowNum 
						From #tmpPrdProductImportList) product				
				Left Join tblPatCountry ctry ON ctry.Country = product.Country OR ctry.CountryName = product.Country
				Where product.RowNum = 1 And Not Exists(Select 1 From tblPrdProduct Where ProductCode=product.ProductCode);

       Set @RowCount=@@RowCount   

	   --Update tblPrdSale where Sale records match with existing ones based on key: ProductId, Year, and Country
	   If (@UpdateSales=1)
	   Begin
			Update tblPrdSale
			Set Q1 = product.Q1Total,
			Q2 = product.Q2Total,
			Q3 = product.Q3Total,
			Q4 = product.Q4Total,
			CurrencyType = ISNULL(product.CurrencyType, 'USD'),
			RecentUpdatedByImport = 1,
			CurrencyTypeBeforeImport = tblPrdSale.CurrencyType
			From (SELECT ProductCode, [Year], SaleCountry, CurrencyType, SUM(Q1) AS Q1Total, SUM(Q2) AS Q2Total, SUM(Q3) AS Q3Total, SUM(Q4) AS Q4Total
						FROM #tmpPrdProductImportList
						GROUP BY ProductCode, [Year], SaleCountry, CurrencyType) product	
				Inner Join tblPrdProduct prd ON product.ProductCode = prd.ProductCode
				Left Join tblPatCountry ctry ON ctry.Country = product.SaleCountry OR ctry.CountryName = product.SaleCountry
				WHERE tblPrdSale.ProductId = prd.ProductId AND tblPrdSale.Yr = product.[Year] AND ISNULL(tblPrdSale.Country,'') = ISNULL(ctry.Country,'');

			Set @SaleUpdated = @@ROWCOUNT
	   End

	   --Append to tblPrdSale for new records only based on key: ProductId, Year, and Country
	   Insert Into tblPrdSale
			(ProductId, CurrencyType, Yr, Country, Q1, Q2, Q3, Q4, RecentAddedByImport, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Select 
				prd.ProductId, ISNULL(product.CurrencyType, 'USD'), product.[Year], ctry.Country, product.Q1Total, product.Q2Total, product.Q3Total, product.Q4Total, 1, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (SELECT ProductCode, [Year], SaleCountry, CurrencyType, SUM(Q1) AS Q1Total, SUM(Q2) AS Q2Total, SUM(Q3) AS Q3Total, SUM(Q4) AS Q4Total
						FROM #tmpPrdProductImportList
						GROUP BY ProductCode, [Year], SaleCountry, CurrencyType) product	
				Inner Join tblPrdProduct prd ON product.ProductCode = prd.ProductCode
				Left Join tblPatCountry ctry ON ctry.Country = product.SaleCountry OR ctry.CountryName = product.SaleCountry
				WHERE Not Exists(Select 1 From tblPrdSale WHERE ProductId = prd.ProductId AND Yr = product.[Year] AND ISNULL(Country, '') = ISNULL(ctry.Country,''));

		Set @SaleCount = @@ROWCOUNT
		
		Update tblPrdProductImportHistory Set NoOfRecordsImported=@RowCount, NoOfRecordsUpdated=@RowUpdated, NoOfSalesImported=@SaleCount, NoOfSalesUpdated=@SaleUpdated,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		Update tblPrdProductImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End

GO
/* ty 20240214 */

/* ethan 20240215 begin */
UPDATE tblRSCriteriaControl SET FieldAlias = 'Actions Due' WHERE FieldName = 'ActionDues'
GO
/* ethan 20240215 end */

/* ty 20240215 */
/****** Object:  UserDefinedFunction [dbo].[fnPatGetCostEstimatorCostDetail]    Script Date: 2/15/2024 10:33:11 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER         function [dbo].[fnPatGetCostEstimatorCostDetail](
	@showAnnuity bit = 0
)
RETURNS @Result TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float)
AS 

BEGIN

-- Source: C for Country Cost, G for General Cost, F for Fee, A for Annuity.

declare @QuestionList table ( KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max)
	, DataType int, DefaultValue nvarchar(max), Cost money, AltCost money, MultCost money, Opts nvarchar(2), ExchangeRate float
	, AllowanceRate float, IsChild bit, ActualCost float, ConvertedCost float)

--GET MAIN COSTS tblPatCECountryCost
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, 0, cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0, ActualCost = CAST(0 AS float), ConvertedCost = CAST(0 AS float)
--INTO #QuestionList
From tblPatCEQuestionCountry qc WITH(NOLOCK) 
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType <> 5 and cc.DataType <> 6 and qc.CCId is null and cc.ActiveSwitch = 1

--GET CHILD COSTS tblPatCECountryCostChild
INSERT INTO @QuestionList
Select distinct qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, ccc.CDescription, qc.Answer, cc.DataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1, ActualCost = 0, ConvertedCost = 0
From tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 and ccc.CDataType = 4 and qc.CCId is not null and ccc.CActiveSwitch = 1



declare @CountryListWithRate table ( KeyId INT, CECountryId INT, Country varchar(5), CountryName varchar(50), ExchangeRate float, AllowanceRate float, EntityStatus varchar(8), CaseType varchar(8))

INSERT INTO @CountryListWithRate
select distinct q.KeyId, q.CECountryId, q.Country, CountryName, ExchangeRate, AllowanceRate, EntityStatus = CASE ce.Applicant WHEN 0 THEN 'LE' WHEN 1 THEN 'SE' WHEN 2 THEN 'ME' ELSE '' END, cs.CaseType
From @QuestionList q 
INNER JOIN tblPatCostEstimator ce WITH(NOLOCK) ON q.KeyId = ce.KeyId
INNER JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON q.CECountryId = cs.CECountryId

----select * from #CountryListWithRate


--INSERT INTO @QuestionList
--select clwr.KeyId, 0, clwr.Country, clwr.CountryName, gc.Description, qg.Answer, gc.DataType, gc.DefaultValue
--, gc.Cost, gc.AltCost, gc.MultCost, gc.Opts, clwr.ExchangeRate
--, clwr.AllowanceRate, IsChild = 0, ActualCost = 0, ConvertedCost = 0
--From @CountryListWithRate clwr
--INNER JOIN tblPatCEQuestionGeneral qg WITH(NOLOCK) ON clwr.KeyId=qg.KeyId
--INNER JOIN tblPatCEGeneralCost gc WITH(NOLOCK) ON qg.CostId=gc.CostId
--LEFT JOIN tblPatCountry c WITH(NOLOCK) ON clwr.Country = c.Country

--FeeSetupName and GeneralSetupName START
/*
FeeSetupName and GeneralSetupName are setup in tblClient;
If ContactPerson is linked to only 1 client, use settings from Client - use Default if settings from Client are null
If ContactPerson is not linked to any client, check AppId/InvId/DDId from tblPatCostEstimator to link to a Client record - if all are null, use Default
If ContactPerson is linked to multiple client, same as above - check AppId/InvId/DDId
*/
DECLARE @FeeGeneralSetup table ( KeyId INT, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100))

--Get all KeyIds that need to check from Base Application (AppId/InvId/DDId)
--ContactPerson is not linked to any client OR ContactPerson is linked to multiple clients
DECLARE @FeeGeneralSetupBaseApp TABLE (KeyId int, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100), ClientId int)
INSERT INTO @FeeGeneralSetupBaseApp(KeyId, FeeSetupName, GeneralSetupName, ClientId)
SELECT DISTINCT c.KeyId, cl.CEFeeSetupName, ce.CostSetup, ISNULL(cc.ClientID, 0)
		FROM tblPatCostEstimator c
		INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
		INNER JOIN tblCPiUserEntityFilter uef WITH(NOLOCK) ON uef.UserId = u.Id
		LEFT JOIN tblClientContact cc WITH(NOLOCK) ON uef.EntityId = cc.ContactID
		LEFT JOIN tblClient cl WITH(NOLOCK) ON cc.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE u.UserType = 2 AND c.UserId IS NOT NULL 

--Get settings from records w/o dups; use Default if null
--Get all KeyIds where ContactPeron is linked to only 1 client - use Default if null
INSERT INTO @FeeGeneralSetup (KeyId)
SELECT KeyId FROM @FeeGeneralSetupBaseApp WHERE ClientId <> 0 GROUP BY KeyId HAVING count(*) = 1

UPDATE main
SET main.FeeSetupName = ISNULL(sub.FeeSetupName, 'Default'), main.GeneralSetupName = ISNULL(sub.GeneralSetupName, 'Default')
FROM @FeeGeneralSetup main
INNER JOIN @FeeGeneralSetupBaseApp sub ON main.KeyId = sub.KeyId

DELETE FROM @FeeGeneralSetupBaseApp WHERE KeyId IN (SELECT KeyId FROM @FeeGeneralSetup)

--Process @FeeGeneralSetupBaseApp - try to link to Client from AppId/InvId/DDId
DECLARE @TempKeyId int, @InvId int, @AppId int, @DDId int
DECLARE crs CURSOR FOR 
SELECT KeyId, ISNULL(InvId, 0), ISNULL(AppId, 0), ISNULL(DDId, 0)
FROM tblPatCostEstimator WHERE KeyId IN (SELECT DISTINCT KeyId FROM @FeeGeneralSetupBaseApp)
OPEN crs  
FETCH NEXT FROM crs INTO @TempKeyId, @InvId, @AppId, @DDId
WHILE @@FETCH_STATUS = 0  
BEGIN  
      --Check from InvId
	  IF (@InvId > 0) 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.CEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblPatInvention inv 
		LEFT JOIN tblClient cl WITH(NOLOCK) ON inv.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE inv.InvId = @InvId
	  END
	  --Check from AppId
	  ELSE IF (@AppId > 0)
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.CEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblPatCountryApplication app
		INNER JOIN tblPatInvention inv WITH(NOLOCK) ON app.InvId = inv.InvId
		LEFT JOIN tblClient cl WITH(NOLOCK) ON inv.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE app.AppId = @AppId
	  END
	  --Check from DDId (Foreign Filing)
	  ELSE IF (@DDId > 0)
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.CEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblPatDueDate dd 
		INNER JOIN tblPatActionDue ad WITH(NOLOCK) ON dd.ActId = ad.ActId
		INNER JOIN tblPatCountryApplication app WITH(NOLOCK) ON ad.AppId = app.AppId
		INNER JOIN tblPatInvention inv WITH(NOLOCK) ON app.InvId = inv.InvId
		LEFT JOIN tblClient cl WITH(NOLOCK) ON inv.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE dd.DDId = @DDId
	  END
	  --If everything is null, use Default
	  ELSE 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		VALUES (@TempKeyId, 'Default', 'Default')
	  END

      FETCH NEXT FROM crs INTO @TempKeyId, @InvId, @AppId, @DDId 
END 
CLOSE crs  
DEALLOCATE crs 

--Use Default for non-ContactPerson
INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
SELECT DISTINCT c.KeyId, 'Default', 'Default'
FROM tblPatCostEstimator c
INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
LEFT JOIN @FeeGeneralSetup fee ON fee.KeyId = c.KeyId
WHERE u.UserType <> 2 AND fee.KeyId IS NULL

--Get General costs from @FeeGeneralSetup
INSERT INTO @QuestionList
select clwr.KeyId, 'G', gc.CEGeneralId, gc.CostId, 0, clwr.Country, clwr.CountryName, gc.[Description], gc.DefaultValue AS Answer, gc.DataType, gc.DefaultValue
, gc.Cost, gc.AltCost, gc.MultCost, gc.Opts, 1 AS ExchangeRate
, 0 AS AllowanceRate, IsChild = 0, ActualCost = 0, ConvertedCost = 0
From @CountryListWithRate clwr
INNER JOIN @FeeGeneralSetup qg ON clwr.KeyId=qg.KeyId
INNER JOIN tblPatCEGeneralSetup gs WITH(NOLOCK) ON qg.GeneralSetupName = gs.CostSetup
INNER JOIN tblPatCEGeneralCost gc WITH(NOLOCK) ON gs.CEGeneralId=gc.CEGeneralId
WHERE gc.ActiveSwitch = 1
--FeeSetupName and GeneralSetupName END


--SELECT * FROM #QuestionList
--order by KeyId

--DataType is String(0) or Date(1)
Update @QuestionList
Set ActualCost = Cost
where DataType in (0, 1)

--DataType is DateRange(2)
UPDATE @QuestionList
SET ActualCost = CASE WHEN CAST(Answer AS datetime) = cast('1753-1-1' as datetime) Or DefaultValue LIKE '%null%' Then 0
					WHEN CAST(Answer AS datetime)>=CASE When LEFT(DefaultValue,11) NOT LIKE '%;%' THEN CAST(LEFT(DefaultValue,11) AS DATETIME) ELSE cast('1753-1-1' as datetime) END
AND CAST(Answer AS datetime)<=CASE When RIGHT(DefaultValue,11) NOT LIKE '%;%' THEN CAST(RIGHT(DefaultValue,11) AS DATETIME) ELSE cast('9999-12-31' as datetime) END THEN Cost ELSE AltCost END 
from @QuestionList Where DataType = 2 
AND ISNULL(Answer,'')<>'' AND ISNULL(DefaultValue,'')<>'' AND DefaultValue LIKE '%;%'

--DataType is Numeric(3)
UPDATE @QuestionList
SET ActualCost = CASE WHEN (Opts='=' AND CAST(Answer AS decimal) = CAST(DefaultValue AS decimal))
			OR (Opts='<' AND CAST(Answer AS decimal) < CAST(DefaultValue AS decimal))
			OR (Opts='<=' AND CAST(Answer AS decimal) <= CAST(DefaultValue AS decimal))
				Then
					CASE WHEN MultCost > 0 Then Cost + (CAST(Answer AS decimal)*MultCost) Else Cost End
			WHEN (Opts='>' AND CAST(Answer AS decimal) > CAST(DefaultValue AS decimal))
			OR (Opts='>=' AND CAST(Answer AS decimal) >= CAST(DefaultValue AS decimal))
				Then
					CASE WHEN MultCost > 0 Then Cost + ((CAST(Answer AS decimal) - CAST(DefaultValue AS decimal))*MultCost) Else Cost End
				Else
				AltCost
				End
from @QuestionList Where DataType = 3 AND ISNULL(Answer,'')<>''

--DataType is Boolean(4)
UPDATE @QuestionList
SET ActualCost = Case When IsChild = 0 
							Then Case When Answer = DefaultValue Then Cost Else AltCost End
				      When IsChild = 1 AND CostId > 0
							Then Case When ISNULL((SELECT top 1 Answer From @QuestionList t2 Where t2.CostId=t1.CostId AND t2.IsChild=0),'') <> ''
									Then Case When Answer = DefaultValue
										Then CASE WHEN ISNULL((SELECT top 1 Answer From @QuestionList t2 Where t2.CostId=t1.CostId AND t2.IsChild=0),'') <> 'yes'
												Then AltCost
												Else Cost End
									Else 0 End
							Else 0 End
					  Else 0 End
FROM @QuestionList t1 WHERE DataType = 4 AND ISNULL(Answer,'')<>''

--Get Specific Cost
--DataType is Selection(5)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					ISNULL(ccc.CCost, 0)					
				End
, ConvertedCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0))
				End
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId AND qc.Answer = ccc.CDescription
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 5 and ccc.CActiveSwitch = 1

--DataType is NumericRange(6)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')<>''  THEN CAST(0 as float)
				ELSE 
					CASE WHEN ISNULL(ccc.CAltValue, '') = '' 
						THEN
							CASE WHEN (ccc.COpts='>' OR ccc.COpts='>=') AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal)
								THEN
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0))
								ELSE
									(ISNULL(ccc.CCost, 0) + CAST(qc.Answer AS decimal)*ISNULL(ccc.CMultCost,0))
								END
						ELSE
							CASE WHEN ccc.COpts='>' OR ccc.COpts='>='
								THEN 
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0))
								ELSE
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CAltValue AS decimal))*ISNULL(ccc.CMultCost,0))
								END
						END
				END
, ConvertedCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')=''  THEN CAST(0 as float)
				ELSE 
					CASE WHEN ISNULL(ccc.CAltValue, '') = '' 
						THEN
							CASE WHEN (ccc.COpts='>' OR ccc.COpts='>=') AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal)
								THEN
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								ELSE
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + CAST(qc.Answer AS decimal)*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								END
						ELSE
							CASE WHEN ccc.COpts='>' OR ccc.COpts='>='
								THEN 
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								ELSE
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CAltValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								END
						END
				END
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId 
AND ISNULL(qc.Answer,'')<>''
AND ISNULL(ccc.CDefaultValue,'') <> ''
AND ((ISNULL(ccc.CAltValue, '') = '' 
		AND ((ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal))
		))
OR (ISNULL(ccc.CAltValue, '') <> ''
		AND ((ccc.COpts = '>' AND ccc.CAltOpts = '<' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) < CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '>' AND ccc.CAltOpts = '<=' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) <= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '>=' AND ccc.CAltOpts = '<=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) <= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<' AND ccc.CAltOpts = '>' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) > CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<' AND ccc.CAltOpts = '>=' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) >= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<=' AND ccc.CAltOpts = '>=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) >= CAST(ccc.CAltValue AS decimal))
		)))
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 6 AND ccc.CActiveSwitch=1

-- Sub Numeric Cost

declare @SNCParentList table ( KeyId INT, CostId INT, Country varchar(5), CountryName varchar(50), Answer nvarchar(max))

INSERT INTO @SNCParentList
Select qc.KeyId, qc.CostId, cs.Country, c.CountryName, qc.Answer
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 AND qc.CCId is null AND ISNULL(qc.Answer,'')<>'' and cc.ActiveSwitch = 1


INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, ccc.CDescription, qc.Answer, ccc.CDataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1
, ActualCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					CASE WHEN ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+CAST(qc.Answer AS decimal)*ccc.CMultCost
						WHEN ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*ccc.CMultCost
						Else 0
						End
				End
, ConvertedCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					CASE WHEN ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+CAST(qc.Answer AS decimal)*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						Else 0
						End
				End
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId 
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
INNER JOIN @SNCParentList p ON p.KeyId = qc.KeyId and p.CostId = qc.CostId
AND NOT (p.Answer = 'yes' AND ccc.CCost=0 AND ccc.CAltCost > 0) AND NOT (p.Answer = 'no' AND ccc.CCost>0 AND ccc.CAltCost = 0)
where --keyid
cc.DataType = 4 AND ccc.CDataType = 3 AND qc.CCId is not null and ccc.CActiveSwitch = 1


-- FEE COST

--declare @FeeSetUpList table ( KeyId INT, FeeSetUpName nvarchar(100))

--INSERT INTO @FeeSetUpList
--SELECT distinct KeyId, 
--FeeSetupName = CASE WHEN u.Id is null Then ''
--	When u.UserType <> 2 Then 'Default'
--	Else 
--		cl.CEFeeSetupName
--	End
--FROM tblPatCostEstimator ce WITH(NOLOCK)
--LEFT JOIN tblCPiUsers u WITH(NOLOCK) ON ce.UserId = u.Id
--LEFT JOIN (SELECT top 1 * FROM tblCPiUserEntityFilter uef WITH(NOLOCK)) AS uef ON u.UserType = 2 AND uef.UserId = u.Id
--LEFT JOIN tblClient cl WITH(NOLOCK) ON EXISTS(SELECT 1 FROM tblClientContact cc WHERE cc.ClientID=cl.ClientID and uef.EntityId=cc.ContactID)


Declare @now datetime
Set @now = GETDATE()

--tblPatCostEstimator.Applicante => 0 = LE (large entity); 1 = SE (Small Entity); 2 = ME (Micro Entity)
INSERT INTO @QuestionList
SELECT c.KeyId, 'F', 0, 0, 0, c.Country, c.CountryName, Description = cef.CEFeeSetupName, 'Fee' AS Answer, 0 AS DataType, 0 AS DefaultValue
, 0 AS Cost, 0 AS AltCost, 0 AS MultCost, '' AS Opts, c.ExchangeRate
, c.AllowanceRate, IsChild = 0, ActualCost = cefd.Amount, ConvertedCost = 0 
FROM @CountryListWithRate c 
INNER JOIN tblPatCEFee_Dtl cefd WITH(NOLOCK) ON c.Country=cefd.Country 
												AND (c.CaseType = cefd.CaseType OR ISNULL(cefd.CaseType,'') = '') 
												AND (cefd.EntityStatus = c.EntityStatus OR ISNULL(cefd.EntityStatus,'') = '')
INNER JOIN tblPatCEFee cef WITH(NOLOCK) ON  cef.FeeSetupId = cefd.FeeSetupId
INNER JOIN @FeeGeneralSetup fgl ON c.KeyId = fgl.KeyId AND cef.CEFeeSetupName = fgl.FeeSetupName
WHERE (cefd.EffFromDate is null or @now>=cefd.EffFromDate) 
AND (cefd.EffToDate is null or @now<=cefd.EffToDate) 


-- ANNUITY COST
If @showAnnuity = 1 
BEGIN
	DECLARE @AnnuityCountryListWithRate table (KeyId INT, CEAnnuityId INT, Country varchar(5), CountryName varchar(50), ExchangeRate float, AllowanceRate float)

	--GET MATCHED ANNUITIES FROM COUNTRY AND CASETYPES AND ENTITY STATUS
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND ISNULL(list.EntityStatus, '') = ISNULL(ann.EntityStatus, '') AND ann.CaseType LIKE '%|' + list.CaseType + '|%' 
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType

	--GET MATCHED ANNUITIES FROM COUNTRY AND ENTITY STATUS AND empty CASETYPE
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND ISNULL(list.EntityStatus, '') = ISNULL(ann.EntityStatus, '') AND (ann.CaseType IS NULL OR ann.CaseType LIKE '')
	LEFT JOIN @AnnuityCountryListWithRate al ON list.KeyId = al.KeyId AND al.Country = list.Country
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType
	WHERE al.KeyId IS NULL AND al.Country IS NULL

	--GET MATCHED ANNUITIES FROM COUNTRY AND empty ENTITY STATUS AND CASETYPE
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND (ann.EntityStatus IS NULL OR ann.EntityStatus LIKE '') AND ann.CaseType LIKE '%|' + list.CaseType + '|%' 
	LEFT JOIN @AnnuityCountryListWithRate al ON list.KeyId = al.KeyId AND al.Country = list.Country
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType
	WHERE al.KeyId IS NULL AND al.Country IS NULL

	--GET MATCHED ANNUITIES FROM COUNTRY AND empty ENTITY STATUS AND empty CASETYPE 
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND (ann.EntityStatus IS NULL OR ann.EntityStatus LIKE '') AND (ann.CaseType IS NULL OR ann.CaseType LIKE '')
	LEFT JOIN @AnnuityCountryListWithRate al ON list.KeyId = al.KeyId AND al.Country = list.Country
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType
	WHERE al.KeyId IS NULL AND al.Country IS NULL


	INSERT INTO @QuestionList
	SELECT ann.KeyId, 'A', ann.CEAnnuityId, cost.CostId, 0, ann.Country, ann.CountryName, 
	'Annuity' AS [Description], '' AS [Answer], 
	0 AS DataType, 0 AS DefaultValue, 0 AS Cost, 0 AS AltCost, 0 AS MultCost, '' AS Opts, 
	ann.ExchangeRate, ann.AllowanceRate, IsChild = 0, 
	ActualCost = (cost.Y1+cost.Y2+cost.Y3+cost.Y4+cost.Y5+cost.Y6+cost.Y7+cost.Y8+cost.Y9+cost.Y10+cost.Y11+cost.Y12+cost.Y13+cost.Y14+cost.Y15+cost.Y16+cost.Y17+cost.Y18+cost.Y19+cost.Y20), 
	ConvertedCost = 0 
	FROM tblPatCEAnnuityCost cost WITH(NOLOCK)
	INNER JOIN @AnnuityCountryListWithRate ann ON cost.CEAnnuityId = ann.CEAnnuityId
	WHERE cost.ActiveSwitch = 1

END
-- ANNUITY COST

INSERT INTO @Result
SELECT KeyId, Source, CECountryId, CostId, CCId, IsChild, Country, CountryName, Description, Answer, DataType, Cost = Case When ActualCost <> 0 Then ActualCost*(ExchangeRate+AllowanceRate) Else ConvertedCost End
FROM @QuestionList

RETURN
END
GO

/****** Object:  UserDefinedFunction [dbo].[fnTmkGetCostEstimatorCostDetail]    Script Date: 2/15/2024 10:50:52 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER           function [dbo].[fnTmkGetCostEstimatorCostDetail](
)
RETURNS @Result TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float, CostType nvarchar(30))
AS 

BEGIN

-- Source: C for Country Cost, G for General Cost, F for Fee.

declare @QuestionList table ( KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max)
	, DataType int, DefaultValue nvarchar(max), Cost money, AltCost money, MultCost money, Opts nvarchar(2), ExchangeRate float
	, AllowanceRate float, IsChild bit, ActualCost float, ConvertedCost float, CostType nvarchar(30))

--GET MAIN COSTS tblTmkCECountryCost
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, 0, cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0, ActualCost = CAST(0 AS float), ConvertedCost = CAST(0 AS float), cc.CostType
--INTO #QuestionList
From tblTmkCEQuestionCountry qc WITH(NOLOCK) 
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType <> 5 and cc.DataType <> 6 and qc.CCId is null and cc.ActiveSwitch = 1

--GET CHILD COSTS tblTmkCECountryCostChild
INSERT INTO @QuestionList
Select distinct qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, ccc.CDescription, qc.Answer, cc.DataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1, ActualCost = 0, ConvertedCost = 0, cc.CostType
From tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 and ccc.CDataType = 4 and qc.CCId is not null and ccc.CActiveSwitch = 1



declare @CountryListWithRate table ( KeyId INT, CECountryId INT, Country varchar(5), CountryName varchar(50), ExchangeRate float, AllowanceRate float, CaseType varchar(8))

INSERT INTO @CountryListWithRate
select distinct q.KeyId, q.CECountryId, q.Country, CountryName, ExchangeRate, AllowanceRate, cs.CaseType
From @QuestionList q 
INNER JOIN tblTmkCostEstimator ce WITH(NOLOCK) ON q.KeyId = ce.KeyId
INNER JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON q.CECountryId = cs.CECountryId

----select * from #CountryListWithRate

--FeeSetupName and GeneralSetupName START
/*
FeeSetupName and GeneralSetupName are setup in tblClient;
If ContactPerson is linked to only 1 client, use settings from Client - use Default if settings from Client are null
If ContactPerson is not linked to any client, check TmkId/DDId from tblTmkCostEstimator to link to a Client record - if all are null, use Default
If ContactPerson is linked to multiple client, same as above - check TmkId/DDId
*/
DECLARE @FeeGeneralSetup table ( KeyId INT, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100))

--Get all KeyIds that need to check from Base Trademark (TmkId/DDId)
--ContactPerson is not linked to any client OR ContactPerson is linked to multiple clients
DECLARE @FeeGeneralSetupBaseTmk TABLE (KeyId int, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100), ClientId int)
INSERT INTO @FeeGeneralSetupBaseTmk(KeyId, FeeSetupName, GeneralSetupName, ClientId)
SELECT DISTINCT c.KeyId, cl.TmkCEFeeSetupName, ce.CostSetup, ISNULL(cc.ClientID, 0)
		FROM tblTmkCostEstimator c
		INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
		INNER JOIN tblCPiUserEntityFilter uef WITH(NOLOCK) ON uef.UserId = u.Id
		LEFT JOIN tblClientContact cc WITH(NOLOCK) ON uef.EntityId = cc.ContactID
		LEFT JOIN tblClient cl WITH(NOLOCK) ON cc.ClientID = cl.ClientID
		LEFT JOIN tblTmkCEGeneralSetup ce WITH(NOLOCK) ON cl.TmkCEGeneralId = ce.CEGeneralId
		WHERE u.UserType = 2 AND c.UserId IS NOT NULL 

--Get settings from records w/o dups; use Default if null
--Get all KeyIds where ContactPeron is linked to only 1 client - use Default if null
INSERT INTO @FeeGeneralSetup (KeyId)
SELECT KeyId FROM @FeeGeneralSetupBaseTmk WHERE ClientId <> 0 GROUP BY KeyId HAVING count(*) = 1

UPDATE main
SET main.FeeSetupName = ISNULL(sub.FeeSetupName, 'Default'), main.GeneralSetupName = ISNULL(sub.GeneralSetupName, 'Default')
FROM @FeeGeneralSetup main
INNER JOIN @FeeGeneralSetupBaseTmk sub ON main.KeyId = sub.KeyId

DELETE FROM @FeeGeneralSetupBaseTmk WHERE KeyId IN (SELECT KeyId FROM @FeeGeneralSetup)

--Process @FeeGeneralSetupBaseTmk - try to link to Client from TmkId/DDId
DECLARE @TempKeyId int, @TmkId int, @DDId int
DECLARE crs CURSOR FOR 
SELECT KeyId, ISNULL(TmkId, 0), ISNULL(DDId, 0)
FROM tblTmkCostEstimator WHERE KeyId IN (SELECT DISTINCT KeyId FROM @FeeGeneralSetupBaseTmk)
OPEN crs  
FETCH NEXT FROM crs INTO @TempKeyId, @TmkId, @DDId
WHILE @@FETCH_STATUS = 0  
BEGIN  
      --Check from InvId
	  IF (@TmkId > 0) 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.TmkCEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblTmkTrademark tmk 
		LEFT JOIN tblClient cl WITH(NOLOCK) ON tmk.ClientID = cl.ClientID
		LEFT JOIN tblTmkCEGeneralSetup ce WITH(NOLOCK) ON cl.TmkCEGeneralId = ce.CEGeneralId
		WHERE tmk.TmkId = @TmkId
	  END	  
	  --Check from DDId (Foreign Filing)
	  ELSE IF (@DDId > 0)
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.TmkCEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblTmkDueDate dd 
		INNER JOIN tblTmkActionDue ad WITH(NOLOCK) ON dd.ActId = ad.ActId		
		INNER JOIN tblTmkTrademark tmk WITH(NOLOCK) ON tmk.TmkId = ad.TmkId
		LEFT JOIN tblClient cl WITH(NOLOCK) ON tmk.ClientID = cl.ClientID
		LEFT JOIN tblTmkCEGeneralSetup ce WITH(NOLOCK) ON cl.TmkCEGeneralId = ce.CEGeneralId
		WHERE dd.DDId = @DDId
	  END
	  --If everything is null, use Default
	  ELSE 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		VALUES (@TempKeyId, 'Default', 'Default')
	  END

      FETCH NEXT FROM crs INTO @TempKeyId, @TmkId, @DDId 
END 
CLOSE crs  
DEALLOCATE crs 

--Use Default for non-ContactPerson
INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
SELECT DISTINCT c.KeyId, 'Default', 'Default'
FROM tblTmkCostEstimator c
INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
LEFT JOIN @FeeGeneralSetup fee ON fee.KeyId = c.KeyId
WHERE u.UserType <> 2 AND fee.KeyId IS NULL

--Get General costs from @FeeGeneralSetup
INSERT INTO @QuestionList
select clwr.KeyId, 'G', gc.CEGeneralId, gc.CostId, 0, clwr.Country, clwr.CountryName, gc.[Description], gc.DefaultValue AS Answer, gc.DataType, gc.DefaultValue
, gc.Cost, gc.AltCost, gc.MultCost, gc.Opts, 1 AS ExchangeRate
, 0 AS AllowanceRate, IsChild = 0, ActualCost = 0, ConvertedCost = 0, gc.CostType
From @CountryListWithRate clwr
INNER JOIN @FeeGeneralSetup qg ON clwr.KeyId=qg.KeyId
INNER JOIN tblTmkCEGeneralSetup gs WITH(NOLOCK) ON qg.GeneralSetupName = gs.CostSetup
INNER JOIN tblTmkCEGeneralCost gc WITH(NOLOCK) ON gs.CEGeneralId=gc.CEGeneralId
WHERE gc.ActiveSwitch = 1
--FeeSetupName and GeneralSetupName END


--SELECT * FROM #QuestionList
--order by KeyId

--DataType is String(0) or Date(1)
Update @QuestionList
Set ActualCost = Cost
where DataType in (0, 1)

--DataType is DateRange(2)
UPDATE @QuestionList
SET ActualCost = CASE WHEN CAST(Answer AS datetime) = cast('1753-1-1' as datetime) Or DefaultValue LIKE '%null%' Then 0
					WHEN CAST(Answer AS datetime)>=CASE When LEFT(DefaultValue,11) NOT LIKE '%;%' THEN CAST(LEFT(DefaultValue,11) AS DATETIME) ELSE cast('1753-1-1' as datetime) END
AND CAST(Answer AS datetime)<=CASE When RIGHT(DefaultValue,11) NOT LIKE '%;%' THEN CAST(RIGHT(DefaultValue,11) AS DATETIME) ELSE cast('9999-12-31' as datetime) END THEN Cost ELSE AltCost END 
from @QuestionList Where DataType = 2 
AND ISNULL(Answer,'')<>'' AND ISNULL(DefaultValue,'')<>'' AND DefaultValue LIKE '%;%'

--DataType is Numeric(3)
UPDATE @QuestionList
SET ActualCost = CASE WHEN (Opts='=' AND CAST(Answer AS decimal) = CAST(DefaultValue AS decimal))
			OR (Opts='<' AND CAST(Answer AS decimal) < CAST(DefaultValue AS decimal))
			OR (Opts='<=' AND CAST(Answer AS decimal) <= CAST(DefaultValue AS decimal))
				Then
					CASE WHEN MultCost > 0 Then Cost + (CAST(Answer AS decimal)*MultCost) Else Cost End
			WHEN (Opts='>' AND CAST(Answer AS decimal) > CAST(DefaultValue AS decimal))
			OR (Opts='>=' AND CAST(Answer AS decimal) >= CAST(DefaultValue AS decimal))
				Then
					CASE WHEN MultCost > 0 Then Cost + ((CAST(Answer AS decimal) - CAST(DefaultValue AS decimal))*MultCost) Else Cost End
				Else
				AltCost
				End
from @QuestionList Where DataType = 3 AND ISNULL(Answer,'')<>''

--DataType is Boolean(4)
UPDATE @QuestionList
SET ActualCost = Case When IsChild = 0 
							Then Case When Answer = DefaultValue Then Cost Else AltCost End
				      When IsChild = 1 AND CostId > 0
							Then Case When ISNULL((SELECT top 1 Answer From @QuestionList t2 Where t2.CostId=t1.CostId AND t2.IsChild=0),'') <> ''
									Then Case When Answer = DefaultValue
										Then CASE WHEN ISNULL((SELECT top 1 Answer From @QuestionList t2 Where t2.CostId=t1.CostId AND t2.IsChild=0),'') <> 'yes'
												Then AltCost
												Else Cost End
									Else 0 End
							Else 0 End
					  Else 0 End
FROM @QuestionList t1 WHERE DataType = 4 AND ISNULL(Answer,'')<>''

--Get Specific Cost
--DataType is Selection(5)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					ISNULL(ccc.CCost, 0)					
				End
, ConvertedCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0))
				End
, cc.CostType
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId AND qc.Answer = ccc.CDescription
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 5 and ccc.CActiveSwitch = 1

--DataType is NumericRange(6)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')<>''  THEN CAST(0 as float)
				ELSE 
					CASE WHEN ISNULL(ccc.CAltValue, '') = '' 
						THEN
							CASE WHEN (ccc.COpts='>' OR ccc.COpts='>=') AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal)
								THEN
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0))
								ELSE
									(ISNULL(ccc.CCost, 0) + CAST(qc.Answer AS decimal)*ISNULL(ccc.CMultCost,0))
								END
						ELSE
							CASE WHEN ccc.COpts='>' OR ccc.COpts='>='
								THEN 
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0))
								ELSE
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CAltValue AS decimal))*ISNULL(ccc.CMultCost,0))
								END
						END
				END
, ConvertedCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')=''  THEN CAST(0 as float)
				ELSE 
					CASE WHEN ISNULL(ccc.CAltValue, '') = '' 
						THEN
							CASE WHEN (ccc.COpts='>' OR ccc.COpts='>=') AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal)
								THEN
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								ELSE
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + CAST(qc.Answer AS decimal)*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								END
						ELSE
							CASE WHEN ccc.COpts='>' OR ccc.COpts='>='
								THEN 
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								ELSE
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CAltValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								END
						END
				END
, cc.CostType
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId 
AND ISNULL(qc.Answer,'')<>''
AND ISNULL(ccc.CDefaultValue,'') <> ''
AND ((ISNULL(ccc.CAltValue, '') = '' 
		AND ((ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal))
		))
OR (ISNULL(ccc.CAltValue, '') <> ''
		AND ((ccc.COpts = '>' AND ccc.CAltOpts = '<' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) < CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '>' AND ccc.CAltOpts = '<=' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) <= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '>=' AND ccc.CAltOpts = '<=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) <= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<' AND ccc.CAltOpts = '>' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) > CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<' AND ccc.CAltOpts = '>=' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) >= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<=' AND ccc.CAltOpts = '>=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) >= CAST(ccc.CAltValue AS decimal))
		)))
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 6 AND ccc.CActiveSwitch=1

-- Sub Numeric Cost

declare @SNCParentList table ( KeyId INT, CostId INT, Country varchar(5), CountryName varchar(50), Answer nvarchar(max))

INSERT INTO @SNCParentList
Select qc.KeyId, qc.CostId, cs.Country, c.CountryName, qc.Answer
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 AND qc.CCId is null AND ISNULL(qc.Answer,'')<>'' and cc.ActiveSwitch = 1


INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, ccc.CDescription, qc.Answer, ccc.CDataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1
, ActualCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					CASE WHEN ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+CAST(qc.Answer AS decimal)*ccc.CMultCost
						WHEN ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*ccc.CMultCost
						Else 0
						End
				End
, ConvertedCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					CASE WHEN ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+CAST(qc.Answer AS decimal)*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						Else 0
						End
				End
, cc.CostType
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId 
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
INNER JOIN @SNCParentList p ON p.KeyId = qc.KeyId and p.CostId = qc.CostId
AND NOT (p.Answer = 'yes' AND ccc.CCost=0 AND ccc.CAltCost > 0) AND NOT (p.Answer = 'no' AND ccc.CCost>0 AND ccc.CAltCost = 0)
where --keyid
cc.DataType = 4 AND ccc.CDataType = 3 AND qc.CCId is not null and ccc.CActiveSwitch = 1


-- FEE COST
Declare @now datetime
Set @now = GETDATE()

INSERT INTO @QuestionList
SELECT c.KeyId, 'F', 0, 0, 0, c.Country, c.CountryName, Description = cef.CEFeeSetupName, 'Fee' AS Answer, 0 AS DataType, 0 AS DefaultValue
, 0 AS Cost, 0 AS AltCost, 0 AS MultCost, '' AS Opts, c.ExchangeRate
, c.AllowanceRate, IsChild = 0, ActualCost = cefd.Amount, ConvertedCost = 0, 'Fee' AS CostType 
FROM @CountryListWithRate c 
INNER JOIN tblTmkCEFee_Dtl cefd WITH(NOLOCK) ON c.Country=cefd.Country 
												AND (c.CaseType = cefd.CaseType OR ISNULL(cefd.CaseType,'') = '') 												
INNER JOIN tblTmkCEFee cef WITH(NOLOCK) ON  cef.FeeSetupId = cefd.FeeSetupId
INNER JOIN @FeeGeneralSetup fgl ON c.KeyId = fgl.KeyId AND cef.CEFeeSetupName = fgl.FeeSetupName
WHERE (cefd.EffFromDate is null or @now>=cefd.EffFromDate) 
AND (cefd.EffToDate is null or @now<=cefd.EffToDate) 




INSERT INTO @Result
SELECT KeyId, Source, CECountryId, CostId, CCId, IsChild, Country, CountryName, [Description], Answer, DataType, 
	Cost = Case When ActualCost <> 0 Then ActualCost*(ExchangeRate+AllowanceRate) Else ConvertedCost End,
	CostType
FROM @QuestionList

RETURN
END
GO
/* ty 20240215 end */

/* ronald 02152024*/
If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='IsSharePointCascadeKeyChanges'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'IsSharePointCascadeKeyChanges', 'yes', 'yes/no? Cascade recordkey changes to sharepoint? (example - CaseNumber)')
go


/* ronald 02152024 end */

/* yi 20240215 */
UPDATE tblWLHitsLimit
SET NoHitsBatch = 100
WHERE WebSite = 'TMView'
GO

DROP PROCEDURE IF EXISTS [dbo].[procTL_SaveTMView_MainData]
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_TMView_Main]
GO

CREATE TYPE [dbo].[TVP_TL_TMView_Main] AS TABLE(
	AppNo [nvarchar](20) NULL,
	FilDate [datetime] NULL,
	RegNo [nvarchar](20) NULL,
	RegDate [datetime] NULL,
	NextRenewalDate [datetime] NULL,
	CurrentStatus [nvarchar](100) NULL,
	StatusDate [datetime] NULL,
	Applicant [nvarchar](max) NULL,
	ApplicantAddress [nvarchar](max) NULL,
	ApplicantCountry [nvarchar](max) NULL,
	TrademarkName [nvarchar](max) NULL
)
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_TMView_Goods]
GO

CREATE TYPE [dbo].[TVP_TL_TMView_Goods] AS TABLE(
	[OrderOfEntry] [int] NULL,
	[Class] [varchar](max) NULL,
	[Goods] [nvarchar](max) NULL
)
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveTMView_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_TMView_Main readonly, 
	@Goods AS TVP_TL_TMView_Goods readonly 
AS

	SET NOCOUNT ON

	/*
	  Insert/Update data to real tables
	*/
	DECLARE @LastWebUpdate DATETIME

	SET @LastWebUpdate = GETDATE()

	--auto delete existing image
	DELETE img
	FROM tblTLSearchImage img
	WHERE TLTmkId = @TLTmkId AND EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t1
			INNER JOIN @Biblio t2 ON t1.TLTmkId = @TLTmkId
			WHERE (t1.AppNo <> ISNULL(t1.AppNo, ''))
			)

	-- Bibliographic Data  
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate, StatusDate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate, t1.StatusDate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		t1.StatusDate=t2.StatusDate,
		t1.LastWebUpdate = @LastWebUpdate, t1.NextRenewalDate = t2.NextRenewalDate
	FROM tblTLSearchBiblio t1
	CROSS APPLY (
		SELECT *
		FROM @Biblio
		) t2
	WHERE t1.TLTmkId = @TLTmkId

	--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 
	---- TrademarkName
	DELETE
	FROM tblTLSearchTrademarkName
	WHERE TLTmkId = @TLTmkId

	INSERT INTO tblTLSearchTrademarkName (TLTmkID, TrademarkName, [Language], LastWebUpdate)
	SELECT @TLTmkID, left(t1.TrademarkName, 100), 'EN', @LastWebUpdate
	FROM @Biblio t1

	-- Applicant/Owner
	DELETE
	FROM tblTLSearchApplicant
	WHERE TLTmkId = @TLTmkId

	INSERT INTO tblTLSearchApplicant (TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), Left(replace(t1.ApplicantAddress, '\n', ''), 100), ApplicantCountry, @LastWebUpdate
	FROM @Biblio t1
	WHERE t1.Applicant IS NOT NULL

	--Goods (goods in bracket are cancelled goods)
	DELETE
	FROM tblTLSearchGoods
	WHERE TLTmkID = @TLTmkId

	INSERT INTO tblTLSearchGoods (TLTmkID, OrderofEntry, Class, Goods, LastWebUpdate)
	SELECT DISTINCT @TLTmkID, t1.OrderofEntry, Left(t1.Class, 3), Goods, @LastWebUpdate
	FROM (
		SELECT @TLTmkID AS TLTmkId, *
		FROM @Goods
		) t1
	WHERE t1.class > '' -- and SUBSTRING(t1.Goods,1,1) <> '['           

	UPDATE tblTLSearchGoods
	SET Class = '0' + [Class]
	FROM tblTLSearchGoods
	WHERE Len(Class) = 1 AND TLTmkID = @TLTmkId

	---- Update Goods Mapping
	UPDATE t1
	SET t1.MapTMSClassID = t2.ClassID
	FROM tblTLSearchGoods t1
	INNER JOIN tblTmkStandardGood t2 ON cast(t1.Class AS DECIMAL) = cast(t2.Class AS DECIMAL)
	WHERE t2.ClassType = 'Int.' AND ISNULL(t1.MapTMSClassID, 0) = 0 AND TLTmkID = @TLTmkId AND t2.class NOT LIKE '%[^0-9]%' AND isnumeric(t1.Class) = 1 AND isnumeric(t2.Class) = 1 AND t1.class NOT LIKE '%.'

	--Update Lastwebupdate from tblTLSearch
	UPDATE t1
	SET t1.LastWebUpdate = @LastWebUpdate
	FROM tblTLSearch t1
	WHERE TLTmkID = @TLTmkId

	UPDATE t1
	SET t1.RefreshUpdateFlag = 1
	FROM tblTLSearch t1
	INNER JOIN tblTLSearchBiblio t2 ON t1.TLTmkId = t2.TLTmkId
	WHERE t1.TLTmkID = @TLTmkId AND (ISNULL(t1.TLAppNo, '') <> ISNULL(t2.AppNo, '') OR ISNULL(t1.TLRegNo, '') <> ISNULL(t2.RegNo, '') OR ISNULL(t1.TLFilDate, '1/1/1990') <> ISNULL(t2.FilDate, '1/1/1990') OR ISNULL(t1.TLRegDate, '1/1/1990') <> ISNULL(t2.RegDate, '1/1/1990'))

	-- synchronize tblTLSearch
	UPDATE t1
	SET t1.TLAppNo = t2.AppNo, t1.TLRegNo = t2.RegNo, t1.TLFilDate = t2.FilDate, t1.TLRegDate = t2.RegDate, t1.TLStdAppNo = RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo = RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7), t1.TLNextRenewalDate = t2.NextRenewalDate
	FROM tblTLSearch t1
	INNER JOIN tblTLSearchBiblio t2 ON t1.TLTmkId = t2.TLTmkId
	WHERE t1.TLTmkID = @TLTmkId
GO
/* yi 20240215 end*/

/* ty 20240216 */
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EnvelopeStatus' AND Object_ID = Object_ID(N'dbo.tblLetLog'))
BEGIN
    ALTER TABLE tblLetLog
	ADD [EnvelopeStatus] [nvarchar](50) NULL
END
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EnvelopeStatus' AND Object_ID = Object_ID(N'dbo.tblEFS_Log'))
BEGIN
    ALTER TABLE tblEFS_Log
	ADD [EnvelopeStatus] [nvarchar](50) NULL
END
GO

/****** Object:  StoredProcedure [dbo].[procDoc_SignatureReview]    Script Date: 2/16/2024 10:59:23 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER     procedure [dbo].[procDoc_SignatureReview]
    @SystemType char(1),
	@DisplayType char(2)='RV'
 as
 Begin
	 Create Table #SignatureReview(
	 DocId varchar(100),
	 SystemName varchar(100),
	  Screen varchar(100),
	  Source varchar(100),
	  CaseNumber varchar(25),
	  Country varchar(5),
	  SubCase varchar(8),
	  [FileName] nvarchar(250),
	  DateUploaded [datetime2](7),
	  UploadedBy nvarchar(20),
	  SignatureReviewed bit default 0,
	  DocLibrary varchar(255),
	  DriveItemId varchar(255),
	  FileId int,
	  SystemTypeCode char(1),
	  ScreenCode varchar(10),
	  ParentId int,
      SignatureReviewedBy nvarchar(20),
      SignatureReviewedDate [datetime2](7),
	  QESetupId int,
	  RoleLink nvarchar(255),
	  EnvelopeId nvarchar(255),
	  SignatureCompleted bit,
	  SentToDocuSign bit,
	  SignedFileName nvarchar(250),
	  SignedDocDriveItemId nvarchar(255),
	  DocumentCode varchar(10),
	  DocLogId int,
	  SignerName varchar(255),
      SignerEmail varchar(255),
      SignerAnchorCode varchar(20),
	  DocFileName nvarchar(250),
	  SignedDocFileName nvarchar(250),
	  DataKey varchar(20),
	  SignedDocLogId int,
	  EnvelopeStatus nvarchar(50)
	 )

	 --documents uploaded
     If exists(Select 1 from tblPubOptions Where OptionSubkey='IsSharePointIntegrationOn' and OptionValue in('yes','true','1')) 
       Insert Into #SignatureReview(DocId, SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
	   QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedDocDriveItemId,SignedFileName,EnvelopeStatus)
	   Select 'DS-' + cast(SignatureFileId as varchar(100)) as DocId,
	        case SystemTypeCode 
	        when 'P' then 'Patent'
			when 'T' then 'Trademark'
			when 'G' then 'General Matter' end as SystemName,
			case ScreenCode 
	        when 'Inv' then 'Invention'
			when 'CA' then 'Application'
			when 'Tmk' then 'Trademark'
			when 'Act' then 'Action'
			when 'Cost' then 'Cost Tracking'
			when 'GM' then 'General Matter' end as Screen,
			'DU' as Source,
			FileName, CreatedBy as UploadedBy,DateCreated as DateUploaded,isnull(SignatureReviewed,0),DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,
			SignatureReviewedBy,SignatureReviewedDate,QESetupId,RoleLink,EnvelopeId,SignatureCompleted, cast(case when EnvelopeId > '' then 1 else 0 end as bit),
			SignedDocDriveItemId,SignedFileName,EnvelopeStatus
			From tblSharePointFileSignature Where SystemTypeCode=@SystemType
     Else

	      Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,FileId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocFileName,SignedDocFileName,DataKey,EnvelopeStatus)
	      Select 'D-' + cast(SignatureFileId as varchar(100)) as DocId,
		   case s.SystemType
	        when 'P' then 'Patent'
			when 'T' then 'Trademark'
			when 'G' then 'General Matter' end as SystemName,
			case s.ScreenCode 
	        when 'Inv' then 'Invention'
			when 'CA' then 'Application'
			when 'Tmk' then 'Trademark'
			when 'Act' then 'Action'
			when 'Cost' then 'Cost Tracking'
			when 'GM' then 'General Matter' end as Screen,
			'DU' as Source,
			f.UserFileName as FileName, f.CreatedBy as UploadedBy,f.DateCreated as DateUploaded,isnull(s.SignatureReviewed,0),f.FileId,
			SystemType,ScreenCode,s.DataKeyValue,s.SignatureReviewedBy,s.SignatureReviewedDate,s.QESetupId,s.RoleLink,
			s.EnvelopeId,isnull(s.SignatureCompleted,0), cast(case when s.EnvelopeId > '' then 1 else 0 end as bit),f2.UserFileName,f.DocFileName,
			f2.DocFileName as SignedDocFileName, s.DataKey, s.EnvelopeStatus
			From tblDocFileSignature s Inner Join tblDocFile f on f.FileId=s.FileId
			Left Join tblDocFile f2 on f2.FileId=s.SignedDocFileId
			Where  SystemType=@SystemType

	  --letter log
	  Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocumentCode,DocLogId,SignedDocDriveItemId,SignedDocLogId,EnvelopeStatus)
	      Select Distinct 'L-' + cast(l.LetLogId as varchar(100)) as DocId,
		   case l.SystemType
	        when 'P' then 'Patent'
			when 'T' then 'Trademark'
			when 'G' then 'General Matter' end as SystemName,
			
			case s.ScreenCode
	        when  'Inv' then 'Invention'
			when 'CA' then 'Application'
			when 'Tmk' then 'Trademark'
			when 'Act' then 'Action'
			when 'Cost' then 'Cost Tracking'
			when 'GM' then 'General Matter' end as Screen,
			'LG' as Source,
			l.LetFile as FileName, l.GenBy as UploadedBy,l.GenDate as DateUploaded,isnull(l.SignatureReviewed,0),l.ItemId,
			SystemType,s.ScreenCode,dtl.DataKeyValue,l.SignatureReviewedBy,l.SignatureReviewedDate,m.SignatureQESetupId,
			l.EnvelopeId,l.SignatureCompleted, cast(case when l.EnvelopeId > '' then 1 else 0 end as bit),l.SignedFileName,
			'Let' as DocumentCode,l.LetLogId,l.SignedDocDriveItemId,l.SignedLetLogId,l.EnvelopeStatus
			From tblLetLog l
			Inner Join (select ScreenId, substring(ScreenCode,1, charindex('-',ScreenCode,1)-1)  as ScreenCode from tblSysScreen where FeatureType='Let') s  on s.ScreenId=l.ScreenId
			Inner Join tblLetLogDtl AS dtl ON l.LetLogId = dtl.LetLogId
			Inner Join tblLetMain m on m.LetId=l.LetId 
			Where  m.ForSignature=1 and l.SystemType=@SystemType and LetFile not like '%-Signed.pdf'

      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase,RoleLink='PI,'+ cast(ca.InvId as varchar(max)) + '|PC,' + cast(ca.AppId as varchar(max)) From #SignatureReview s 
	  Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

	  --EFS log
	  Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocumentCode,DocLogId,SignedDocDriveItemId,SignerAnchorCode,SignedDocLogId,EnvelopeStatus)
	      Select Distinct 'E-' + cast(l.EfsLogId as varchar(100)) as DocId,
		   case l.SystemType
	        when 'P' then 'Patent'
			when 'T' then 'Trademark'
			when 'G' then 'General Matter' end as SystemName,
			'Application' as Screen,
			'EFS' as Source,
			l.EfsFile as FileName, l.GenBy as UploadedBy,l.GenDate as DateUploaded,isnull(l.SignatureReviewed,0),l.ItemId,
			l.SystemType,'CA' as ScreenCode,l.DataKeyValue,l.SignatureReviewedBy,l.SignatureReviewedDate,efs.SignatureQESetupId,
			l.EnvelopeId,l.SignatureCompleted, cast(case when l.EnvelopeId > '' then 1 else 0 end as bit),l.SignedFileName,
			'EFS' as DocumentCode,l.EfsLogId,l.SignedDocDriveItemId,efs.AnchorCode,l.SignedEfsLogId,l.EnvelopeStatus
			From tblEFS_Log AS l LEFT OUTER JOIN
									  tblDoc_LogLookup AS logLookup ON l.LogEfsDocId = logLookup.CodeId LEFT JOIN
									  tblEFS efs on efs.DocDesc=logLookup.CodeDesc
			Where  efs.ForSignature=1 and l.SystemType=@SystemType and l.EfsFile not like '%-Signed.pdf'

	   Update tmp Set tmp.SignerName=Case 
								When logMain.Signatory = 'Attorney1' Then atty1.AttorneyName
								When logMain.Signatory = 'Attorney2' Then atty2.AttorneyName
								When logMain.Signatory = 'Attorney3' Then atty3.AttorneyName
								When logMain.Signatory = 'Attorney4' Then atty4.AttorneyName
								When logMain.Signatory = 'Attorney5' Then atty5.AttorneyName
							End,
							tmp.SignerEmail=Case 
								When logMain.Signatory = 'Attorney1' Then atty1.Email
								When logMain.Signatory = 'Attorney2' Then atty2.Email
								When logMain.Signatory = 'Attorney3' Then atty3.Email
								When logMain.Signatory = 'Attorney4' Then atty4.Email
								When logMain.Signatory = 'Attorney5' Then atty5.Email
							End 
					From #SignatureReview tmp Inner Join tblEFS_Log logMain With (NoLock) on logMain.EfsLogId=tmp.DocLogId 
					Inner Join tblPatCountryApplication ca With (NoLock) on ca.AppId=logMain.DataKeyValue 
					Inner Join tblPatInvention inv With (NoLock) on ca.InvId=inv.InvId
					Left Join tblAttorney as atty1 With (NoLock) On inv.Attorney1Id = atty1.AttorneyId
					Left Join tblAttorney as atty2 With (NoLock) On inv.Attorney2Id = atty2.AttorneyId
					Left Join tblAttorney as atty3 With (NoLock) On inv.Attorney3Id = atty3.AttorneyId
					Left Join tblAttorney as atty4 With (NoLock) On inv.Attorney4Id = atty4.AttorneyId
					Left Join tblAttorney as atty5 With (NoLock) On inv.Attorney5Id = atty5.AttorneyId
					Where tmp.DocumentCode='EFS'


      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase,RoleLink='PI,'+ cast(ca.InvId as varchar(max)) + '|PC,' + cast(ca.AppId as varchar(max)) From #SignatureReview s 
	  Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

	  --'RV' for review
	  --'SD' for sending
	  --'ST' sent
	  --'C' completed
	  Select t.DocId, t.SystemName, t.Screen, t.Source, t.CaseNumber, t.Country,t.SubCase, t.[FileName], 
		  t.DateUploaded, t.UploadedBy, t.SignatureReviewed,
		  t.DocLibrary, t.DriveItemId,t.FileId,t.SystemTypeCode,t.ScreenCode,t.SignatureReviewedBy,t.SignatureReviewedDate,
		  t.QESetupId,t.ParentId,t.RoleLink,qe.TemplateName as SignatureQETemplateName,t.EnvelopeId,t.SentToDocuSign,t.SignatureCompleted,
		  t.SignedFileName,t.SignedDocDriveItemId,t.DocLogId,t.DocumentCode,t.SignerName,t.SignerEmail,t.SignerAnchorCode,t.DocFileName,t.SignedDocFileName,
		  t.DataKey,t.SignedDocLogId,t.EnvelopeStatus
		  From #SignatureReview t 
		  Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 		  
		  Where 
		  (@DisplayType='RV' and t.SignatureReviewed <> 1) or  
		  (@DisplayType='SD' and t.SignatureReviewed = 1 and (t.EnvelopeId='' or t.EnvelopeId is null)) or  
          (@DisplayType='ST' and t.SignatureReviewed = 1 and (t.EnvelopeId > '') and t.SignatureCompleted <> 1) or  
		  (@DisplayType='C' and t.SignatureCompleted = 1)

 End
GO
/* ty 20240216 FRIDAY */



/* jay 02/16/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-02-16'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 02/16/2024 end */

/* ronald 02162024*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   FUNCTION [dbo].[fnSysGetFinalDate](@ActId int, @SysSrc varchar(2))
RETURNS DateTime AS
 
BEGIN
DECLARE @FinalDate as DateTime
 
IF @SysSrc = 'P'
       BEGIN
       SELECT @FinalDate = MAX(DD.DueDate)
       FROM         dbo.tblPatActionDue AD WITH(NOLOCK)
       INNER JOIN   dbo.tblPatDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
       WHERE AD.ActId = @ActId    
       AND (DD.DateTaken IS NULL)
       AND DD.Indicator  IN ('Final')
       GROUP BY AD.ActId
       END
ELSE IF @SysSrc = 'PI'
       BEGIN
       SELECT @FinalDate = MAX(DD.DueDate)
       FROM         dbo.tblPatActionDueInv AD WITH(NOLOCK)
       INNER JOIN   dbo.tblPatDueDateInv  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
       WHERE AD.ActId = @ActId    
       AND (DD.DateTaken IS NULL)
       AND DD.Indicator IN ('Final')
       GROUP BY AD.ActId
       END

ELSE 
       IF @SysSrc = 'T'
              BEGIN
              SELECT @FinalDate = MAX(DD.DueDate)
              FROM         dbo.tblTmkActionDue AD WITH(NOLOCK)
              INNER JOIN   dbo.tblTmkDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
              WHERE AD.ActId = @ActId    
              AND (DD.DateTaken IS NULL)
              AND DD.Indicator IN ('Final')
              GROUP BY AD.ActId
              END
       ELSE 
              IF @SysSrc = 'G'
                     BEGIN
                     SELECT @FinalDate = MAX(DD.DueDate)
                     FROM         dbo.tblGMActionDue AD WITH(NOLOCK)
                     INNER JOIN   dbo.tblGMDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
                     WHERE AD.ActId = @ActId    
                     AND (DD.DateTaken IS NULL)
                     AND DD.Indicator IN ('Final')
                     GROUP BY AD.ActId
                     END
               ELSE IF @SysSrc = 'D'
                     BEGIN
                     SELECT @FinalDate = MAX(DD.DueDate)
                     FROM         dbo.tblDMSActionDue AD WITH(NOLOCK)
                     INNER JOIN   dbo.tblDMSDueDate  DD WITH(NOLOCK) ON AD.ActId = DD.ActId
                     WHERE AD.ActId = @ActId    
                     AND (DD.DateTaken IS NULL)
                     AND DD.Indicator  IN ('Final')
                     GROUP BY AD.ActId
                     END
 
RETURN @FinalDate
END
go
/* ronald 02162024 end*/