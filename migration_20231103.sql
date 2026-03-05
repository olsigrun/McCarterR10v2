/* ty 20231030 */
/****** Object:  Table [dbo].[tblCurrencyTypeUpdate]    Script Date: 10/27/2023 9:46:30 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblCurrencyTypeUpdate]') AND type in (N'U'))
BEGIN
	DROP PROCEDURE [dbo].[procSysCurrencyTypeUpdate]
	DROP TABLE [dbo].[tblCurrencyTypeUpdate]
END
GO
/* ty 20231030 */

/* ronald 20231031*/
update tblefs set country='WO' where groupdesc='PCT Forms'
go
update tblpuboptions set optionvalue='no' where optionsubkey='IsTerminalDisclaimerWithinFamily'
go

/* ronald 20231031 end*/

/* ty 20231031 */

/****** Object:  StoredProcedure [dbo].[procDMSDisclosureCopy]    Script Date: 10/31/2023 2:52:53 PM ******/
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
	If @CopyImages=1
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

		--Insert Into tblDMSImage ( ParentId, ImageTitle, ImageFile, ThumbnailFile, UserFileName, IsPrintOnReport, ImageTypeID, ImageDate, ImageSource, OrderOfEntry, Remarks,  FileId,FileSize,IsDefault,IsPublic, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
  -- 		Select @NewDMSId, ImageTitle, ImageFile, ThumbnailFile, UserFileName, IsPrintOnReport, ImageTypeID, ImageDate, ImageSource, OrderOfEntry, Remarks,  FileId,FileSize,IsDefault,IsPublic, @CreatedBy, @CreatedBy,getdate(),getdate()
  --     	From tblDMSImage WHERE (ParentId=@OldDMSId)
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

GO

/****** Object:  StoredProcedure [dbo].[procPacClearanceCopy]    Script Date: 10/31/2023 2:53:37 PM ******/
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
	If @CopyImages=1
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

GO

/****** Object:  StoredProcedure [dbo].[procTmcClearanceCopy]    Script Date: 10/31/2023 2:53:52 PM ******/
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
	If @CopyImages=1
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

		--Insert Into tblTmcImage( ParentId, ImageTitle, ImageFile, ThumbnailFile, UserFileName, IsPrintOnReport, ImageTypeID, ImageDate, ImageSource, OrderOfEntry, Remarks,  FileId,FileSize,IsDefault,IsPublic, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
  -- 		Select @NewTmcId, ImageTitle, ImageFile, ThumbnailFile, UserFileName, IsPrintOnReport, ImageTypeID, ImageDate, ImageSource, OrderOfEntry, Remarks,  FileId,FileSize,IsDefault,IsPublic, @CreatedBy, @CreatedBy,getdate(),getdate()
  --     	From tblTmcImage WHERE (ParentId=@OldTmcId)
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

GO

/* ty 20231031 */



DECLARE @ReleaseDate varchar(10) = '2023-11-03'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO