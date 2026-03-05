/*ronald 05102024*/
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
/*ronald 05102024 end*/


/* jay 05/10/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-05-10'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 05/10/2024 end */