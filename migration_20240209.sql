/* yi 20240204 */
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procDOCX_Log] (@SessionId BIGINT = 0, @SystemType VARCHAR(1), @DOCXId INT = 0, @DOCXFile VARCHAR(50) = NULL, @GenBy VARCHAR(20) = NULL, @ItemId NVARCHAR(250) = '', @Signatory VARCHAR(10) = NULL, @DOCXLogId INT OUTPUT)
AS
BEGIN
	SET NOCOUNT ON

	DECLARE @DOCXName VARCHAR(50), @LogDOCXId INT
	DECLARE @CatDesc VARCHAR(50), @LogCatId INT
	DECLARE @ScreenId INT
	DECLARE @DataKey VARCHAR(20)
	DECLARE @GenDate DATETIME

	SELECT @DOCXName = main.DOCXName, @CatDesc = categ.DOCXCatDesc, @ScreenId = main.ScreenId
	FROM dbo.tblDOCXMain AS main
	LEFT OUTER JOIN dbo.tblDOCXCategory AS categ ON main.DOCXCatId = categ.DOCXCatID
	WHERE main.DOCXId = @DOCXId

	SELECT @DataKey = DataKey
	FROM tmpDOCX_GenLog
	WHERE SessionId = @SessionId AND DOCXId = @DOCXId

	-- DOCX name (keep in a log lookup in case main entry gets deDOCXed)
	SELECT @LogDOCXId = CodeId
	FROM tblDoc_LogLookup
	WHERE CodeDesc = @DOCXName

	IF @LogDOCXId IS NULL
	BEGIN
		INSERT INTO tblDoc_LogLookup (CodeDesc)
		VALUES (@DOCXName)

		SELECT @LogDOCXId = CodeId
		FROM tblDoc_LogLookup
		WHERE CodeDesc = @DOCXName
	END

	-- category description (keep in a log lookup in case main entry gets deDOCXed)
	IF @CatDesc IS NOT NULL
	BEGIN
		SELECT @LogCatId = CodeId
		FROM tblDoc_LogLookup
		WHERE CodeDesc = @CatDesc

		IF @LogCatId IS NULL
		BEGIN
			INSERT INTO tblDoc_LogLookup (CodeDesc)
			VALUES (@CatDesc)

			SELECT @LogCatId = CodeId
			FROM tblDoc_LogLookup
			WHERE CodeDesc = @CatDesc
		END
	END
	ELSE
		SET @LogCatId = 0

	DECLARE @SignatureReviewed BIT = 0

	IF EXISTS (
			SELECT 1
			FROM tblPuboptions
			WHERE OptionKey = 'General' AND OptionSubkey = 'IsESignatureOn' AND OptionValue IN ('yes', 'true', '1')
			) AND NOT EXISTS (
			SELECT 1
			FROM tblPuboptions
			WHERE OptionKey = 'General' AND OptionSubkey = 'IsESignatureReviewOn' AND OptionValue IN ('yes', 'true', '1')
			)
		SET @SignatureReviewed = 1;

	--------------------------------
	-- Log Generated DOCXs
	--------------------------------
	BEGIN TRY
		BEGIN TRANSACTION

		-- main log
		SET @GenDate = GETDATE()

		INSERT INTO tblDOCXLog (SystemType, ScreenId, DOCXId, DOCXFile, LogDOCXId, LogCatId, DataKey, GenDate, GenBy, DataKeyValue)
		--VALUES (@SystemType, @ScreenId, @DOCXId, @DOCXFile, @LogDOCXId, @LogCatId, @DataKey, @GenDate, @GenBy )
		SELECT @SystemType, @ScreenId, @DOCXId, @DOCXFile, @LogDOCXId, @LogCatId, @DataKey, @GenDate, @GenBy, DataKeyValue
		FROM tmpDOCX_GenLog
		WHERE SessionId = @SessionId AND DOCXId = @DOCXId

		SET @DOCXLogId = SCOPE_IDENTITY()

		-- log into EFS_log table
		INSERT INTO tblEFS_Log (SystemType, ModuleId, LogEfsDocId, EfsFile, DataKey, DataKeyValue, PageNo, [PageCount], GenDate, GenBy, ItemId, Signatory, SignatureReviewed)
		SELECT @SystemType, @ScreenId, @DOCXId, @DOCXFile, @DataKey, DataKeyValue, - 1, - 1, @GenDate, @GenBy, @ItemId, @Signatory, @SignatureReviewed
		FROM tmpDOCX_GenLog
		WHERE SessionId = @SessionId AND DOCXId = @DOCXId

		-- log detail
		--INSERT INTO tblDOCXLogDtl (DOCXLogId, DataKeyValue)
		--	SELECT @DOCXLogId, DataKeyValue 
		--		FROM tmpDOCX_GenLog WHERE SessionId = @SessionId AND DOCXId = @DOCXId
		-- clean up log
		DELETE
		FROM tmpDOCX_GenLog
		WHERE (DateCreated <= DATEADD(day, - 1, GETDATE())) -- OR (SessionId = @SessionId)

		COMMIT
	END TRY

	BEGIN CATCH
		IF @@TranCount > 0
			ROLLBACK TRAN

		EXEC procSysRaiseError
	END CATCH
END
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procSysDocsOut] (@SystemType VARCHAR(100) = NULL, @DocumentCode VARCHAR(5) = NULL, @DataKey VARCHAR(20) = NULL, @DataKeyValue INT = NULL, @LogId INT = NULL)
AS
BEGIN
	SET NOCOUNT ON

	DECLARE @sql VARCHAR(Max)
	DECLARE @ScreenCode VARCHAR(5)

	SET @DocumentCode = IsNull(@DocumentCode, 'All')

	IF (object_id('tempdb..#LogTmp') IS NOT NULL)
		DROP TABLE #LogTmp;

	CREATE TABLE #LogTmp (DocumentCode VARCHAR(20), DocumentType VARCHAR(50), DocLogId INT, Document NVARCHAR(2000), GeneratedOn DATETIME, GeneratedBy VARCHAR(20), ScreenCode VARCHAR(10), RecKey INT, ItemId NVARCHAR(250), LogFile VARCHAR(255), ForSignature BIT, SentToDocuSign BIT, SignatureQESetupId INT, SystemType VARCHAR(1), SignatureCompleted BIT, EnvelopeId NVARCHAR(255), SignerName NVARCHAR(100), SignerEmail NVARCHAR(500), SignerAnchorCode NVARCHAR(20), SignatureReviewed BIT);

	SELECT @ScreenCode = CASE @DataKey WHEN 'InvId' THEN 'Inv' WHEN 'AppId' THEN 'CA' WHEN 'TmkId' THEN 'Tmk' WHEN 'MatId' THEN 'GM' WHEN 'ActId' THEN 'Act' WHEN 'ActInvId' THEN 'ActInv' WHEN 'CostTrackId' THEN 'Cost' WHEN 'CostTrackInvId' THEN 'CostInv' END;

	IF @DocumentCode = 'All' OR @DocumentCode = 'QE'
	BEGIN
		INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
		SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, @ScreenCode, @DataKeyValue, ItemId
		FROM tblQELog
		WHERE SystemType = @systemtype AND DataKey = @DataKey AND DataKeyValue = @DataKeyValue

		IF (@DataKey = 'ActId')
		BEGIN
			IF @SystemType = 'P'
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DDId' AND DataKeyValue IN (
						SELECT DdId
						FROM tblPatDueDate dd
						INNER JOIN tblPatActionDue ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)

				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DelegationId' AND DataKeyValue IN (
						SELECT DelegationId
						FROM tblPatDueDateDelegation ddd
						INNER JOIN tblPatDueDate dd ON dd.DdID = ddd.DdId
						INNER JOIN tblPatActionDue ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)
			END
			ELSE IF @SystemType = 'T'
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DDId' AND DataKeyValue IN (
						SELECT DdId
						FROM tblTmkDueDate dd
						INNER JOIN tblTmkActionDue ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)

				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DelegationId' AND DataKeyValue IN (
						SELECT DelegationId
						FROM tblTmkDueDateDelegation ddd
						INNER JOIN tblTmkDueDate dd ON dd.DdID = ddd.DdId
						INNER JOIN tblTmkActionDue ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)
			END
			ELSE IF @SystemType = 'G'
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DDId' AND DataKeyValue IN (
						SELECT DdId
						FROM tblGMDueDate dd
						INNER JOIN tblGMActionDue ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)

				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DelegationId' AND DataKeyValue IN (
						SELECT DelegationId
						FROM tblGMDueDateDelegation ddd
						INNER JOIN tblGMDueDate dd ON dd.DdID = ddd.DdId
						INNER JOIN tblGMActionDue ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)
			END
		END

		IF (@DataKey = 'ActInvId')
		BEGIN
			IF @SystemType = 'P'
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'ActInv', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DDInvId' AND DataKeyValue IN (
						SELECT DdId
						FROM tblPatDueDateInv dd
						INNER JOIN tblPatActionDueInv ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)

				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'ActInv', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DelegationInvId' AND DataKeyValue IN (
						SELECT DelegationId
						FROM tblPatDueDateInvDelegation ddd
						INNER JOIN tblPatDueDateInv dd ON dd.DdID = ddd.DdId
						INNER JOIN tblPatActionDueInv ad ON ad.ActId = dd.ActId
						WHERE ad.ActId = @DataKeyValue
						)
			END
		END

		IF (@DataKey = 'InvId')
		BEGIN
			IF EXISTS (
					SELECT 1
					FROM tblPubOptions
					WHERE OptionSubKey = 'isInventionActionOn' AND OptionValue = 'yes'
					)
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'ActInv', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'ActInvId' AND DataKeyValue IN (
						SELECT ActId
						FROM tblPatActionDueInv
						WHERE InvId = @DataKeyValue
						)
				
				UNION
				
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'ActInv', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'DDInvId' AND DataKeyValue IN (
						SELECT DdId
						FROM tblPatDueDateInv dd
						INNER JOIN tblPatActionDueInv ad ON ad.ActId = dd.ActId
						WHERE ad.InvId = @DataKeyValue
						)
			END

			IF EXISTS (
					SELECT 1
					FROM tblPubOptions
					WHERE OptionSubKey = 'isInventionCostTrackingOn' AND OptionValue = 'yes'
					)
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
				SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'CostInv', DataKeyValue, ItemId
				FROM tblQELog
				WHERE SystemType = @systemtype AND DataKey = 'CostTrackInvId' AND DataKeyValue IN (
						SELECT CostTrackInvId
						FROM tblPatCostTrackingInv
						WHERE InvId = @DataKeyValue
						)
			END
		END

		IF (@DataKey = 'AppId')
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Inv', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'InvId' AND DataKeyValue IN (
					SELECT InvId
					FROM tblPatCountryApplication
					WHERE AppId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'ActId' AND DataKeyValue IN (
					SELECT ActId
					FROM tblPatActionDue
					WHERE AppId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'DDId' AND DataKeyValue IN (
					SELECT DdId
					FROM tblPatDueDate dd
					INNER JOIN tblPatActionDue ad ON ad.ActId = dd.ActId
					WHERE ad.AppId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Cost', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'CostTrackId' AND DataKeyValue IN (
					SELECT CostTrackId
					FROM tblPatCostTracking
					WHERE AppId = @DataKeyValue
					)
		ELSE IF (@DataKey = 'TmkId')
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'ActId' AND DataKeyValue IN (
					SELECT ActId
					FROM tblTmkActionDue
					WHERE TmkId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'DDId' AND DataKeyValue IN (
					SELECT DdId
					FROM tblTmkDueDate dd
					INNER JOIN tblTmkActionDue ad ON ad.ActId = dd.ActId
					WHERE ad.TmkId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Cost', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'CostTrackId' AND DataKeyValue IN (
					SELECT CostTrackId
					FROM tblTmkCostTracking
					WHERE TmkId = @DataKeyValue
					)
		ELSE IF (@DataKey = 'MatId')
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId)
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'ActId' AND DataKeyValue IN (
					SELECT ActId
					FROM tblGMActionDue
					WHERE MatId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Act', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'DDId' AND DataKeyValue IN (
					SELECT DdId
					FROM tblGMDueDate dd
					INNER JOIN tblGMActionDue ad ON ad.ActId = dd.ActId
					WHERE ad.MatId = @DataKeyValue
					)
			
			UNION
			
			SELECT 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy, 'Cost', DataKeyValue, ItemId
			FROM tblQELog
			WHERE SystemType = @systemtype AND DataKey = 'CostTrackId' AND DataKeyValue IN (
					SELECT CostTrackId
					FROM tblGMCostTracking
					WHERE MatId = @DataKeyValue
					)
	END

	IF @DocumentCode = 'All' OR @DocumentCode = 'Let'
	BEGIN
		DECLARE @IsESignatureOn BIT = 0

		IF EXISTS (
				SELECT 1
				FROM tblPubOptions
				WHERE OptionKey = 'General' AND OptionSubkey = 'IsESignatureOn' AND OptionValue IN ('yes', 'true', '1')
				)
			SET @IsESignatureOn = 1

		INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
		SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, @ScreenCode, @DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
		FROM tblLetLog AS main
		INNER JOIN tblLetMain s ON s.LetId = main.LetId
		INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
		LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
		WHERE main.SystemType = @systemtype AND main.DataKey = @DataKey AND dtl.DataKeyValue = @DataKeyValue

		IF (@DataKey = 'AppId')
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Inv', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'InvId' AND dtl.DataKeyValue IN (
					SELECT InvId
					FROM tblPatCountryApplication
					WHERE AppId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'ActId' AND DataKeyValue IN (
					SELECT ActId
					FROM tblPatActionDue
					WHERE AppId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'DDId' AND DataKeyValue IN (
					SELECT DDId
					FROM tblPatDueDate dd
					INNER JOIN tblPatActionDue ad ON ad.ActId = dd.ActId
					WHERE ad.AppId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Cost', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'CostTrackId' AND DataKeyValue IN (
					SELECT CostTrackId
					FROM tblPatCostTracking
					WHERE AppId = @DataKeyValue
					)
		ELSE IF (@DataKey = 'InvId')
		BEGIN
			IF EXISTS (
					SELECT 1
					FROM tblPubOptions
					WHERE OptionSubKey = 'isInventionActionOn' AND OptionValue = 'yes'
					)
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
				SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'ActInv', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
				FROM tblLetLog AS main
				INNER JOIN tblLetMain s ON s.LetId = main.LetId
				INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
				LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
				WHERE main.SystemType = @systemtype AND main.DataKey = 'ActInvId' AND DataKeyValue IN (
						SELECT ActId
						FROM tblPatActionDueInv
						WHERE InvId = @DataKeyValue
						)
				
				UNION
				
				SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'ActInv', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
				FROM tblLetLog AS main
				INNER JOIN tblLetMain s ON s.LetId = main.LetId
				INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
				LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
				WHERE main.SystemType = @systemtype AND main.DataKey = 'DDInvId' AND DataKeyValue IN (
						SELECT DDId
						FROM tblPatDueDateInv dd
						INNER JOIN tblPatActionDueInv ad ON ad.ActId = dd.ActId
						WHERE ad.InvId = @DataKeyValue
						)
			END

			IF EXISTS (
					SELECT 1
					FROM tblPubOptions
					WHERE OptionSubKey = 'isInventionCostTrackingOn' AND OptionValue = 'yes'
					)
			BEGIN
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
				SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'CostInv', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
				FROM tblLetLog AS main
				INNER JOIN tblLetMain s ON s.LetId = main.LetId
				INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
				LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
				WHERE main.SystemType = @systemtype AND main.DataKey = 'CostTrackInvId' AND DataKeyValue IN (
						SELECT CostTrackInvId
						FROM tblPatCostTrackingInv
						WHERE InvId = @DataKeyValue
						)
			END
		END
		ELSE IF (@DataKey = 'TmkId')
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'ActId' AND DataKeyValue IN (
					SELECT ActId
					FROM tblTmkActionDue
					WHERE TmkId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'DDId' AND DataKeyValue IN (
					SELECT DDId
					FROM tblTmkDueDate dd
					INNER JOIN tblTmkActionDue ad ON ad.ActId = dd.ActId
					WHERE ad.TmkId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Cost', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'CostTrackId' AND DataKeyValue IN (
					SELECT CostTrackId
					FROM tblTmkCostTracking
					WHERE TmkId = @DataKeyValue
					)
		ELSE IF (@DataKey = 'MatId')
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'ActId' AND DataKeyValue IN (
					SELECT ActId
					FROM tblGMActionDue
					WHERE MatId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'DDId' AND DataKeyValue IN (
					SELECT DDId
					FROM tblGMDueDate dd
					INNER JOIN tblGMActionDue ad ON ad.ActId = dd.ActId
					WHERE ad.MatId = @DataKeyValue
					)
			
			UNION
			
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Cost', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'CostTrackId' AND DataKeyValue IN (
					SELECT CostTrackId
					FROM tblGMCostTracking
					WHERE MatId = @DataKeyValue
					)
		ELSE IF (@DataKey = 'ActId')
		BEGIN
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'Act', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'DDId' AND (
					(
						@SystemType = 'P' AND DataKeyValue IN (
							SELECT DDId
							FROM tblPatDueDate
							WHERE ActId = @DataKeyValue
							)
						) OR (
						@SystemType = 'T' AND DataKeyValue IN (
							SELECT DDId
							FROM tblTmkDueDate
							WHERE ActId = @DataKeyValue
							)
						) OR (
						@SystemType = 'G' AND DataKeyValue IN (
							SELECT DDId
							FROM tblGMDueDate
							WHERE ActId = @DataKeyValue
							)
						)
					)
		END
		ELSE IF (@DataKey = 'ActInvId')
		BEGIN
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, ForSignature, SentToDocuSign, LogFile, SignatureQESetupId, SystemType, SignatureCompleted, EnvelopeId, SignatureReviewed)
			SELECT DISTINCT 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy, 'ActInv', DataKeyValue, main.ItemId, CASE WHEN @IsESignatureOn = 1 AND s.ForSignature = 1 THEN 1 ELSE 0 END, main.SentToDocuSign, main.LetFile, s.SignatureQESetupId, main.SystemType, main.SignatureCompleted, main.EnvelopeId, main.SignatureReviewed
			FROM tblLetLog AS main
			INNER JOIN tblLetMain s ON s.LetId = main.LetId
			INNER JOIN tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			WHERE main.SystemType = @systemtype AND main.DataKey = 'DDInvId' AND (
					(
						@SystemType = 'P' AND DataKeyValue IN (
							SELECT DDId
							FROM tblPatDueDateInv
							WHERE ActId = @DataKeyValue
							)
						)
					)
		END
	END

	IF EXISTS (
			SELECT 1
			FROM tblPubOptions
			WHERE OptionKey = 'General' AND OptionSubkey = 'IsEFSOn' AND OptionValue = 'yes'
			)
	BEGIN
		IF @DocumentCode = 'All' OR @DocumentCode = 'EFS'
		BEGIN
			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, LogFile, ForSignature, SignatureQESetupId, SentToDocuSign, SystemType, SignatureCompleted, EnvelopeId, SignerAnchorCode, SignatureReviewed)
			SELECT 'EFS', 'Electronic Forms', logMain.EfsLogId, Left(logLookup.CodeDesc + CASE WHEN IsNull(logMain.PageNo, 0) > 0 THEN ' (' + cast(PageNo AS VARCHAR) + '/' + cast([PageCount] AS VARCHAR) + ')' ELSE '' END, 500), logMain.GenDate, logMain.GenBy, @ScreenCode, @DataKeyValue, logMain.ItemId, logMain.EfsFile, efs.ForSignature, efs.SignatureQESetupId, logMain.SentToDocuSign, logMain.SystemType, logMain.SignatureCompleted, logMain.EnvelopeId, efs.AnchorCode, logMain.SignatureReviewed
			FROM tblEFS_Log AS logMain
			LEFT OUTER JOIN tblDoc_LogLookup AS logLookup ON logMain.LogEfsDocId = logLookup.CodeId
			LEFT JOIN tblEFS efs ON efs.DocDesc = logLookup.CodeDesc
			WHERE (logMain.SystemType = @SystemType) AND (logMain.DataKey = @DataKey) AND (logMain.DataKeyValue = @DataKeyValue) AND (EfsFile NOT LIKE '%.docx' AND EfsFile NOT LIKE '%.doc')

			INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey, ItemId, LogFile, ForSignature, SignatureQESetupId, SentToDocuSign, SystemType, SignatureCompleted, EnvelopeId, SignerAnchorCode, SignatureReviewed)
			SELECT 'EFS', 'Electronic Forms', logMain.EfsLogId, docx.DOCXName + ' - DOCX', logMain.GenDate, logMain.GenBy, @ScreenCode, @DataKeyValue, logMain.ItemId, logMain.EfsFile, 0, NULL, logMain.SentToDocuSign, logMain.SystemType, logMain.SignatureCompleted, logMain.EnvelopeId, NULL, logMain.SignatureReviewed
			FROM tblEFS_Log AS logMain
			LEFT OUTER JOIN tblDOCXMain AS docx ON logMain.LogEfsDocId = docx.DOCXId
			WHERE (logMain.SystemType = @SystemType) AND (logMain.DataKey = @DataKey) AND (logMain.DataKeyValue = @DataKeyValue) AND (EfsFile LIKE '%.docx' OR EfsFile LIKE '%.doc')

			UPDATE tmp
			SET tmp.SignerName = CASE WHEN logMain.Signatory = 'Attorney1' THEN atty1.AttorneyName WHEN logMain.Signatory = 'Attorney2' THEN atty2.AttorneyName WHEN logMain.Signatory = 'Attorney3' THEN atty3.AttorneyName WHEN logMain.Signatory = 'Attorney4' THEN atty4.AttorneyName WHEN logMain.Signatory = 'Attorney5' THEN atty5.AttorneyName END, tmp.SignerEmail = CASE WHEN logMain.Signatory = 'Attorney1' THEN atty1.Email WHEN logMain.Signatory = 'Attorney2' THEN atty2.Email WHEN logMain.Signatory = 'Attorney3' THEN atty3.Email WHEN logMain.Signatory = 'Attorney4' THEN atty4.Email WHEN logMain.Signatory = 'Attorney5' THEN atty5.Email END
			FROM #LogTmp tmp
			INNER JOIN tblEFS_Log logMain WITH (NOLOCK) ON logMain.EfsLogId = tmp.DocLogId
			INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON ca.AppId = logMain.DataKeyValue
			INNER JOIN tblPatInvention inv WITH (NOLOCK) ON ca.InvId = inv.InvId
			LEFT JOIN tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1Id = atty1.AttorneyId
			LEFT JOIN tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2Id = atty2.AttorneyId
			LEFT JOIN tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3Id = atty3.AttorneyId
			LEFT JOIN tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4Id = atty4.AttorneyId
			LEFT JOIN tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5Id = atty5.AttorneyId
			WHERE tmp.DocumentCode = 'EFS'
		END
	END

	--Reminders begin
	DECLARE @UserName NVARCHAR(256) = Cast(SESSION_CONTEXT(N'UserName') AS NVARCHAR(256))
	DECLARE @ShowReminders BIT = Coalesce((
				SELECT 1
				FROM tblPubOptions
				WHERE OptionKey = 'General' AND OptionSubKey = 'ShowReminderCorrespondence' AND OptionValue = 'yes'
				), Cast(0 AS BIT))

	IF @DocumentCode = 'All' OR @DocumentCode = 'REM'
	BEGIN
		IF Coalesce((
					SELECT 1
					FROM tblPubOptions
					WHERE OptionKey = 'AMS' AND OptionSubKey = 'ShowReminderCorrespondence' AND OptionValue = 'yes'
					), @ShowReminders) = 1 AND @SystemType = 'A' AND EXISTS (
				SELECT 1
				FROM tblCPiSystems
				WHERE Id = 'AMS' AND IsEnabled = 1
				) AND EXISTS (
				SELECT TOP 1 1
				FROM tblCPiUsers u
				LEFT OUTER JOIN tblCPiUserSystemRoles r ON u.Id = r.UserId
				WHERE (u.UserType IN (3, 99) OR r.SystemId = 'AMS') AND u.Email = @UserName
				)
		BEGIN
			IF @DataKey = 'AnnId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblAMSRemLog AS [log]
				INNER JOIN tblAMSRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblAMSRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.CPIClient
				INNER JOIN tblAMSDue due ON logDue.DueID = due.DueID
				WHERE due.AnnID = @DataKeyValue
			ELSE IF @DataKey = 'DueId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblAMSRemLog AS [log]
				INNER JOIN tblAMSRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblAMSRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.CPIClient
				WHERE logDue.DueID = @DataKeyValue
		END

		IF Coalesce((
					SELECT 1
					FROM tblPubOptions
					WHERE OptionKey = 'FF' AND OptionSubKey = 'ShowReminderCorrespondence' AND OptionValue = 'yes'
					), @ShowReminders) = 1 AND @SystemType = 'P' AND EXISTS (
				SELECT 1
				FROM tblCPiSystems
				WHERE Id = 'ForeignFiling' AND IsEnabled = 1
				) AND EXISTS (
				SELECT TOP 1 1
				FROM tblCPiUsers u
				LEFT OUTER JOIN tblCPiUserSystemRoles r ON u.Id = r.UserId
				WHERE (u.UserType IN (3, 99) OR r.SystemId = 'ForeignFiling') AND u.Email = @UserName
				)
		BEGIN
			IF @DataKey = 'InvId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblFFRemLog AS [log]
				INNER JOIN tblFFRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblFFRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.Client
				INNER JOIN tblPatDueDate patDue ON logDue.DueID = patDue.DDId
				INNER JOIN tblPatActionDue patAct ON patDue.ActId = patAct.ActId
				INNER JOIN tblPatCountryApplication patApp ON patAct.AppId = patApp.AppId
				WHERE patApp.InvId = @DataKeyValue
			ELSE IF @DataKey = 'AppId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblFFRemLog AS [log]
				INNER JOIN tblFFRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblFFRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.Client
				INNER JOIN tblPatDueDate patDue ON logDue.DueID = patDue.DDId
				INNER JOIN tblPatActionDue patAct ON patDue.ActId = patAct.ActId
				WHERE patAct.AppId = @DataKeyValue
			ELSE IF @DataKey = 'ActId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblFFRemLog AS [log]
				INNER JOIN tblFFRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblFFRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.Client
				INNER JOIN tblPatDueDate patDue ON logDue.DueID = patDue.DDId
				WHERE patDue.ActId = @DataKeyValue
		END

		IF Coalesce((
					SELECT 1
					FROM tblPubOptions
					WHERE OptionKey = 'RMS' AND OptionSubKey = 'ShowReminderCorrespondence' AND OptionValue = 'yes'
					), @ShowReminders) = 1 AND @SystemType = 'T' AND EXISTS (
				SELECT 1
				FROM tblCPiSystems
				WHERE Id = 'RMS' AND IsEnabled = 1
				) AND EXISTS (
				SELECT TOP 1 1
				FROM tblCPiUsers u
				LEFT OUTER JOIN tblCPiUserSystemRoles r ON u.Id = r.UserId
				WHERE (u.UserType IN (3, 99) OR r.SystemId = 'RMS') AND u.Email = @UserName
				)
		BEGIN
			IF @DataKey = 'TmkId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblRMSRemLog AS [log]
				INNER JOIN tblRMSRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblRMSRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.Client
				INNER JOIN tblTmkDueDate tmkDue ON logDue.DueID = tmkDue.DDId
				INNER JOIN tblTmkActionDue tmkAct ON tmkDue.ActId = tmkAct.ActId
				WHERE tmkAct.TmkId = @DataKeyValue
			ELSE IF @DataKey = 'ActId'
				INSERT INTO #LogTmp (DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy, ScreenCode, RecKey)
				SELECT DISTINCT 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName + '', email.SentDate, [log].UserID, NULL, @DataKeyValue
				FROM tblRMSRemLog AS [log]
				INNER JOIN tblRMSRemLogDue logDue ON [log].RemID = logDue.RemID
				INNER JOIN tblRMSRemLogEmail email ON email.RemID = [log].RemID AND email.Client = logDue.Client
				INNER JOIN tblTmkDueDate tmkDue ON logDue.DueID = tmkDue.DDId
				WHERE tmkDue.ActId = @DataKeyValue
		END
	END

	--Reminders end
	SET @sql = 'Select DocumentCode, DocumentType, DocLogId, Document + case when LogFile like ''%Signed.pdf'' then ''-Signed'' else '''' end as Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,LogFile,
	            cast(case when isnull(ForSignature,0)=1 and LogFile like ''%Signed.pdf'' then 0 else isnull(ForSignature,0) end as bit)  as ForSignature,
	            isnull(SentToDocuSign,0) as SentToDocuSign,isnull(SignatureQESetupId,0) as SignatureQESetupId, SystemType,isnull(SignatureCompleted,0) as SignatureCompleted,EnvelopeId,
				SignerName,SignerEmail, SignerAnchorCode, isnull(SignatureReviewed,0) as SignatureReviewed From #LogTmp Order By GeneratedOn DESC'

	EXEC (@sql)
END
GO
/* yi 20240204 end*/

/* jay 02/05/2024 begin */
IF (NOT EXISTS(SELECT 1 FROM tblCPiRoles WHERE [Id]='AuxiliaryNodelete'))
  INSERT INTO tblCPiRoles (Id, IsEnabled, [Name], NormalizedName)
  VALUES('AuxiliaryNodelete', 1, 'No Delete', 'AUXILIARYNODELETE')
  GO

  
IF (NOT EXISTS(SELECT 1 FROM tblCPiSystemRoles WHERE SystemId='Shared' AND RoleId='NoDelete'))
  INSERT INTO tblCPiSystemRoles (SystemId, RoleId)
  VALUES('Shared', 'NoDelete')
  GO
/* jay 02/05/2024 end */

/* ronald 02052024*/
--for idempotency
drop procedure if exists procSharePointToAzureBlobCleanup
go

IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'procSharePointToAzureBlobPrepare')
Begin
  drop procedure procSharePointToAzureBlobPrepare
  DROP TYPE [dbo].[TVP_SharePointToAzureBlobSync]
  CREATE TYPE [dbo].[TVP_SharePointToAzureBlobSync] AS TABLE(
	[Id] [varchar](255) NOT NULL,
	[Name] [varchar](255) NULL,
	[Key] [varchar](255) NULL,
	[DocLibrary] [varchar](255) NULL,
	[DocLibraryFolder] [varchar](255) NULL,
	[IsImage] [bit] NULL DEFAULT ((0)),
	[Author] [nvarchar](255) NULL,
	[IsPrivate] [bit] NULL DEFAULT ((0)),
	[DocUrl] [varchar](4000) NULL,
	[Remarks] [nvarchar](max) NULL,
	[IsDefault] [bit] NULL,
	[IsPrintOnReport] [bit] NULL,
	[Tags] [nvarchar](max) NULL,
	[IsVerified] [bit] NULL,
	[IncludeInWorkflow] [bit] NULL DEFAULT ((0)),
	[IsActRequired] [bit] NULL,
	[Source] [nvarchar](20) NULL
  )
End
go

create or ALTER         PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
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
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id)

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

		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActInvId' From tblSharePointToAzureBlobSyncLog lg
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

		Update lg Set lg.RecordId=cost.CostTrackInvId,lg.ScreenCode='Cost',lg.DataKey='CostTrackInvId' From tblSharePointToAzureBlobSyncLog lg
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
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog) lg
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
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1           
	and not exists(Select 1 From tblDocDocument doc Where doc.FolderId=fd.FolderId and doc.FileId=f.FileId)
	
	Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
    Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
	From tblDocDocument doc 
    Cross apply (Select Value From string_split(Tags,';')) tags
    Where doc.Tags > '' and Exists(Select 1 From @DocIds ids Where ids.Id=doc.DocId )

	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go


CREATE OR ALTER PROCEDURE [dbo].[procSharePointToAzureBlobCleanup] (
        @SystemType char(1),
		@DocLibrary varchar(255),
		@List as TVP_SharePointToAzureBlobSync readonly
) 
As 
Begin
    
	--make sure that sharepoint is on
	If Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue='1')
	Begin

	    Select f.FileId, d.DocId Into #docFileToDelete From tblDocFile f Inner Join tblDocDocument d on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		Where fd.SystemType=@SystemType and f.DriveItemId not in(Select Id From @List)

		--delete the non-existing
		Delete From tblDocDocument Where DocId In(Select DocId From #docFileToDelete)
		Delete From tblDocFile Where FileId In(Select FileId From #docFileToDelete)
		
		Update f Set f.UserFileName=l.[Name]  From tblDocFile f Inner Join tblDocDocument d on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		Inner Join @List l on l.Id=f.DriveItemId Where fd.SystemType=@SystemType and f.UserFileName <> l.[Name]

		--update existing
		if not exists(Select 1 from tblpuboptions where optionkey='General' and optionsubkey='IsSharePointIntegrationKeyFieldsOnly' and optionValue in('yes','true','1'))
		Begin
		   --do the tags first
		   Delete t From tblDocDocumentTag t Inner Join tblDocDocument d on t.DocId=d.DocId
		   Inner Join tblDocFile f on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		   Inner Join @List l on l.Id=f.DriveItemId Where fd.SystemType=@SystemType and
		                isnull(d.Tags,'') <> isnull(l.Tags,'')
           
		   Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
			Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
			From tblDocDocument doc 
			Cross apply (Select Value From string_split(Tags,';')) tags
			Where doc.Tags > '' and not  Exists(Select 1 From tblDocDocumentTag t Where t.DocId=doc.DocId )

  		   Update d Set  d.IsPrivate = isnull(l.IsPrivate,0),
		                d.DocUrl = isnull(l.DocUrl,''),
						d.Remarks = isnull(l.Remarks,''),
						d.IsDefault = isnull(l.IsDefault,0),
		  	            d.IsPrintOnReport = isnull(l.IsPrintOnReport,0),
						d.IsVerified = isnull(l.IsVerified,0),
						d.IncludeInWorkflow = isnull(l.IncludeInWorkflow,0),
						d.IsActRequired = isnull(l.IsActRequired,0),
						d.[Source] = isnull(l.[Source],''),
						d.[Tags] = isnull(l.[Tags],'')
		   From tblDocFile f Inner Join tblDocDocument d on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		   Inner Join @List l on l.Id=f.DriveItemId Where fd.SystemType=@SystemType and
		                isnull(d.IsPrivate,0) <> isnull(l.IsPrivate,0) or
		                isnull(d.DocUrl,'') <> isnull(l.DocUrl,'') or
						isnull(d.Remarks,'') <> isnull(l.Remarks,'') or
						isnull(d.IsDefault,0) <> isnull(l.IsDefault,0) or
		  	            isnull(d.IsPrintOnReport,0) <> isnull(l.IsPrintOnReport,0) or
						isnull(d.IsVerified,0) <> isnull(l.IsVerified,0) or
						isnull(d.IncludeInWorkflow,0) <> isnull(l.IncludeInWorkflow,0) or
						isnull(d.IsActRequired,0) <> isnull(l.IsActRequired,0) or
						isnull(d.[Source],'') <> isnull(l.[Source],'') or
						isnull(d.[Tags],'') <> isnull(l.[Tags],'')

		End

		if exists(Select 1 from tblpuboptions where optionkey='General' and optionsubkey='IsCognitiveSearchOn' and optionValue in('yes','true','1'))
		Begin
			--already processed, need to be removed
			Update lg Set lg.UpdateType='D', lg.Processed=0 From tblSharePointToAzureBlobSyncLog lg 
			Where DocLibrary=@DocLibrary and UpdateType='I' and Processed=1 and  not Exists(Select 1 From @List lst Where lst.Id=lg.DriveItemId)

			--not processed yet, just delete
			Delete lg  From tblSharePointToAzureBlobSyncLog lg 
			Where DocLibrary=@DocLibrary and UpdateType='I' and Processed <> 1 and  not Exists(Select 1 From @List lst Where lst.Id=lg.DriveItemId)

		End

	End

End
go
/* ronald 02052024 end*/
/* ty 20240207 */
UPDATE tblQERoleSource
SET SourceSQL = 'SELECT TOP 1000 1 AS TableLevel, ''D'' AS ParentTable, ParentID, ''I'' AS RoleType, 1 AS RoleClass, ''Inventor'' AS EntityTitle, EntityCode, EntityFullName, EntityEmail FROM (SELECT TOP (100) PERCENT disclosure.DMSId AS ParentID, LEFT(inventor.FirstName, 1) + LEFT(inventor.LastName, 1) AS EntityCode, inventor.Inventor AS EntityFullName, inventor.Email AS EntityEmail, dmsInventor.OrderOfEntry FROM dbo.tblPatInventor AS inventor INNER JOIN dbo.tblDMSDisclosure AS disclosure INNER JOIN dbo.tblDMSInventor AS dmsInventor ON disclosure.DMSId = dmsInventor.DMSId ON inventor.InventorID = dmsInventor.InventorID WHERE (SELECT OptionValue FROM tblPubOptions WHERE OptionSubKey = ''IsNonEmployeeEmail_On'' AND OptionKey = ''DMS'') = ''yes'' UNION SELECT TOP (100) PERCENT disclosure.DMSId AS ParentID, LEFT(inventor.FirstName, 1) + LEFT(inventor.LastName, 1) AS EntityCode, inventor.Inventor AS EntityFullName, inventor.Email AS EntityEmail, dmsInventor.OrderOfEntry FROM dbo.tblPatInventor AS inventor INNER JOIN dbo.tblDMSDisclosure AS disclosure INNER JOIN dbo.tblDMSInventor AS dmsInventor ON disclosure.DMSId = dmsInventor.DMSId ON inventor.InventorID = dmsInventor.InventorID WHERE (SELECT OptionValue FROM tblPubOptions WHERE OptionSubKey = ''IsNonEmployeeEmail_On'' AND OptionKey = ''DMS'') = ''no'' AND dmsInventor.IsNonEmployee = 0) AS inventor ORDER BY inventor.OrderOfEntry'
WHERE SystemType = 'D' AND RoleType = 'I' AND RoleName = 'Inventor'
GO
/* ty 20240207 end*/

/* ronald 20240208*/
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
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id)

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
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog) lg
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
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1           
	and not exists(Select 1 From tblDocDocument doc Where doc.FolderId=fd.FolderId and doc.FileId=f.FileId)
	
	Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
    Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
	From tblDocDocument doc 
    Cross apply (Select Value From string_split(Tags,';')) tags
    Where doc.Tags > '' and Exists(Select 1 From @DocIds ids Where ids.Id=doc.DocId )

	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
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

IF (NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='IsSharePointCopyDocsOnDesignation'))
  INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
  VALUES('General', 'IsSharePointCopyDocsOnDesignation', 'no', 'yes/no? When designating, copy documents from source to designated application or trademark')
  GO
go
/* ronald 20240208 end*/

/* Yi 20240209 */
SET NOCOUNT ON
GO
DECLARE @taskName varchar(100)
DECLARE @MainControlID int

SET @taskName = 'TMView_Main'
SET @MainControlID = 26

DELETE FROM tblTLSchMain WHERE SchedCode = @taskName
DBCC CHECKIDENT (tblTLSchMain, RESEED)
INSERT INTO tblTLSchMain (SchedCode, SchedDesc, SchedFreq, SchedFreqSub, SchedFreqMonOption, SchedDay, IsActive)
VALUES(@taskName, @taskName, 2, 1, 1, 2, 1)

DELETE FROM tblTLDloadControl WHERE MainControlCode = @taskName
--DBCC CHECKIDENT (tblTLDloadControl, RESEED)
INSERT INTO tblTLDloadControl (MainControlID, MainControlCode, Country, DefaultValue, ProcessOrder, DownloadMode, NoParse, [Description], Details, WebSite, NoHitsBatch, LinkNoHits, URLGroup, MainLink, SubLink, WLModuleID, WLMainID, AllowMassDownload, InUse, InUseWeb, HasDocuments, Downloader, Repository)
VALUES (@MainControlID, @taskName, '%%', 0, 50, 'U', 0, @taskName, @taskName, 'TMView', 10, 1, @taskName, 1, 0, 0, 0, 1, 1, 1, 1, 'tmviewdownloader', 'tmview_main')

EXEC procTL_SyncTMS_Insert

DECLARE @SchedID int
SELECT @SchedID = SchedID FROM tblTLSchMain WHERE SchedCode = @taskName

DELETE FROM tblTLSchParam WHERE SchedID = @SchedID
DBCC CHECKIDENT (tblTLSchParam, RESEED)
INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'Country', 10, '''BR'', ''CA'', ''CN'', ''DE'', ''FR'', ''GB'', ''IL'', ''IN'', ''JP'', ''KR'', ''MX'', ''PH'', ''SG'', ''VN'', ''BE'', ''NL'', ''LU''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'CaseType', 10, '''ORD'', ''PRI'', ''MPR'', ''IR''')
--VALUES(@SchedID, 'CaseType', 50, '''ORD'' OR CaseType = ''PRI''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'ActiveSwitch', 50, '1')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'TrademarkStatus', 10, '''Registered'', ''Pending''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1, Sort)
VALUES(@SchedID, 'LastWebCheckDate', 80, 'null or lastwebcheckdate < getdate()', 'A')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1, Sort)
VALUES(@SchedID, 'CaseNumber', 20, '%%', 'A')

DELETE FROM tblTLSchPTOSite WHERE SchedID = @SchedID OR MainControlID = @MainControlID
DBCC CHECKIDENT (tblTLSchPTOSite, RESEED)
INSERT INTO tblTLSchPTOSite (SchedID, MainControlID)
VALUES (@SchedID, @MainControlID)
GO

SET NOCOUNT OFF
GO

UPDATE tblWLHitsLimit
SET NoHitsBatch = 300
WHERE WebSite = 'TMView'
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveBR_MainData] 
	@TLTmkId INT, 
	@Biblio AS	TVP_TL_BR_Main readonly, 
	@Goods AS TVP_TL_BR_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, NextRenewalDate, CurrentStatus, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, t1.NextRenewalDate, left(t1.CurrentStatus, 255), @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), NULL, ApplicantCountry, @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveCA_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_CA_Main readonly, 
	@Goods AS TVP_TL_CA_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.StatusDate, NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255), t1.StatusDate = t2.StatusDate, t1.LastWebUpdate = @LastWebUpdate, t1.NextRenewalDate = t2.NextRenewalDate
	FROM tblTLSearchBiblio t1
	CROSS APPLY (
		SELECT *
		FROM @Biblio
		) t2
	WHERE t1.TLTmkId = @TLTmkId

	--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 
	-- TrademarkName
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveCN_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_CN_Main readonly, 
	@Goods AS TVP_TL_CN_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.StatusDate, NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255), t1.StatusDate = t2.StatusDate, t1.LastWebUpdate = @LastWebUpdate, t1.NextRenewalDate = t2.NextRenewalDate
	FROM tblTLSearchBiblio t1
	CROSS APPLY (
		SELECT *
		FROM @Biblio
		) t2
	WHERE t1.TLTmkId = @TLTmkId

	--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 
	-- TrademarkName
	DELETE
	FROM tblTLSearchTrademarkName
	WHERE TLTmkId = @TLTmkId

	INSERT INTO tblTLSearchTrademarkName (TLTmkID, TrademarkName, [Language], LastWebUpdate)
	SELECT @TLTmkID, left(t1.TrademarkName, 100), 'CN', @LastWebUpdate
	FROM @Biblio t1

	-- Applicant/Owner
	DELETE
	FROM tblTLSearchApplicant
	WHERE TLTmkId = @TLTmkId

	INSERT INTO tblTLSearchApplicant (TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, LastWebUpdate)
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), Left(replace(t1.ApplicantAddress, '\n', ''), 100), @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveDE_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_DE_Main readonly, 
	@Goods AS TVP_TL_DE_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.StatusDate, NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255), t1.StatusDate = t2.StatusDate, t1.LastWebUpdate = @LastWebUpdate, t1.NextRenewalDate = t2.NextRenewalDate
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
	SELECT @TLTmkID, left(t1.TrademarkName, 100), 'DE', @LastWebUpdate
	FROM @Biblio t1

	-- Applicant/Owner
	DELETE
	FROM tblTLSearchApplicant
	WHERE TLTmkId = @TLTmkId

	INSERT INTO tblTLSearchApplicant (TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), Left(replace(t1.ApplicantAddress, '\n', ''), 100), '', @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveGB_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_GB_Main readonly, 
	@Goods AS TVP_TL_GB_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveIL_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_IL_Main readonly, 
	@Goods AS TVP_TL_IL_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), Left(replace(t1.ApplicantAddress, '\n', ''), 100), NULL, @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveIN_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_IN_Main readonly, 
	@Goods AS TVP_TL_IN_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveJP_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_JP_Main readonly, 
	@Goods AS TVP_TL_JP_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.StatusDate, NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255), t1.StatusDate = t2.StatusDate, t1.LastWebUpdate = @LastWebUpdate, t1.NextRenewalDate = t2.NextRenewalDate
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
	SELECT @TLTmkID, left(t1.TrademarkName, 100), 'JP', @LastWebUpdate
	FROM @Biblio t1

	-- Applicant/Owner
	DELETE
	FROM tblTLSearchApplicant
	WHERE TLTmkId = @TLTmkId

	INSERT INTO tblTLSearchApplicant (TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), Left(replace(t1.ApplicantAddress, '\n', ''), 100), '', @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveKR_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_KR_Main readonly, 
	@Goods AS TVP_TL_KR_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.StatusDate, t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255), t1.StatusDate = t2.StatusDate, t1.LastWebUpdate = @LastWebUpdate, t1.NextRenewalDate = t2.NextRenewalDate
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
	SELECT @TLTmkID, left(t1.TrademarkName, 100), 'KR', @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveMX_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_MX_Main readonly, 
	@Goods AS TVP_TL_MX_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SavePH_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_PH_Main readonly, 
	@Goods AS TVP_TL_PH_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveSG_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_SG_Main readonly, 
	@Goods AS TVP_TL_SG_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), NULL, ApplicantCountry, @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveVN_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_VN_Main readonly,
	@Goods AS TVP_TL_VN_Goods readonly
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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
	SELECT @TLTmkID, 1, Left(t1.Applicant, 100), NULL, ApplicantCountry, @LastWebUpdate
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveWO_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_WO_Main readonly, 
	@Goods AS TVP_TL_WO_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- TMView Chinese Case needs class
ALTER PROCEDURE [dbo].[procTLRecordsToProcessGet]
	@Country CHAR(2),
	@JobId INT
AS
SET NOCOUNT ON

	-- TMView Chinese Case needs class; TMView main processes all country
	IF (@Country = 'CN' OR @Country = '%%')
		SELECT t.TLTmkID AS RecId,
			IsNull(t.TMSCaseNumber, '') AS CaseNumber,
			IsNull(t.TMSCountry, '') AS Country,
			IsNull(t.TMSSubCase, '') AS SubCase,
			IsNull(t.TMSCaseType, '') AS CaseType,
			CASE 
				WHEN t.TMSAppNo IS NULL OR t.TMSAppNo = ''
					THEN IsNull(b.AppNo, '')
				ELSE t.TMSAppNo
				END AS AppNo,
			IsNull(t.TMSPubNo, '') AS PubNo,
			IsNull(t.TMSRegNo, '') AS PatRegNo,
			t.TMSFilDate AS FilDate,
			t.TMSPubDate AS PubDate,
			t.TMSRegDate AS IssRegDate,
			t.LastWebCheckStart,
			t.LastWebCheckDate,
			IsNull(t.ParseFlag, 0) AS ParseFlag,
			t.JobId,
			CASE 
				WHEN IsNull(t.TMSCountry, '') = 'CN' AND IsNull(t.TMSCaseType, '') IN ('ORD', 'PRI')
					THEN ISNULL(class.Class, '') 
				ELSE ''
				END AS ClassNo
		FROM tmpTLDLoadRecs t
		LEFT JOIN tblTLSearchBiblio b ON t.tltmkid = b.tltmkid
		LEFT JOIN tblTLSearch ts ON ts.TLTmkID = t.TLTmkID
		--LEFT JOIN tblTmkTrademarkClass C ON C.TmkId = ts.TMSTmkID
		--LEFT JOIN tblTmkStandardGood SD ON C.ClassId = SD.ClassId
		OUTER APPLY(SELECT TOP 1 SD.Class FROM tblTmkTrademarkClass C INNER JOIN tblTmkStandardGood SD ON C.ClassId = SD.ClassId WHERE C.TmkId = ts.TMSTmkID) class
		WHERE t.JobId = @JobId --AND t.TMSCountry = @Country AND t.LastWebCheckDate IS NULL
		ORDER BY t.SequenceID
	ELSE
		SELECT t.TLTmkID AS RecId,
			IsNull(t.TMSCaseNumber, '') AS CaseNumber,
			IsNull(t.TMSCountry, '') AS Country,
			IsNull(t.TMSSubCase, '') AS SubCase,
			IsNull(t.TMSCaseType, '') AS CaseType,
			CASE 
				WHEN t.TMSAppNo IS NULL OR t.TMSAppNo = ''
					THEN IsNull(b.AppNo, '')
				ELSE t.TMSAppNo
				END AS AppNo,
			IsNull(t.TMSPubNo, '') AS PubNo,
			IsNull(t.TMSRegNo, '') AS PatRegNo,
			t.TMSFilDate AS FilDate,
			t.TMSPubDate AS PubDate,
			t.TMSRegDate AS IssRegDate,
			t.LastWebCheckStart,
			t.LastWebCheckDate,
			IsNull(t.ParseFlag, 0) AS ParseFlag,
			t.JobId,
			'' AS ClassNo
		FROM tmpTLDLoadRecs t
		LEFT JOIN tblTLSearchBiblio b ON t.tltmkid = b.tltmkid
		WHERE t.JobId = @JobId AND t.TMSCountry = @Country AND t.LastWebCheckDate IS NULL
		ORDER BY t.SequenceID
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTLRecordsToProcessLoad] 
	@JobId INT,
	@SchedId INT,
	@JobSource CHAR(1),
	@LastWebUpdate DATETIME,
	@IPAddress VARCHAR(19) = '1'
AS
SET NOCOUNT ON

	CREATE TABLE #tmpCountryToDL (
		Country CHAR(2),
		NoRecsToDL INT
		)

	CREATE TABLE #qryTLDLoad_NoRecsSite (
		WebSite VARCHAR(50),
		NoRecsSite INT
		)

	IF UPPER(@JobSource) = 'S' /* scheduled download */
	BEGIN
		INSERT INTO #qryTLDLoad_NoRecsSite (
			WebSite,
			NoRecsSite
			)
		SELECT t1.WebSite,
			t1.NoHitsBatch / SUM(t3.LinkNoHits)
		FROM tmpTLDLoadHitsBatch t1
		INNER JOIN tblTLDLoadControl t3 ON t1.WebSite = t3.WebSite
		INNER JOIN tblTLSchPTOSite t2 ON t3.MainControlID = t2.MainControlID
		WHERE t1.JobId = @JobId AND t2.SchedId = @SchedId
		GROUP BY t1.WebSite,
			t1.NoHitsBatch

		INSERT INTO #tmpCountryToDL
		SELECT t1.Country --, t1.Website, t2.schedid
			,
			Min(t3.NoRecsSite) AS NoRecsToDLoad
		FROM tblTLDLoadControl t1
		INNER JOIN tblTLSchPTOSite t2 ON t1.MainControlID = t2.MainControlID
		INNER JOIN #qryTLDLoad_NoRecsSite t3 ON t1.WebSite = t3.WebSite
		WHERE t2.SchedId = @SchedId
		GROUP BY t1.Country
	END
	ELSE /* interactive download */
	BEGIN
		IF (
				EXISTS (
					SELECT count(*)
					FROM tblTLDLoadJobDataSource
					WHERE JobId = @JobId
					HAVING count(*) > 1
					)
				)
		BEGIN
			INSERT INTO #qryTLDLoad_NoRecsSite (
				WebSite,
				NoRecsSite
				)
			SELECT t1.WebSite,
				t1.NoHitsBatch / SUM(t3.LinkNoHits)
			FROM tmpTLDLoadHitsBatch t1
			INNER JOIN tblTLDLoadControl t3 ON t1.WebSite = t3.WebSite
			INNER JOIN tblTLScrPTOSite t2 ON t3.MainControlID = t2.MainControlID
			WHERE t1.JobId = @JobId AND t2.ScrId = @SchedId
			GROUP BY t1.WebSite,
				t1.NoHitsBatch

			INSERT INTO #tmpCountryToDL
			SELECT t1.Country --, t1.Website, t2.schedid
				,
				Min(t3.NoRecsSite) AS NoRecsToDLoad
			FROM tblTLDLoadControl t1
			INNER JOIN tblTLScrPTOSite t2 ON t1.MainControlID = t2.MainControlID
			INNER JOIN #qryTLDLoad_NoRecsSite t3 ON t1.WebSite = t3.WebSite
			WHERE t2.ScrId = @SchedId
			GROUP BY t1.Country
		END
		ELSE
		BEGIN
			--for interactive
			INSERT INTO #tmpCountryToDL
			SELECT DISTINCT t1.Country,
				CASE 
					WHEN t3.DailyHitsLimit - IsNull(t4.CurrentNoHits, 0) - Sum(t1.LinkNoHits) >= 0
						THEN 1
					ELSE 0
					END
			FROM tblTLDLoadControl t1
			INNER JOIN tblTLScrPTOSite t2 ON t1.MainControlID = t2.MainControlID
			INNER JOIN tblWLHitsLimit t3 ON t1.WebSite = t3.WebSite
			LEFT OUTER JOIN tblWLHitsLimitIP t4 ON t3.WebSiteId = t4.WebSiteId AND t4.IPAddress = @IPAddress
			WHERE t2.ScrID = @SchedId
			GROUP BY t1.Country,
				t3.DailyHitsLimit,
				t4.CurrentNoHits
		END
	END

	DROP TABLE #qryTLDLoad_NoRecsSite

	DELETE
	FROM tmpTLDLoadRecs
	WHERE JobId = @JobId AND LastWebCheckDate IS NULL

	DECLARE @Country CHAR(2),
		@NoRecsToDL INT

	--create records for each country limited with the maximum records that can be downloaded
	DECLARE curRecsPerCountry CURSOR
	FOR
	SELECT Country,
		NoRecsToDL
	FROM #tmpCountryToDL

	OPEN curRecsPerCountry

	FETCH curRecsPerCountry
	INTO @Country,
		@NoRecsToDL

	WHILE @@fetch_status = 0
	BEGIN
		--limits the number of rows to allowable records to download
		--set rowcount @NoRecsToDL
		IF @NoRecsToDL > 0
		BEGIN
			INSERT INTO tmpTLDLoadRecs (
				JobId,
				TLTmkId,
				TMSCaseNumber,
				TMSCountry,
				TMSSubCase,
				TMSCaseType,
				TMSAppNo,
				TMSPubNo,
				TMSRegNo,
				TMSFilDate,
				TMSPubDate,
				TMSRegDate
				)
			SELECT TOP (@NoRecsToDL) @JobId,
				t1.TLTmkId,
				TMSCaseNumber,
				TMSCountry,
				TMSSubCase,
				TMSCaseType,
				TMSAppNo,
				TMSPubNo,
				TMSRegNo,
				TMSFilDate,
				TMSPubDate,
				TMSRegDate
			FROM tblTLSearch t1
			INNER JOIN tblTLDLoadJobDatasource t2 ON t1.TLTmkId = t2.TLTmkId
			WHERE t2.JobId = @JobId AND t2.Processed = 0 AND (t1.TMSCountry = @Country OR @Country = '%%') -- for TMView cover more than one country
				AND (t1.LastWebCheckDate IS NULL OR t1.LastWebCheckDate < @LastWebUpdate)
			ORDER BY t2.SequenceID
		END

		FETCH curRecsPerCountry
		INTO @Country,
			@NoRecsToDL
	END

	CLOSE curRecsPerCountry

	DEALLOCATE curRecsPerCountry

	DROP TABLE #tmpCountryToDL

	SET ROWCOUNT 0

	--Return count of total number of records to process
	DECLARE @RecToProcess INT

	SET @RecToProcess = 0

	SELECT @RecToProcess = count(*)
	FROM tmpTLDLoadRecs
	WHERE JobId = @JobId AND LastWebCheckDate IS NULL

	RETURN @RecToProcess
GO
/* Yi 20240209 end */

/* ty 20240229 */
/****** Object:  StoredProcedure [dbo].[procDQ_RunQuery]    Script Date: 2/8/2024 11:06:16 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROC [dbo].[procDQ_RunQuery] (
		@sql varchar(max),
		@SourceTables nvarchar(2000),
		@SelectList nvarchar(max),
		@UserName nvarchar(256),
		@HasRespOfficeOn bit,
		@HasEntityFilterOn bit,
		@SortExpr varchar(2000) = null,
        @PageSize int = 10, 
		@Page int = 0, 
		@RowCount int = 0 Output
)
As 
Begin
	Declare @sqlCount varchar(max)
	Declare @tblCount Table (RecCount int)
	Declare @tmpTable Table (Id int Identity, DataValue varchar(100), IsProcessed bit)
	Declare @queryName varchar(100), @tmpName varchar(110)
	Declare @querySuffix varchar(50) = ''
	Declare @Id int, @pos int		--, @strLen int
	Declare @HasRecordFilter bit

	Set NoCount On

	-- remove double spaces
	Set @sql = Trim(@sql)
	While CharIndex('  ', @sql) > 0
		Set @sql = Replace(@sql, '  ', ' ')
	
	If LEN(@sql) = 0 Or CharIndex(';', @sql) > 0
			Or CharIndex('Execute (', @sql) > 0 Or CharIndex('Exec ( ', @sql) > 0 Or CharIndex('Execute(', @sql) > 0 Or CharIndex('Exec(', @sql) > 0
			Or CharIndex('SP_ExecuteSQL', @sql) > 0 
			Or IsNull(@SourceTables,'') = ''
	Begin
		Select 'Sorry, ERROR encountered when running the query: Please enter a valid Select query.' As Err_Message
		Return
	End

	
	If @HasEntityFilterOn = 1 Or @HasRespOfficeOn = 1 Begin
		-- set entityfilter/respoffice session variables for the queries
		Exec procSysSetSession @UserName=@UserName,@HasRespOfficeOn=@HasRespOfficeOn ,@HasEntityFilterOn=@HasEntityFilterOn

		-- replace base query with proper entityfilter/respoffice queries
		-- get the entityfilter/RO suffix to append to the original query name
		If @HasEntityFilterOn = 1 Begin
			Declare @EntityFilterType varchar(10) = IsNull(Cast(SESSION_CONTEXT(N'EntityFilterType') as varchar), '') 
			Set @querySuffix = 
				Case @EntityFilterType 
					When '1' Then '_client'
					When '2' Then '_agent'
					When '3' Then '_owner'
					When '4' Then '_attorney'
					When '5' Then '_inventor'
					Else ''
				End
		End
		--CHECK RESP OFFICE PER SYSTEM
		--If @HasRespOfficeOn = 1 Set @querySuffix += '_RO'
		-- replace table names, add suffix
		Insert Into @tmpTable (DataValue, IsProcessed)
			Select [value], 0 From STRING_SPLIT(@SourceTables, '|')

		While Exists(Select 1 From @tmpTable Where IsProcessed = 0) Begin
			Select Top 1 @Id = Id, @queryName = DataValue From @tmpTable Where IsProcessed = 0 
			
			Declare @systemId varchar(20)
			Declare @userId varchar(450)

			Select @systemId = SystemId FROM [tblDQControl]  WHERE SqlView = @queryName
			Select @userId = Id FROM tblCPiUsers  WHERE Email = @UserName
			
			if dbo.fnIsAdmin(@userId) = 0 And @systemId In('Patent', 'Trademark', 'GeneralMatter') And Not Exists(Select 1 From [tblCPiUserSystemRoles] Where UserId=@userId AND SystemId=@systemId And (RoleId IN ('CustomQueryModify','CustomQueryReadOnly')))			
				Throw 50000, 'The user account does not have the required privilege to run this query.', 1
						
			Declare @suffix varchar(50) = @querySuffix

			--CHECK RESP OFFICE BY SYSTEM
			If @HasRespOfficeOn = 1 And (select IsRespOfficeOn from tblCPiSystems where [Id] = (select SystemId from tblDQControl where SqlView = @queryName)) = 1
				Set @suffix = @querySuffix + '_RO'


			Set @HasRecordFilter=0
			if (@suffix > '' and Exists(Select 1 From sys.views where name = @queryName+@suffix))
			   Set @HasRecordFilter=1
			
			Set @tmpName = Left(@queryName,5) + '|||||' + RIGHT(@queryName, len(@queryName)-5) + case when @HasRecordFilter=1 then @suffix else '' end
			
			Set @sql = Replace(@sql, @queryName, @tmpName)
			--Set @sql = Replace(@sql, @queryName + ' ', @tmpName + ' ')
			--Set @sql = Replace(@sql, @queryName + '.', @tmpName + '.')

			Set @SortExpr = Replace(@SortExpr, @queryName, @tmpName)

			Update @tmpTable Set IsProcessed = 1 Where Id = @Id
		End
		Set @sql = Replace(@sql, '|||||', '')					-- '|||||' solves double replace of names that are substring of another
		Set @SortExpr = Replace(@SortExpr, '|||||', '')

	End

	Set @sqlCount = 'Select Count(*) From (' + @sql + ') as xxxxx0yyyy1zzz2'

	-- pageSize = 0 means return only 1 record for the result kendo model/header 
	If @pageSize = 0		
		Set @sql = 'Select Top 1 ' + @SelectList + ' From (' + @sql + ') as xxxxx1yyyy2zzz3'
	Else Begin
		Set @SortExpr = IsNull(@SortExpr,'')
		If @SortExpr = '' Begin
			Set @SortExpr = '1'
		End
		Else If CHARINDEX('.', @SortExpr, 1) > 0 Begin
			-- add sort fields to inner sql, remove the table names from the @SortExpr
			Declare @sqlSelect varchar(1000), @sortField varchar(100), @sortCheck varchar(100)	-- , @sql2 varchar(1000)

			--Use combination of reserved keyword FROM and source table
			Declare @fromPhrase varchar(1000)
			Select @fromPhrase = 'From ' + [value] From STRING_SPLIT(@SourceTables, '|') Where CHARINDEX('From ' + [value], @sql, 1) > 1
			
			Set @pos = CharIndex(@fromPhrase, @sql, 1)
			--Set @pos = CharIndex(' From', @sql, 1)
			Set @sqlSelect = Left(@sql, @pos-1)

			Delete From @tmpTable
			Insert Into @tmpTable (DataValue, IsProcessed)
				Select Ltrim(Rtrim([value])), 0 From STRING_SPLIT(@SortExpr, ',')
			
			Set @SortExpr = ''
			While Exists(Select 1 From @tmpTable Where IsProcessed = 0) Begin
				Select Top 1 @Id = Id, @sortField = DataValue From @tmpTable Where IsProcessed = 0

				Set @sortCheck = Ltrim(Rtrim(Replace(Replace(@sortField, 'Desc', ''), 'Asc', '')))
				If CHARINDEX(@sortCheck, @sqlSelect, 1) = 0							-- add sort field
					Set @sqlSelect = @sqlSelect + ', ' + @sortCheck
			
				Set @SortExpr = @SortExpr + Right(@SortField, len(@SortField) -  CHARINDEX('.',@sortField, 1) ) + ','

				Update @tmpTable Set IsProcessed = 1 Where Id = @Id
			End



			Set @sql = @sqlSelect + ' ' + Right(@sql, Len(@sql) - @pos + 1)
			Set @SortExpr = Left(@SortExpr, Len(@SortExpr) - 1)
		End
		Set @sql = 'Select ' + @SelectList + ' From (' + @sql + ') as xxxxx1yyyy2zzz3 ' +
						'Order By ' + @SortExpr + ' ' +
						'Offset ' + cast((@Page-1) * @PageSize as varchar) + ' Rows ' + 
						'Fetch Next ' + cast(@PageSize as varchar) + ' Rows Only'
	End

	--print @sql
	Begin Try
		Insert @tblCount Exec(@sqlcount)                   -- get total rows
		Select @RowCount = RecCount From @tblCount

		-- run query
		If @RowCount > 0 
			Exec(@sql)                          
		Else
			Select 'Your query did not return any data.' As NoData

	End Try 
	Begin Catch
		Select 'Sorry, ERROR encountered when running the query: ' + ERROR_MESSAGE() AS Err_Message, ERROR_NUMBER() AS Err_Number
						-- , ERROR_SEVERITY() AS Err_Severity, ERROR_STATE() AS Err_State
		Set @RowCount = 1
	End Catch

End
GO
/* ty 20240209  HAPPY NEW YEAR!! */

/* ethan 20240209 begin */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                   PROCEDURE [dbo].[procWebTmkActionDuePrintScreen]
	(	@IDs varchar(max) = null
		, @PrintActionDueRemarks bit = null
		, @PrintDueDateRemarks bit = null
      , @PrintImage bit = 1
      , @PrintImageDetail bit = 0
		, @PrintGenDocs bit = 1
      ,@UserID varchar(max)=null
	, @ReportFormat int = 0	
	, @SettingLanguageCode varchar(max)=''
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @RespOfficeT_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	SET @RespOfficeT_IsOn = 0
	ELSE
	Select @RespOfficeT_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Trademark'

    Declare @RespOfficeFilterT table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeT_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterT Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NoLock) where UserId=@UserID And SystemId='Trademark'
	End		

	Declare @IsLimitedUserT bit

	if @RespOfficeT_IsOn = 0
	set @IsLimitedUserT = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserT = 0
	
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

	DECLARE @t TABLE ([Id] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([Id])
	SELECT DISTINCT [ad].[ActId]
	FROM [tblTmkActionDue] [ad] WITH (NOLOCK)
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ad].[ActId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [CaseNumber], [CountryName], [SubCase], [ActionType], [ActId]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY [CaseNumber], [CountryName], [SubCase], [ActionType], [ActId] ORDER BY 
				MainTable.[CaseNumber], MainTable.[SubCase], MainTable.[ActionType]
				, DD_ActId desc, Gen_ActId desc, Img_LinkId desc
				, DD_OrderOfEntry, Gen_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	-- 0 Action
	SELECT [ad].[ActId], [ad].[CaseNumber], [ad].[Country], [c].[CountryName], [ad].[SubCase]
		, [ad].[ActionType], [ad].[BaseDate], [ad].[ResponseDate], [att].Attorney AS Responsible, [ad].[IsElectronic], [ad].[VerifyDate]
		, [ad].[IsOfficeAction], [ad].[CreatedBy], [ad].[LastUpdate], [ad].[DateCreated], [ad].[UpdatedBy]
		, [tm].[TrademarkName], [tm].[CaseType]
		, [tm].[AppNumber], [tm].[FilDate]
		, [tm].[TrademarkStatus]
		, CASE	WHEN @PrintActionDueRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintActionDueRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
		  END AS [Remarks]
		, [tm].[RespOffice],[tm].[TmkId]
		, [DueDates] = CASE WHEN @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([dd].[ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(dd.DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(dd.Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(atty.AttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(dd.DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([dd].[Remarks],'') END
								)
								FROM [tblTmkDueDate] [dd] WITH (NOLOCK)
								LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
								WHERE [dd].[ActId] = [ad].[ActId]
        						ORDER BY [dd].[DueDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
								ELSE '' END
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].Id As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].Id 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'T') 
								Union
								Select [t].Id As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'ActId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'T') 
								Union
								Select [t].Id As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'ActId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'T') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [ad].[ActId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[Id] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.Id
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ad.[ActId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[Id]
	INNER JOIN [tblTmkCountry] [c] WITH (NOLOCK) ON [ad].[Country] = [c].[Country]
	INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [ad].[TmkId] = [tm].[TmkId]
	LEFT JOIN [dbo].[tblAttorney] AS [att] WITH (NOLOCK) ON [ad].[ResponsibleID] = [att].[AttorneyID]
	cross apply ( values(
		cast(case when @IsLimitedUserT=1 Then 1
		when [tm].[RespOffice] in (Select RespOffice From @RespOfficeFilterT  Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)
	) AS MainTable

	LEFT JOIN
	(select DATA_ActId = CASE WHEN DD_ActId IS NOT null THEN DD_ActId
							WHEN Gen_ActId IS NOT null THEN Gen_ActId
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * from( 
	-- 2 DueDate
	SELECT [dd].[ActId] AS DD_ActId , [dd].[DDId] AS DD_DDId
		, [dd].[ActionDue] AS DD_ActionDue, [dd].[DueDate] AS DD_DueDate, [dd].[Indicator] AS DD_Indicator
		, [atty].Attorney AS DD_Attorney, [atty].AttorneyName AS DD_AttorneyName, [dd].[DateTaken] AS DD_DateTaken
		, CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintDueDateRemarks = 0 THEN ''
				ELSE ISNULL([dd].[Remarks],'') 
		  END AS [DD_Remarks]
		  , ISNULL(ic.value, '#ffffff') AS DD_IndicatorColor
		  , ROW_NUMBER() OVER(PARTITION BY [dd].[ActId] ORDER BY [dd].[DueDate] ASC, [dd].[ActionDue]) AS DD_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[Id]
	INNER JOIN [tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [ad].[TmkId] = [tm].[TmkId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
	LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
	cross apply ( values(
		cast(case when @IsLimitedUserT=1 Then 1
		when [tm].[RespOffice] in (Select RespOffice From @RespOfficeFilterT Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		WHERE  @ElementOutput<>1
	) AS DueDates
	FULL OUTER JOIN
	-- 3 Images
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.Id
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.Id
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images
	ON 1=0
	FULL OUTER JOIN(
	SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_ActId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(
	--4 GenDoc  
	Select [t].Id As Gen_ActId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].Id 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'T') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].Id As Gen_ActId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'ActId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'T') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].Id As Gen_ActId, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'ActId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'T') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0
	) AS SubTable
	ON MainTable.[ActId] = SubTable.DATA_ActId
	) AS DataTable
GO
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER                                           PROCEDURE [dbo].[procWebGMMatterPrintScreen]
	(	@IDs varchar(max) = null
		, @PrintOtherParties bit = 1
		, @PrintTrademarks bit = 1
		, @PrintPatents bit = 1
		, @PrintRemarks bit = null
		, @PrintKeywords bit = 1
		, @PrintActions bit = 1
		, @PrintCost bit = 1
		, @PrintImage bit = 1
	    , @PrintImageDetail bit = 0
		, @PrintGenDocs bit = 1
		, @PrintDueDateRemarks bit = 0
		, @PrintRelatedMatter bit = 1
		, @PrintCustomFields bit = 0
		, @PrintProducts bit = 0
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

	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	If @ElementOutput = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @SettingCurrencyFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportCurrencyFormat')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @RespOfficeG_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	SET @RespOfficeG_IsOn = 0
	ELSE
	Select @RespOfficeG_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='GeneralMatter'

    Declare @RespOfficeFilterG table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeG_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterG Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NoLock) where UserId=@UserID And SystemId='GeneralMatter'
	End		

	Declare @IsLimitedUserG bit

	if @RespOfficeG_IsOn = 0
	set @IsLimitedUserG = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserG = 0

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

	DECLARE @t TABLE([MatId] [int] UNIQUE)

	INSERT INTO @t([MatId])
	SELECT DISTINCT [MatId]
	FROM [tblGMMatter] WITH (NoLock)
	INNER JOIN [dbo].[fnSplitId](@IDs,'|') AS [t] ON MatId = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY Mat_CaseNumber, Mat_SubCase) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY Mat_CaseNumber, Mat_SubCase ORDER BY 
				MainTable.Mat_CaseNumber, MainTable.Mat_SubCase
				, OP_MatId desc, MT_MatId  desc, OPT_MatId  desc, MP_MatId  desc, OPP_MatId  desc, RelMat_MatId  desc, Act_MatId  desc, Cost_MatId  desc, Gen_MatId  desc, Cf_MatId desc, Img_LinkId desc
				, OP_OrderOfEntry, MT_OrderOfEntry, OPT_OrderOfEntry, MP_OrderOfEntry, OPP_OrderOfEntry, RelMat_OrderOfEntry, Act_OrderOfEntry, Cost_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry,
				Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	-- 0 Matter
    (Select t1.[MatId] AS Mat_MatId
      ,t1.[CaseNumber] AS Mat_CaseNumber
      ,t1.[SubCase] AS Mat_SubCase
      ,t1.[OldCaseNumber] AS Mat_OldCaseNumber
      ,t1.[MatterType] AS Mat_MatterType
      ,t1.[MatterTitle] AS Mat_MatterTitle
      ,t1.[ReferenceNumber] AS Mat_ReferenceNumber
      ,cl.[Client] AS Mat_Client
      ,t1.[ClientRef] AS Mat_ClientRef
      ,ag.[Agent] AS Mat_Agent
      ,t1.[MatterStatus] AS Mat_MatterStatus
      ,t1.[MatterStatusdate] AS Mat_MatterStatusDate
      ,t1.[EffectiveOpenDate] AS Mat_EffectiveOpenDate
      ,t1.[TerminationEndDate] AS Mat_TerminationEndDate
      ,IIF(@ElementOutput=1, left(ISNULL(t1.[ResultRoyalty],''), 32767),t1.[ResultRoyalty]) AS Mat_ResultRoyalty
      ,t1.[AgreementType] AS Mat_AgreementType
      ,t1.[Extent] AS Mat_Extent
      ,t1.[Court] AS Mat_Court
      ,t1.[CourtDocketNumber] AS Mat_CourtDocketNumber
      ,t1.[CourtJudgeMagistrate] AS Mat_CourtJudgeMagistrate
      ,t1.[MatterNumber] AS Mat_MatterNumber
      , CASE	WHEN @PrintRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([t1].[Remarks],''), 32767),ISNULL([t1].[Remarks],'')) 
	    END AS [Mat_Remarks]
      ,t1.[RespOffice] AS Mat_RespOffice
	  ,t1.[ProjectName] AS Mat_ProjectName
      ,t1.[Program] AS Mat_Program
      ,Mat_ParentMatter = (SELECT ISNULL(tempGM.CaseNumber,'')+ Case When ISNULL(tempGM.SubCase,'')<>'' Then '/'+tempGM.SubCase Else '' End + ISNULL(tempGM.MatterType,'') FROM tblGMMatter tempGM WITH(NOLOCK) WHERE tempGM.MatId = t1.ParentMatId)
      ,t1.[IsNDA] AS Mat_IsNDA
      ,t1.[IsAmendment] AS Mat_IsAmendment
      ,Mat_IsObligationContinue = t1.[IsObligationContinue]
      ,Mat_ObligationLength = Case When ISNULL(t1.[ObligationLength],'')='' THEN '' ELSE Convert(varchar(max),t1.[ObligationLength]) + ' year(s)' END
      ,Mat_TerminationNotice = Case When ISNULL(t1.[TerminationNotice],'')='' THEN '' ELSE Convert(varchar(max),t1.[TerminationNotice]) + ' day(s)' END
      ,t1.[OtherReferenceNumber] AS Mat_OtherReferenceNumber
      ,t1.[CreatedBy] AS Mat_CreatedBy
      ,t1.[UpdatedBy] AS Mat_UpdatedBy
      ,t1.[DateCreated] AS Mat_DateCreated
      ,t1.[LastUpdate] AS Mat_LastUpdate
    ,ISNULL(cl.[ClientName], '') AS [Mat_ClientName],ISNULL(ag.[AgentName], '') AS [Mat_AgentName],dbo.fnGetGMMatterCountries(t1.MatId,1) As Mat_Countries,
                dbo.fnGetGMMatterAttorneys(t1.MatId,1) As Mat_Attorneys
	, [Mat_Products] = CASE WHEN @PrintProducts <> 0 THEN
								LEFT(STUFF((SELECT ( '; ' + [pp].[ProductName] )
								FROM [tblGMProduct] [p] WITH (NOLOCK)
								INNER JOIN tblPrdProduct pp WITH (NOLOCK) ON p.ProductId = pp.ProductId
								WHERE [p].[MatId] = [t1].[MatId]
        						ORDER BY [p].[OrderOfEntry]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_OtherParties] = CASE WHEN @PrintOtherParties <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([op].[OP_OtherParty],'')+@FieldDelimiter+' '+ISNULL(op.OP_OtherPartyType,''))
								FROM ( 
								SELECT [op].[OPID] AS OP_OPID, [op].[MatId] AS OP_MatID, [op].[OtherParty] AS OP_OtherParty, [op].[OtherPartyType] AS OP_OtherPartyType
								FROM @t [t]
								INNER JOIN [tblGMMatterOtherParty] [op] WITH (NOLOCK) ON [op].[MatId] = [t].[MatId]
								) AS op 
								WHERE [op].[OP_MatID] = [t1].[MatId]
        						Order by op.OP_OtherParty
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_OurTrademarks] = CASE WHEN @PrintTrademarks <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([tmk].[MT_CountryName],'')+@FieldDelimiter+' '+ISNULL(tmk.MT_AppNumber,'')
								+@FieldDelimiter+' ' + ISNULL([tmk].[MT_RegNumber],'')+@FieldDelimiter+' '+ISNULL(tmk.MT_PubNumber,'')
								+@FieldDelimiter+' '+ISNULL(tmk.MT_Trademark,'')
								)
								FROM ( 
								SELECT [mt].[GMTId] AS MT_GMTID, [mt].[MatId] AS MT_MatID, [mt].[CaseNumber] AS MT_CaseNumber, [mt].[Country] AS MT_Country, [c].[CountryName] AS MT_CountryName
								, [mt].[Trademark] AS MT_Trademark, [mt].[AppNumber] AS MT_AppNumber, [mt].[RegNumber] AS MT_RegNumber, [mt].[PubNumber] AS MT_PubNumber
								FROM @t [t]
								INNER JOIN [tblGMMatterTrademark] [mt] WITH (NOLOCK) ON [mt].[MatId] = [t].[MatId]
								LEFT JOIN [tblGMCountry] [c] WITH (NOLOCK) ON [mt].[Country] = [c].[Country]
								) AS tmk 
								WHERE [tmk].[MT_MatID] = [t1].[MatId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_OtherPartyTrademarks] = CASE WHEN @PrintTrademarks <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([opt].[OPT_CountryName],'')+@FieldDelimiter+' '+ISNULL(opt.OPT_AppNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(opt.OPT_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' ' + ISNULL([opt].[OPT_RegNumber],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(opt.OPT_RegDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(opt.OPT_PubNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(opt.OPT_PubDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(opt.OPT_OtherPartyTrademark,'')
								)
								FROM ( 
								SELECT [opt].[GMOPTId] AS OPT_GMOPTID, [opt].[MatId] AS OPT_MatID, [opt].[OtherPartyTrademark] AS OPT_OtherPartyTrademark, [opt].[Country] AS OPT_Country, [c].[CountryName] AS OPT_CountryName
								, [opt].[AppNumber] AS OPT_AppNumber, [opt].[RegNumber] AS OPT_RegNumber, [opt].[PubNumber] AS OPT_PubNumber
								, [opt].[FilDate] AS OPT_FilDate, [opt].[RegDate] AS OPT_RegDate, [opt].[PubDate] AS OPT_PubDate
								FROM @t [t] 
								INNER JOIN [tblGMMatterOtherPartyTrademark] [opt] WITH (NOLOCK) ON [opt].[MatId] = [t].[MatId]
								LEFT OUTER JOIN [tblGMCountry] [c] WITH (NOLOCK) ON [opt].[Country] = [c].[Country]
								) AS opt 
								WHERE [opt].[OPT_MatID] = [t1].[MatId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_OurPatents] = CASE WHEN @PrintPatents <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([pat].MP_CountryName,'')
								+@FieldDelimiter+' '+ISNULL([pat].MP_AppNumber,'')
								+@FieldDelimiter+' ' + ISNULL([pat].MP_PatNumber,'')
								+@FieldDelimiter+' '+ISNULL([pat].MP_PubNumber,'')
								+@FieldDelimiter+' '+ISNULL([pat].MP_Patent,'')
								)
								FROM ( 
								SELECT [mp].[GMPId] AS MP_GMPID, [mp].[MatId] AS MP_MatID, [mp].[Country] AS MP_Country, [c].[CountryName] AS MP_CountryName
								, [mp].[Patent] AS MP_Patent
								, [mp].[AppNumber] AS MP_AppNumber, [mp].[PatNumber] AS MP_PatNumber, [mp].[PubNumber] AS MP_PubNumber
								FROM @t [t]
								INNER JOIN [tblGMMatterPatent] [mp] WITH (NOLOCK)  ON [mp].[MatId] = [t].[MatId]
								LEFT OUTER JOIN [tblGMCountry] [c] WITH (NOLOCK) ON [mp].[Country] = [c].[Country]
								) AS pat 
								WHERE [pat].[MP_MatID] = [t1].[MatId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_OtherPartyPatents] = CASE WHEN @PrintPatents <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([opp].OPP_CountryName,'')
								+@FieldDelimiter+' '+ISNULL(opp.OPP_AppNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(opp.OPP_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' ' + ISNULL([opp].OPP_PatNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(opp.OPP_IssDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(opp.OPP_PubNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(opp.OPP_PubDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(opp.OPP_OtherPartyPatent,'')
								)
								FROM ( 
								SELECT [opp].[GMOPPId] AS OPP_GMOPPID, [opp].[MatId] AS OPP_MatID, [opp].[OtherPartyPatent] AS OPP_OtherPartyPatent, [opp].[Country] AS OPP_Country, [c].[CountryName] AS OPP_CountryName
								, [opp].[AppNumber] AS OPP_AppNumber, [opp].[PatNumber] AS OPP_PatNumber, [opp].[PubNumber] AS OPP_PubNumber
								, [opp].[FilDate] AS OPP_FilDate, [opp].[IssDate] AS OPP_IssDate, [opp].[PubDate] AS OPP_PubDate
								FROM @t [t] 
								INNER JOIN [tblGMMatterOtherPartyPatent] [opp] WITH (NOLOCK) ON [opp].[MatId] = [t].[MatId]
								LEFT OUTER JOIN [tblGMCountry] [c] WITH (NOLOCK) ON [opp].[Country] = [c].[Country]
								) AS opp 
								WHERE [opp].OPP_MatID = [t1].[MatId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_Actions] = CASE WHEN @PrintActions <> '0' AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([act].[Act_ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(act.Act_DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_DueDateAttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(act.Act_DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([act].[Act_Remarks],'') END
								)
								FROM ( 
								Select t3.MatId AS Act_MatId,t1.ActionDue AS Act_ActionDue,t1.DueDate AS Act_DueDate,t1.Indicator AS Act_Indicator, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName, t1.DateTaken AS Act_DateTaken,
								ISNULL(t1.Remarks,'') AS Act_Remarks
								From @t t
								Inner Join tblGMMatter t3 WITH (NoLock) ON t3.MatId = t.MatId
								Inner Join tblGMActionDue t2 WITH (NoLock) On t2.MatId=t3.MatId
								Inner Join tblGMDueDate t1 WITH (NoLock) On t1.ActId=t2.ActId 
								left join tblAttorney atty WITH (NOLOCK) on t1.AttorneyID=atty.AttorneyID
								) AS act 
								WHERE [act].Act_MatID = [t1].[MatId]
        						Order by act.Act_DueDate, act.Act_ActionDue
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[MatId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.MatId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = t1.[MatId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_Keywords] = case 
							when @PrintKeywords <> 0 then
							   LEFT(stuff((select ( '; ' + [mk].[Keyword] )
							   from [tblGMMatterKeyword] [mk] with (nolock)
							   where [mk].[MatId] = [t1].[MatId]
							   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
							else ''
							end
	, [Mat_CostTrackings] = CASE WHEN @PrintCost <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ct].[Cost_CostType],'')
								+@FieldDelimiter+' '+ ISNULL([ct].[Cost_InvoiceNumber],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT([ct].[Cost_InvoiceDate],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_PayDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_NetCost,@SettingCurrencyFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								Select t1.MatId AS Cost_MatId,t1.CostType AS Cost_CostType,t1.PayDate AS Cost_PayDate,t1.NetCost AS Cost_NetCost 
								, [t1].InvoiceNumber AS Cost_InvoiceNumber
								, [t1].[InvoiceDate] As Cost_InvoiceDate
								From @t t
								Inner Join tblGMCostTracking t1 WITH (NoLock) ON t1.MatId = t.MatId
								Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
								cross apply ( values(
								cast(case when @IsLimitedUserG=1 Then 1
								when [t2].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
								) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
								Where (@PrintCost <> 0 and [xa].[isLimitedUser] = 0)
								) AS ct
								WHERE ct.[Cost_MatId] = [t1].[MatId]
        						Order by ct.Cost_PayDate, ct.Cost_CostType
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].MatId As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NoLock) ON logDtl.DataKeyValue = [t].MatId 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'MatId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NoLock) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'G') 
								Union
								Select [t].MatId As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NoLock) ON logMain.DataKeyValue = [t].MatId And (logMain.DataKey = 'MatId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NoLock) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'G') 
								Union
								Select [t].MatId As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[MatId] And (logMain.DataKey = 'MatId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'G') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [t1].[MatId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> '0' AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rm].[RelMat_CaseNumber],'')
								+@FieldDelimiter+' '+ISNULL(rm.RelMat_MatterStatus,'')
								+@FieldDelimiter+' '+ISNULL(rm.RelMat_MatterTitle,'')
								)
								FROM ( 
								Select [t].MatId AS RelMat_MatId, rm.CaseNumber AS RelMat_CaseNumber, rm.MatterStatus AS RelMat_MatterStatus, rm.MatterTitle AS RelMat_MatterTitle
								From @t [t] 
								INNER JOIN dbo.tblGMMatterRelatedMatter [rm] WITH (NoLock) ON rm.[MatId] = [t].MatId 
								Where @PrintRelatedMatter <> 0
								) AS rm 
								WHERE [rm].RelMat_MatId = [t1].[MatId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_CustomFieldsLabel] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([ColumnLabel],''))
								FROM [dbo].[tblSysCustomFieldSetting] [i] WITH (NOLOCK) 
								WHERE TableName = 'tblGMMatter' AND [Visible] = 1
								Order by OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Mat_CustomFields] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + 
								CASE WHEN Cf_DataType = 'String' THEN 
								ISNULL([cfs].[Cf_ColumnValue],'')
									WHEN Cf_DataType = 'Date' THEN ISNULL(FORMAT(convert(datetime2, [cfs].[Cf_ColumnValue]),@SettingDateFormat,@SettingLanguageCode),'')
									WHEN Cf_DataType = 'Boolean' THEN IIF(ISNULL(convert(bit ,[cfs].[Cf_ColumnValue]),'') <> 0, 'Yes','No')
									END
								)
								FROM ( 
								SELECT unpvt.MatId AS Cf_MatId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
								, ROW_NUMBER() OVER(PARTITION BY [unpvt].[MatId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
								[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
								INNER JOIN
								(SELECT MatId, [ColumnName], [ColumnValue]  
								FROM   
								(SELECT MatId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
								, convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
								,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10,convert(varchar(max), CustomField11) as CustomField11,convert(varchar(max), CustomField12) as CustomField12,convert(varchar(max), CustomField13) as CustomField13,convert(varchar(max), CustomField14) as CustomField14,convert(varchar(max), CustomField15) as CustomField15
								FROM [tblGMMatter] WITH (NOLOCK) WHERE MatId in (SELECT MatId FROM @t)) p  
								UNPIVOT  
								([ColumnValue] FOR [ColumnName] IN   
								(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6
								, CustomField7, CustomField8, CustomField9,  CustomField10, CustomField11, CustomField12, CustomField13, CustomField14, CustomField15)  
								)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblGMMatter' AND Visible = 1 AND @PrintCustomFields = 1
								) AS cfs
								WHERE cfs.[Cf_MatId] = [t1].[MatId]
								Order by cfs.Cf_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	from @t t
	     Inner Join tblGMMatter t1 WITH (NoLock) ON t1.MatId = t.MatId
	     LEFT Join tblClient cl WITH (NoLock) ON t1.ClientID = Cl.ClientID
	     Left Join tblAgent ag WITH (NoLock) on Ag.AgentID=t1.AgentID
		cross apply ( values(
			cast(case when @IsLimitedUserG=1 Then 1
			when [t1].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
			) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		 ) AS MainTable

	LEFT JOIN
	(select DATA_MatID = CASE WHEN OP_MatId IS NOT null THEN OP_MatId
							WHEN MT_MatId IS NOT null THEN MT_MatId
							WHEN OPT_MatId IS NOT null THEN OPT_MatId
							WHEN MP_MatId IS NOT null THEN MP_MatId
							WHEN OPP_MatId IS NOT null THEN OPP_MatId
							WHEN Act_MatId IS NOT null THEN Act_MatId
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
							WHEN Cost_MatId IS NOT null THEN Cost_MatId
							WHEN Gen_MatId IS NOT null THEN Gen_MatId
							WHEN RelMat_MatId IS NOT null THEN RelMat_MatId
							WHEN Cf_MatId IS NOT null THEN Cf_MatId
					 END
	, * from
	(
    -- 1 Other Parties
    Select t1.MatId AS OP_MatId, t1.OtherParty AS OP_OtherParty,t1.OtherPartyType AS OP_OtherPartyType
	, ROW_NUMBER() OVER(PARTITION BY t1.MatId ORDER BY t1.OtherParty, t1.OtherPartyType) AS OP_OrderOfEntry
	From @t t
	Inner Join tblGMMatterOtherParty t1 WITH (NoLock) ON t1.MatId = t.MatId
    --Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
    Where (@PrintOtherParties <> 0) AND @ElementOutput<>1
	) AS OtherPartys

	FULL OUTER JOIN
	(
    -- 2 Matter Trademarks
    Select t1.MatId  AS MT_MatId, t1.TmkId AS MT_TmkId, t1.Trademark AS MT_Trademark,t1.AppNumber AS MT_AppNumber,t1.RegNumber AS MT_RegNumber,
	t1.PubNumber AS MT_PubNumber,t1.Country AS MT_Country, ctry.CountryName AS MT_CountryName
	, ROW_NUMBER() OVER(PARTITION BY t1.MatId ORDER BY t1.Trademark, t1.AppNumber, t1.RegNumber, t1.PubNumber) AS MT_OrderOfEntry
	From @t t
	Inner Join tblGMMatterTrademark t1 WITH (NoLock) ON t1.MatId = t.MatId
    --Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
	Inner Join tblGMCountry ctry WITH (NoLock) on ctry.Country=t1.Country  
	Where (@PrintTrademarks <> 0) AND @ElementOutput<>1
	) AS OurTrademarks

	ON 1=0
	FULL OUTER JOIN
	(
	-- 3 Matter Other Party Trademarks
    Select t1.MatId  AS OPT_MatId,t1.OtherPartyTrademark AS OPT_OtherPartyTrademark, t1.AppNumber AS OPT_AppNumber,t1.RegNumber AS OPT_RegNumber,
	t1.PubNumber AS OPT_PubNumber,t1.FilDate AS OPT_FilDate,t1.RegDate AS OPT_RegDate,t1.PubDate AS OPT_PubDate, c.CountryName AS OPT_CountryName
	, ROW_NUMBER() OVER(PARTITION BY t1.MatId ORDER BY t1.OtherPartyTrademark, t1.AppNumber, t1.RegNumber, t1.PubNumber) AS OPT_OrderOfEntry
	From @t t
	Inner Join tblGMMatterOtherPartyTrademark t1 WITH (NoLock) ON t1.MatId = t.MatId
    Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
  	LEFT OUTER JOIN [tblGMCountry] [c] WITH (NOLOCK) ON [t1].[Country] = [c].[Country]
    Where (@PrintTrademarks <> 0) AND @ElementOutput<>1
	) AS OtherPartyTrademarks

	ON 1=0
	FULL OUTER JOIN
	(
	-- 4 Matter Patents
    Select t1.MatId AS MP_MatId,t1.AppID AS MP_AppId,t1.Patent AS MP_Patent, t1.AppNumber AS MP_AppNumber,t1.PatNumber AS MP_PatNumber,
	t1.PubNumber AS MP_PubNumber,t1.Country AS MP_Country, ctry.CountryName AS MP_CountryName
	, ROW_NUMBER() OVER(PARTITION BY t1.MatId ORDER BY t1.Patent, t1.AppNumber, t1.PatNumber, t1.PubNumber) AS MP_OrderOfEntry
	From @t t
	Inner Join tblGMMatterPatent t1 WITH (NoLock) ON t1.MatId = t.MatId
    Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
  	Inner Join tblGMCountry ctry WITH (NoLock) on ctry.Country=t1.Country  
    Where (@PrintPatents <> 0) AND @ElementOutput<>1
	) AS OurPatents

	ON 1=0
	FULL OUTER JOIN
	(
	-- 5 Matter Othery Party Patents
    Select t1.MatId AS OPP_MatId,t1.OtherPartyPatent AS OPP_OtherPartyPatent,t1.AppNumber AS OPP_AppNumber,t1.PatNumber AS OPP_PatNumber,
	t1.PubNumber AS OPP_PubNumber,t1.FilDate AS OPP_FilDate,t1.IssDate AS OPP_IssDate,t1.PubDate AS OPP_PubDate,c.CountryName as OPP_CountryName 
	, ROW_NUMBER() OVER(PARTITION BY t1.MatId ORDER BY t1.OtherPartyPatent, t1.AppNumber, t1.PatNumber, t1.PubNumber) AS OPP_OrderOfEntry
	From @t t
	Inner Join tblGMMatterOtherPartyPatent t1 WITH (NoLock) ON t1.MatId = t.MatId
    Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
  	LEFT OUTER JOIN [tblGMCountry] [c] WITH (NOLOCK) ON [t1].[Country] = [c].[Country]
    Where (@PrintPatents <> 0) AND @ElementOutput<>1
	) AS OtherPartyPatents

	ON 1=0
	FULL OUTER JOIN
	(
	-- 6 Actions
    Select t3.MatId AS Act_MatId,t1.ActionDue AS Act_ActionDue,t1.DueDate AS Act_DueDate,t1.Indicator AS Act_Indicator
	, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName, t1.DateTaken AS Act_DateTaken,
	ISNULL(t1.Remarks,'') AS Act_Remarks
	, ISNULL(ic.value, '#ffffff') AS Act_IndicatorColor
	, ROW_NUMBER() OVER(PARTITION BY t3.MatId ORDER BY [t1].[DueDate] ASC, [t1].[ActionDue]) AS Act_OrderOfEntry
	From @t t
	Inner Join tblGMMatter t3 WITH (NoLock) ON t3.MatId = t.MatId
	Inner Join tblGMActionDue t2 WITH (NoLock) On t2.MatId=t3.MatId
    Inner Join tblGMDueDate t1 WITH (NoLock) On t1.ActId=t2.ActId  
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(t1.Indicator, substring(t1.Indicator, patindex('%[^a-zA-Z0-9]%', t1.Indicator), 1), '_')
	left join tblAttorney atty WITH (NOLOCK) on t1.AttorneyID=atty.AttorneyID
    Where (@PrintActions <> 0)  AND @ElementOutput<>1
	) AS Actions

	ON 1=0
	FULL OUTER JOIN
	
	-- 7 Matter Images
	--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.MatId order by fl.FileId) as RowNumber, t.MatId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.MatId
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
	--	, ROW_NUMBER() over (partition by t.MatId order by fl.FileId) as RowNumber, t.MatId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.MatId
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
	--	) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.

	--	) AS Images
	(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.MatId order by fl.FileId) as Img_OrderOfEntry, t.MatId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.MatId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images
		ON 1=0
		FULL OUTER JOIN
		(SELECT *, MAX(Cost_OrderOfEntry) OVER(PARTITION BY Cost_MatId) AS Cost_MaxOrderOfEntry
		, SUM([Cost_NetCost]) OVER(PARTITION BY Cost_MatId) AS Cost_SumNetCost
	FROM
	(

	-- 9 Matter Cost Tracking
    Select t1.MatId AS Cost_MatId,t1.CostType AS Cost_CostType,t1.PayDate AS Cost_PayDate,t1.NetCost AS Cost_NetCost 
	, [t1].InvoiceNumber AS Cost_InvoiceNumber
	, [t1].[InvoiceDate] As Cost_InvoiceDate
	, ROW_NUMBER() OVER(PARTITION BY t1.MatId ORDER BY [t1].PayDate ASC, [t1].CostType) AS Cost_OrderOfEntry
	From @t t
	Inner Join tblGMCostTracking t1 WITH (NoLock) ON t1.MatId = t.MatId
    Inner Join tblGMMatter t2 WITH (NoLock) On t1.MatId=t2.MatId
		cross apply ( values(
			cast(case when @IsLimitedUserG=1 Then 1
			when [t2].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
			) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
    Where (@PrintCost <> 0 and [xa].[isLimitedUser] = 0) AND @ElementOutput<>1
	) AS MatterCost
	) AS CostTrackingTable
	ON 1=0
	FULL OUTER JOIN
	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_MatId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(
	--10 GenDoc  
	Select [t].MatId As Gen_MatId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NoLock) ON logDtl.DataKeyValue = [t].MatId 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'MatId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NoLock) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].MatId As Gen_MatId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NoLock) ON logMain.DataKeyValue = [t].MatId And (logMain.DataKey = 'MatId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NoLock) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].MatId As Gen_MatId, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[MatId] And (logMain.DataKey = 'MatId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0
	
	FULL OUTER JOIN
	(
	--Related Matters
	Select [t].MatId AS RelMat_MatId, rm.CaseNumber AS RelMat_CaseNumber, rm.MatterStatus AS RelMat_MatterStatus, rm.MatterTitle AS RelMat_MatterTitle
	--, gm.CaseNumber AS RelMat_CaseNumber, gm.MatterStatus AS RelMat_MatterStatus, gm.MatterTitle AS RelMat_MatterTitle
	, ROW_NUMBER() OVER(PARTITION BY [t].MatId ORDER BY rm.CaseNumber ASC, rm.MatterStatus, rm.MatterTitle) AS RelMat_OrderOfEntry
	From @t [t] 
	INNER JOIN dbo.tblGMMatterRelatedMatter [rm] WITH (NoLock) ON rm.[MatId] = [t].MatId 
	Where @PrintRelatedMatter <> 0 AND @ElementOutput<>1
	--INNER JOIN dbo.tblGMMatter gm WITH (NoLock) ON gm.[MatId] = rm.[MatId]
	) AS RelatedMatter
	
	ON 1=0
	FULL OUTER JOIN


	--5 Custom Fields
	(SELECT unpvt.MatId AS Cf_MatId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
, ROW_NUMBER() OVER(PARTITION BY [unpvt].[MatId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
INNER JOIN
(SELECT MatId, [ColumnName], [ColumnValue]  
FROM   
   (SELECT MatId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
   , convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
   ,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10,convert(varchar(max), CustomField11) as CustomField11,convert(varchar(max), CustomField12) as CustomField12,convert(varchar(max), CustomField13) as CustomField13,convert(varchar(max), CustomField14) as CustomField14,convert(varchar(max), CustomField15) as CustomField15
   FROM [tblGMMatter] WITH (NOLOCK) WHERE MatId in (SELECT MatId FROM @t)) p  
UNPIVOT  
   ([ColumnValue] FOR [ColumnName] IN   
      (CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6
	  , CustomField7, CustomField8, CustomField9,  CustomField10, CustomField11, CustomField12, CustomField13, CustomField14, CustomField15)  
)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblGMMatter' AND Visible = 1 AND @PrintCustomFields = 1 AND @ElementOutput<>1
) AS CustomFields

		ON 1=0
	) AS SubTable
	ON MainTable.Mat_MatId = SubTable.DATA_MatID
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                               PROCEDURE [dbo].[procWebGMActionDuePrintScreen]
	(	@IDs varchar(max) = null
		, @PrintActionDueRemarks bit = null
		, @PrintDueDateRemarks bit = null
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @PrintGenDocs bit = 1
		, @SettingLanguageCode varchar(max)=''
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @RespOfficeG_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	SET @RespOfficeG_IsOn = 0
	ELSE
	Select @RespOfficeG_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='GeneralMatter'

    Declare @RespOfficeFilterG table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeG_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterG Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NoLock) where UserId=@UserID And SystemId='GeneralMatter'
	End	
	
	Declare @IsLimitedUserG bit

	if @RespOfficeG_IsOn = 0
	set @IsLimitedUserG = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserG = 0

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

	DECLARE @t TABLE( [ActId] [int] NOT NULL PRIMARY KEY)

	INSERT INTO @t([ActId])
	SELECT DISTINCT [i].[ActId]
	FROM [dbo].[tblGMActionDue] [i] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[ActId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [CaseNumber], [SubCase], [ActionType], [ActId]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY [CaseNumber], [SubCase], [ActionType], [ActId] ORDER BY 
				MainTable.[CaseNumber], MainTable.[SubCase], MainTable.[ActionType]
				, DD_ActId desc, Gen_ActId desc, Img_LinkId desc
				, DD_OrderOfEntry, Gen_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	-- 0 ActionsDue
	SELECT TOP 100 PERCENT [ad].[ActId], [ad].[CaseNumber], [ad].[SubCase]
		, [ad].[ActionType], [ad].[BaseDate], [ad].[ResponseDate]		
		, [gm].[RespOffice]
		, [gm].[MatterTitle] --AS [Title]		
		, [gm].[MatterType], [gm].[MatterStatus]
		, CASE	WHEN @PrintActionDueRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintActionDueRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],''))
		  END AS [Remarks]
		, [ad].[CreatedBy], [ad].[UpdatedBy], [ad].[DateCreated], [ad].[LastUpdate]
		, [att].[Attorney] AS Responsible
		, [gm].MatId
		, [DueDates] = CASE WHEN @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([dd].[ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(dd.DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(dd.Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(atty.AttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(dd.DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([dd].[Remarks],'') END
								)
								FROM [tblGMDueDate] [dd] WITH (NOLOCK)
								LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
								WHERE [dd].[ActId] = [ad].[ActId]
        						ORDER BY [dd].[DueDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
								ELSE '' END
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].ActId As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NoLock) ON logDtl.DataKeyValue = [t].ActId 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NoLock) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'G') 
								Union
								Select [t].ActId As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblQELog AS logMain WITH (NoLock) ON logMain.DataKeyValue = [t].ActId And (logMain.DataKey = 'ActId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NoLock) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'G') 
								Union
								Select [t].ActId As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'G') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [ad].[ActId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[ActId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ad.[ActId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t] 
	INNER JOIN [dbo].[tblGMActionDue] AS [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[ActId]
	INNER JOIN [dbo].[tblGMMatter] AS [gm] WITH (NOLOCK) ON [ad].[MatId] = [gm].[MatId] 
	LEFT JOIN [dbo].[tblAttorney] AS [att] WITH (NOLOCK) ON [ad].[ResponsibleID] = [att].[AttorneyID]
	cross apply ( values(
		cast(case when @IsLimitedUserG=1 Then 1
		when [gm].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
	 ) AS MainTable

	LEFT JOIN
	(select DATA_ActId = CASE WHEN DD_ActId IS NOT null THEN DD_ActId
							WHEN Gen_ActId IS NOT null THEN Gen_ActId
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * from(    
	
			
	-- 1 DueDates
	SELECT TOP 100 PERCENT [dd].[ActId] AS DD_ActId, [dd].[DDId] AS DD_DDId
		, [dd].[ActionDue] AS DD_ActionDue, [dd].[DueDate] AS DD_DueDate, [dd].[Indicator] AS DD_Indicator
		, [atty].Attorney AS DD_Attorney, [atty].AttorneyName AS DD_AttorneyName, [dd].[DateTaken] AS DD_DateTaken
		, CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintDueDateRemarks = 0 THEN ''
				ELSE ISNULL([dd].[Remarks],'')
		  END AS [DD_Remarks]
		  , ISNULL(ic.value, '#ffffff') AS DD_IndicatorColor
		  , ROW_NUMBER() OVER(PARTITION BY [dd].[ActId] ORDER BY [dd].[DueDate] ASC, [dd].[ActionDue]) AS DD_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NoLock) ON [dd].[ActId] = [t].[ActId]
	INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NoLock) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblGMMatter] [gm] WITH (NoLock) ON [ad].[MatId] = [gm].[MatId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
	LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
	cross apply ( values(
		cast(case when @IsLimitedUserG=1 Then 1
		when [gm].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		Where @ElementOutput<>1
	) AS DueDates
	FULL OUTER JOIN

	-- 2 Images 
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as RowNumber, t.ActId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as RowNumber, t.ActId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as Img_OrderOfEntry, t.ActId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images
	ON 1=0
	FULL OUTER JOIN(
	SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_ActId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(
	--4 GenDoc  
	Select [t].ActId As Gen_ActId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NoLock) ON logDtl.DataKeyValue = [t].ActId 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NoLock) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].ActId As Gen_ActId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblQELog AS logMain WITH (NoLock) ON logMain.DataKeyValue = [t].ActId And (logMain.DataKey = 'ActId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NoLock) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].ActId As Gen_ActId, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0
	) AS SubTable
	ON MainTable.[ActId] = SubTable.DATA_ActId
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                               PROCEDURE [dbo].[procWebPatActionDuePrintScreen]
	(	@IDs varchar(max) = null
		, @PrintActionDueRemarks bit = null
		, @PrintDueDateRemarks bit = null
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

	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	If @ElementOutput = 1
	BEGIN
	SET @SettingDateFormat = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportDateFormat')
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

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

	DECLARE @t TABLE( [ActId] [int] NOT NULL PRIMARY KEY)

	INSERT INTO @t([ActId])
	SELECT DISTINCT [i].[ActId]
	FROM [dbo].[tblPatActionDue] [i] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[ActId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [CaseNumber], [CountryName], [SubCase], [ActionType], [ActId]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY [CaseNumber], [CountryName], [SubCase], [ActionType], [ActId] ORDER BY 
				MainTable.[CaseNumber], MainTable.[SubCase], MainTable.[ActionType]
				, DD_ActId desc, Gen_ActId desc, Img_LinkId desc
				, DD_OrderOfEntry, Gen_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	-- 0 ActionsDue
	SELECT TOP 100 PERCENT [ad].[ActId], [ad].[CaseNumber], [ad].[Country], [c].[CountryName], [ad].[SubCase]
		, [ad].[ActionType], [ad].[BaseDate], [ad].[ResponseDate]		
		, '' AS [RespOffice], [ad].[IsElectronic], [ad].[VerifyDate]
		, CASE [ca].[AppTitle] 
			WHEN NULL THEN [i].[InvTitle] 
			WHEN '' THEN [i].[InvTitle] 
			ELSE [ca].[AppTitle] 
		  END AS [Title]		
		, [ca].[CaseType], [ca].[AppNumber], [ca].[FilDate], [ca].[ApplicationStatus]
		, CASE	WHEN @PrintActionDueRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintActionDueRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],''))
		  END AS [Remarks]
		, [ad].[IsOfficeAction], [ad].[CreatedBy], [ad].[UpdatedBy], [ad].[DateCreated], [ad].[LastUpdate]
		, [att].[Attorney] AS Responsible, [ca].AppId
		, [DueDates] = CASE WHEN @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([dd].[ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(dd.DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(dd.Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(atty.AttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(dd.DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([dd].[Remarks],'') END
								)
								FROM [tblPatDueDate] [dd] WITH (NOLOCK)
								LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
								WHERE [dd].[ActId] = [ad].[ActId]
        						ORDER BY [dd].[DueDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
								ELSE '' END
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')
								+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].ActId As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[ActId]
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'P') 
								Union
								Select [t].ActId As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'P') 
								Union
								Select [t].ActId As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'P') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [ad].[ActId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[ActId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ad.[ActId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t] 
	INNER JOIN [dbo].[tblPatActionDue] AS [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[ActId]
	INNER JOIN [dbo].[tblPatCountryApplication] AS [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId] 
	INNER JOIN [dbo].[tblPatInvention] AS [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] 
	INNER JOIN [dbo].[tblPatCountry] AS [c] WITH (NOLOCK) ON [ad].[Country] = [c].[Country] 
	LEFT JOIN [dbo].[tblAttorney] AS [att] WITH (NOLOCK) ON [ad].[ResponsibleID] = [att].[AttorneyID]
	
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [ca].[RespOffice] in (Select RespOffice From @RespOfficeFilterP Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		) AS MainTable

	LEFT JOIN
	(select DATA_ActId = CASE WHEN DD_ActId IS NOT null THEN DD_ActId
							WHEN Gen_ActId IS NOT null THEN Gen_ActId
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * from( 	
	-- 1 DueDates
	SELECT TOP 100 PERCENT [dd].[ActId] AS DD_ActId, [dd].[DDId] AS DD_DDId
		, [dd].[ActionDue] AS DD_ActionDue, [dd].[DueDate] AS DD_DueDate, [dd].[Indicator] AS DD_Indicator
		, [atty].Attorney AS DD_Attorney, [atty].AttorneyName AS DD_AttorneyName, [dd].[DateTaken] AS DD_DateTaken
		, ISNULL(ic.value, '#ffffff') AS DD_IndicatorColor
		, CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintDueDateRemarks = 0 THEN ''
				ELSE ISNULL([dd].[Remarks],'')
		  END AS [DD_Remarks]
		  , ROW_NUMBER() OVER(PARTITION BY [dd].[ActId] ORDER BY [dd].[DueDate] ASC, [dd].[ActionDue]) AS DD_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[ActId]
	INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
	LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [ca].[RespOffice] in (Select RespOffice From @RespOfficeFilterP Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		WHERE  @ElementOutput<>1
	) AS DueDates
	FULL OUTER JOIN

	-- 2 Images 
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as RowNumber, t.ActId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as RowNumber, t.ActId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as Img_OrderOfEntry, t.ActId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActId' AND fd.DataKeyValue=t.ActId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

	ON 1=0
	FULL OUTER JOIN(
	SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_ActId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(
	--8 GenDoc  
	Select [t].ActId As Gen_ActId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[ActId]
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActId') 
		 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].ActId As Gen_ActId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].ActId As Gen_ActId, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0
	) AS SubTable
	ON MainTable.[ActId] = SubTable.DATA_ActId
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                   PROCEDURE [dbo].[procWebGMCostTrackingPrintScreen]
	(	@IDs varchar(max) = null
		, @PrintRemarks bit = 0
		, @PrintGenDocs bit = 1
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @SettingLanguageCode varchar(max)=''
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
	  )
AS

	SET NOCOUNT ON;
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	DECLARE @t TABLE([Id] int)
	
	INSERT INTO @t
	SELECT distinct [t].[Id]
	FROM [dbo].[tblGMCostTracking] [cost] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@IDs,'|') AS [t] ON [cost].[CostTrackID] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [CaseNumber], [SubCase], [CostType], [PayDate], [InvoiceNumber]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY MainTable.[CaseNumber], MainTable.[SubCase], MainTable.[CostType], MainTable.[PayDate], MainTable.[InvoiceNumber] ORDER BY 
				MainTable.[CaseNumber], MainTable.[SubCase], MainTable.[CostType], MainTable.[PayDate], MainTable.[InvoiceNumber]
				, Gen_Id desc, Img_LinkId desc
				, Gen_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	-- 0 CostTracking
	(SELECT TOP 100 PERCENT [ct].[CostTrackID]
		, [ct].[CaseNumber], [ct].[SubCase]
		, [gm].[MatterType]
        , [ct].[CostType]
        , [ct].[PayDate]
        , [ct].[InvoiceAmount]
		, [ct].[InvoiceDate]
        , [ct].[ExchangeRate]
        , [ct].[CurrencyType]
        , [ct].[NetCost]
        , [ct].[InvoiceNumber]
        , [gm].[RespOffice]
        , [a].[Agent]
        , [a].[AgentName]
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([ct].[Remarks],''), 32767),ISNULL([ct].[Remarks],'')) ELSE '' END AS [Remarks]
        , [ct].[CreatedBy]
        , [ct].[DateCreated]
        , [ct].[UpdatedBy]
        , [ct].[LastUpdate]
        , [gm].MatId
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].Id As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NoLock) ON logDtl.DataKeyValue = [t].Id  
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'CostTrackId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NoLock) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'G') 
								Union
								Select [t].Id As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NoLock) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'CostTrackId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NoLock) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'G') 
								Union
								Select [t].Id As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'CostTrackId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'G') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [ct].[CostTrackId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[Id] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='CostTrackId' AND fd.DataKeyValue=t.Id
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ct.[CostTrackId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t] 
	INNER JOIN [dbo].[tblGMCostTracking] AS [ct] WITH (NOLOCK) ON [ct].[CostTrackId] = [t].[Id]
	INNER JOIN [dbo].[tblGMMatter] AS [gm] WITH (NOLOCK) ON [gm].[MatId] = [ct].[MatId]
	LEFT JOIN [dbo].[tblAgent] AS [a] WITH (NOLOCK) ON [ct].[AgentID] = [a].[AgentID]
	) AS MainTable

	LEFT JOIN
	(select DATA_CostTrackID = CASE WHEN Gen_Id IS NOT null THEN Gen_Id
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * from

	
	-- 2 Images 	
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='CostTrackId' AND fd.DataKeyValue=t.Id
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='CostTrackId' AND fd.DataKeyValue=t.Id
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='CostTrackId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

	FULL OUTER JOIN	
	(
	SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_Id ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
				--3 GenDoc  
	(Select [t].Id As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NoLock) ON logDtl.DataKeyValue = [t].Id  
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'CostTrackId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NoLock) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0)  AND @ElementOutput<>1
	Union
	Select [t].Id As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NoLock) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'CostTrackId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NoLock) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0)  AND @ElementOutput<>1
	Union
	Select [t].Id As Gen_Id, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'CostTrackId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'G') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0

	) AS SubTable
	ON MainTable.[CostTrackID] = SubTable.DATA_CostTrackID
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                       PROCEDURE [dbo].[procWebPatInvCostTrackingPrintScreen]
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

	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	If @ElementOutput = 1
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
				, Gen_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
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
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([ct].[Remarks],''), 32767),[ct].[Remarks]) ELSE '' END AS [Remarks]
        , [ct].[CreatedBy]
        , [ct].[DateCreated]
        , [ct].[UpdatedBy]
        , [ct].[LastUpdate]
        , [i].InvId
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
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
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='CostTrackInvId' AND fd.DataKeyValue=t.Id
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='CostTrackInvId' AND fd.DataKeyValue=t.Id
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='CostTrackInvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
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
	--		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @@ElementOutput<>1
	--Union
	(Select [t].Id As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].Id And (logMain.DataKey = 'CostTrackInvId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.ScreenId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	--Union
	--Select [t].Id As Gen_Id, 'Electronic Forms' As Gen_DocType,
	--	Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
	--	logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
	--	From @t [t]
	--	INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'CostTrackId')
	--	LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
	--	Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @@ElementOutput<>1 
	--	AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0

	) AS SubTable
	ON MainTable.[CostTrackID] = SubTable.DATA_CostTrackID
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                               PROCEDURE [dbo].[procWebDMSDiscPrintScreen]
	(	@IDs varchar(max) = null
	  , @PrintQuestionnaire varchar(max) = null
	  , @PrintRemarks bit = 1
      , @PrintInventors bit = 1
	  , @ShowNonEmployeeInDifferentRow bit = 1
	  , @PrintAbstract bit = 1
      , @PrintImage bit = 1		
      , @PrintImageDetail bit = 0
	  , @PrintKeywords bit = 1
	  , @PrintGenDocs bit = 1
	  , @PrintReviewers bit = 1
	  , @PrintRelatedInv bit = 1
	  , @PrintRelatedApp bit = 1
	  , @PrintRelatedDisclosures bit = 1
	  , @PrintActions bit = 1
      , @PrintActionsAll bit = 0
	  , @PrintDueDateRemarks bit = 0
	  , @PrintDiscussions bit = 0
      , @ReportFormat int = 0
	  , @UserID varchar(max) = null
	  , @SettingLanguageCode varchar(max)=''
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	DECLARE @IsAdmin AS bit
	DECLARE @IsUserReviewerInDMS AS bit
	DECLARE @IsUserInventorInDMS AS bit
	DECLARE @IsUserDMSModify AS bit

	DECLARE @UserType AS int
	DECLARE @EntityFilterType AS int
	DECLARE @ReviewerId AS int

	SELECT @UserType = UserType, @EntityFilterType=EntityFilterType From tblCPiUsers WITH (NOLOCK) Where Id=@UserID
	SELECT @ReviewerId = EntityId FROM tblCPiUserEntityFilter WITH (NOLOCK) Where UserId=@UserID
	
	if (@UserType = 3 OR @UserType = 99)
	Begin
		Set @IsAdmin = 1
		Set @IsUserReviewerInDMS = 0
		Set @IsUserInventorInDMS = 0
		Set @IsUserDMSModify = 0
	End
	Else
	Begin
		Set @IsAdmin = 0
		if(exists(Select 1 FROM tblCPiUserSystemRoles WITH (NOLOCK) Where UserId=@UserID AND SystemId='DMS' AND RoleId='Modify'))
		Begin
			Set @IsUserDMSModify = 1
			Set @IsUserReviewerInDMS = 0
			Set @IsUserInventorInDMS = 0
		End
		Else
		Begin
			Set @IsUserDMSModify = 0
			if(exists(Select 1 FROM tblCPiUserSystemRoles WITH (NOLOCK) Where UserId=@UserID AND SystemId='DMS' AND RoleId='Reviewer'))
				Set @IsUserReviewerInDMS = 1
			Else 
				Set @IsUserReviewerInDMS = 0
			if(exists(Select 1 FROM tblCPiUserSystemRoles WITH (NOLOCK) Where UserId=@UserID AND SystemId='DMS' AND RoleId='Inventor'))
				Set @IsUserInventorInDMS = 1
			Else
				Set @IsUserInventorInDMS = 0
		End
	End	

	DECLARE @FamilyNumberOn AS bit
	IF EXISTS(SELECT 1 FROM [tblPubOptions] [o] WITH (NOLOCK)
			WHERE ([o].[OptionKey] = 'PMS') 
				AND ([o].[OptionSubKey] = 'IsFamilyNumber_ON') 
				AND  ([o].[OptionValue] = 'YES'))
		SET @FamilyNumberOn = 1
	ELSE
		SET @FamilyNumberOn = 0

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
	
	DECLARE @t TABLE (
		[DMSId] [int] NOT NULL PRIMARY KEY,
		[DisclosureNumber] [varchar](max) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[FamilyLink] [varchar](max) COLLATE SQL_Latin1_General_CP1_CI_AS NULL )

	INSERT INTO @t([DMSId], [DisclosureNumber])
	SELECT DISTINCT [d].[DMSId], [d].[DisclosureNumber]
	FROM [tblDMSDisclosure] [d] WITH (NOLOCK)
	INNER JOIN [dbo].[fnSplitId](@IDs,'|') AS [t] ON [d].[DMSId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [DisclosureNumber]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY [DisclosureNumber] ORDER BY
				[DisclosureNumber]
				, RelInv_DMSId  desc, RelApp_DMSId  desc, Act_DMSId  desc, Qst_DMSId desc, Discuss_DMSId  desc, Discuss_OrderOfEntry, Reply_DiscussId desc, Gen_DMSId  desc, Img_LinkId desc
				, RelInv_OrderOfEntry, RelApp_OrderOfEntry, Act_OrderOfEntry, Qst_GroupId, Qst_OrderOfEntry, Reply_OrderOfEntry, Gen_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	-- 0 Invention - tblDMSDisclosure
	SELECT  [t].[FamilyLink]
		, [d].[DMSId], [d].[DisclosureNumber], [d].Recommendation
		, [d].[DisclosureTitle], [att].[Attorney]
		, [o].[Owner], [c].[Client]
		, [d].[DisclosureStatus], [d].[DisclosureDate], [d].DisclosureStatusDate
		, CASE WHEN @PrintAbstract <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([d].[Abstract],''), 32767),[d].[Abstract]) ELSE '' END AS [Abstract]		
		, CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([d].[Remarks],''), 32767),[d].[Remarks]) ELSE '' END AS [Remarks]
		, [d].[RespOffice]
		, [d].[CreatedBy], [d].[UpdatedBy], [d].[DateCreated], [d].[LastUpdate]
		, [c].[ClientName], [o].[OwnerName], [att].[AttorneyName]
		, [Inventors] = CASE WHEN @PrintInventors <> 0 THEN
						   STUFF((SELECT ( '; ' + [ir].[Inventor] )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblDMSInventor] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[DMSId] = [d].[DMSId] AND (@ShowNonEmployeeInDifferentRow = 0 OR ([il].IsNonEmployee = 0))
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '') 
                          ELSE '' END
		, [NonEmployeeInventors] = ISNULL(CASE WHEN @PrintInventors <> 0 AND @ShowNonEmployeeInDifferentRow = 1 THEN
						   STUFF((SELECT ( '; ' + [ir].[Inventor] )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblDMSInventor] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[DMSId] = [d].[DMSId] AND [il].IsNonEmployee = 1
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
                          ELSE '' END, '')
		, [Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
							STUFF((SELECT ( '; ' + [k].[Keyword] )
							FROM [tblDMSKeyword] [k] WITH (NOLOCK)
							WHERE [k].[DMSId] = [d].[DMSId]
        					ORDER BY [k].[Keyword]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
						ELSE '' END
		, [Reviewers] = CASE WHEN @PrintReviewers <> 0 THEN
						   LEFT(STUFF((SELECT ( '; ' + [u].[FirstName] + ' ' + [u].[LastName] )
                           FROM [tblDMSReview] [r] WITH (NOLOCK)
						   INNER JOIN tblCPiUsers [u] WITH (NOLOCK) ON r.UserId = u.Id
                           WHERE [r].[DMSId] = [d].[DMSId]
                           ORDER BY [r].DMSReviewId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) 
                          ELSE '' END  
		, [RelatedInventions] = CASE WHEN @PrintRelatedInv <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ri].[RelInv_CaseNumber],'')+@FieldDelimiter+' '+ISNULL(ri.RelInv_DisclosureStatus,'')+@FieldDelimiter+' '+ISNULL(ri.RelInv_Owner,'')+@FieldDelimiter+' '+ ISNULL(ri.RelInv_Attorney1,'')
								+@FieldDelimiter+' '+ ISNULL(ri.RelInv_Attorney2,'')+@FieldDelimiter+' '+ ISNULL(ri.RelInv_Attorney3,'')+@FieldDelimiter+' '+ ISNULL(ri.RelInv_InvTitle,''))
								FROM ( 
								Select t1.DMSId AS RelInv_DMSId, t1.OrderOfEntry AS RelInv_OrderOfEntry, t2.CaseNumber AS RelInv_CaseNumber
								, t2.InvTitle AS RelInv_InvTitle, t2.DisclosureStatus AS RelInv_DisclosureStatus, 
								RelInv_Owner = STUFF((SELECT ( '; ' + [o].[Owner] )
									FROM tblPatOwnerInv [oi] WITH (NOLOCK)
									inner join tblOwner [o] WITH (NOLOCK) ON oi.OwnerID = o.OwnerID
									WHERE [oi].[InvId] = [t2].[InvId]
        							ORDER BY [oi].[OrderOfEntry]
        							FOR XML PATH( '' )), 1, 2, ''), 
								a1.Attorney AS RelInv_Attorney1, a2.Attorney AS RelInv_Attorney2, a3.Attorney AS RelInv_Attorney3
								From @t [t]
								inner join tblPatInventionRelatedDisclosure t1 WITH (NOLOCK) ON t1.[DMSId] = [t].[DMSId] 
								inner join tblPatInvention t2 WITH (NOLOCK) on  t1.InvId = t2.InvId
								left join tblAttorney a1 WITH (NOLOCK) on t2.Attorney1ID=a1.AttorneyID
								left join tblAttorney a2 WITH (NOLOCK) on t2.Attorney2ID=a2.AttorneyID
								left join tblAttorney a3 WITH (NOLOCK) on t2.Attorney3ID=a3.AttorneyID
								) AS ri 
								WHERE [ri].[RelInv_DMSId] = [d].[DMSId]
        						Order by ri.RelInv_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [RelatedApplications] = CASE WHEN @PrintRelatedApp <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ra].[RelApp_CaseNumber],'')+@FieldDelimiter+' '+ISNULL(ra.RelApp_Country,'')+@FieldDelimiter+' '+ISNULL(ra.RelApp_SubCase,'')+@FieldDelimiter+' '+ ISNULL(ra.RelApp_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(ra.RelApp_ApplicationStatus,'')+@FieldDelimiter+' '+ ISNULL(ra.RelApp_AppNumber,'')+@FieldDelimiter+' '+ ISNULL(FORMAT(ra.RelApp_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+' '+ ISNULL(ra.RelApp_PatNumber,'')+@FieldDelimiter+' '+ ISNULL(FORMAT(ra.RelApp_IssDate,@SettingDateFormat,@SettingLanguageCode),''))
								FROM ( 
								Select t1.AppId AS RelApp_AppId, t2.DMSId AS RelApp_DMSId, t2.InvId AS RelApp_InvId, t1.CaseNumber AS RelApp_CaseNumber, t1.Country AS RelApp_Country, 
								t1.SubCase AS RelApp_SubCase, t1.CaseType AS RelApp_CaseType, t1.ApplicationStatus AS RelApp_ApplicationStatus,
								t1.AppNumber AS RelApp_AppNumber, t1.FilDate AS RelApp_FilDate, t1.PatNumber AS RelApp_PatNumber, t1.IssDate AS RelApp_IssDate
								, t1.AppTitle AS RelApp_AppTitle , t2.OrderOfEntry  AS RelApp_OrderOfEntry
								From @t [t] 
								inner join tblPatInventionRelatedDisclosure t2 WITH (NOLOCK) ON t2.[DMSId] = [t].[DMSId]
								inner join tblPatCountryApplication t1 WITH (NOLOCK) on  t1.InvId = t2.InvId
								) AS ra 
								WHERE [ra].[RelApp_DMSId] = [d].[DMSId]
        						Order by ra.RelApp_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [RelatedDisclosures] = CASE WHEN @PrintRelatedDisclosures <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rd].RelDisc_DisclosureNumber,'')+@FieldDelimiter+' '+ISNULL(rd.RelDisc_DisclosureTitle,'')+@FieldDelimiter+' '+ISNULL(rd.RelDisc_DisclosureStatus,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(rd.RelDisc_DisclosureDate,@SettingDateFormat,@SettingLanguageCode),''))
								FROM ( 
								Select t1.DMSId AS RelDisc_RelatedDMSId, t2.DMSId AS RelDisc_DMSId, t1.DisclosureNumber AS RelDisc_DisclosureNumber, 
								t1.DisclosureTitle AS RelDisc_DisclosureTitle, t1.DisclosureStatus AS RelDisc_DisclosureStatus, t1.DisclosureDate AS RelDisc_DisclosureDate
								, ROW_NUMBER() OVER(PARTITION BY t2.DMSId ORDER BY t1.[DisclosureNumber]) AS RelDisc_OrderOfEntry
								 From @t [t] 
								inner join tblDMSDisclosureRelatedDisclosure t2 WITH (NOLOCK) ON t2.[DMSId] = [t].[DMSId]
								inner join [tblDMSDisclosure] t1 WITH (NOLOCK) on  t1.DMSId = t2.RelatedDMSId
								) AS rd 
								WHERE [rd].[RelDisc_DMSId] = [d].[DMSId]
        						Order by rd.RelDisc_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Actions] = CASE WHEN @PrintActions <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([act].[Act_ActionDue],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(act.Act_DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(act.Act_Indicator,'')
								+@FieldDelimiter+' '+ISNULL(act.Act_DueDateAttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(act.Act_DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+CASE WHEN @PrintDueDateRemarks=1 THEN IsNull(@FieldDelimiter+' '+d.Remarks, @FieldDelimiter) ELSE '' END)
								FROM ( 
								Select d.ActId AS Act_ActId, d.ActionDue AS Act_ActionDue, d.CreatedBy AS Act_CreatedBy, d.DDId AS Act_DDId, d.DateTaken AS Act_DateTaken
								, d.DueDate AS Act_DueDate, d.Indicator AS Act_Indicator,
								IsNull(d.Remarks, '') as Act_Remarks, IsNull(att.Attorney, '') as Act_Responsible, A.DMSId AS Act_DMSId
								, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName
								from @t [t]
								inner join tblDMSActionDue A WITH (NOLOCK) ON A.[DMSId] = [t].[DMSId] 
								inner join tblDMSDueDate D WITH (NOLOCK) On D.ActId = A.ActId
								left join tblAttorney att WITH (NOLOCK) on a.ResponsibleID=att.AttorneyID
								left join tblAttorney atty WITH (NOLOCK) on D.AttorneyID=atty.AttorneyID
								WHERE (@PrintActionsAll <> 0 OR (@PrintActionsAll = 0 AND [d].[DateTaken] IS NULL) )
								) AS act 
								WHERE [act].[Act_DMSId] = [d].[DMSId]
        						Order by act.Act_DueDate, act.Act_ActionDue
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Questionnaire] = CASE WHEN @PrintQuestionnaire <> '|' AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + IIF(Qst_OrderOfEntry = 1, Qst_GroupName + ':', '')
								+ char(10) + ISNULL(qst.Qst_Question,'')
								+@FieldDelimiter+' '+IIf(qst.Qst_AnswerType <> 'DateTime', ISNULL(qst.Qst_Answer,''),
										ISNULL(FORMAT(PARSE(qst.Qst_Answer AS datetime(7)),@SettingDateFormat,@SettingLanguageCode),'')))
								FROM ( 
								SELECT [t].DMSId AS Qst_DMSId
								, [qg].GroupId AS Qst_GroupId
								, qgp.GroupName AS Qst_GroupName
								, qg.Question AS Qst_Question
								, qg.AnswerType AS Qst_AnswerType
								, q.Answer AS Qst_Answer
								, ROW_NUMBER() OVER(PARTITION BY [t].DMSId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblDMSQuestion] q WITH (NOLOCK) ON [q].DMSId = [t].DMSId AND Q.Answer IS NOT NULL
								INNER JOIN [tblDMSQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
								INNER JOIN [tblDMSQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
								) AS qst
								WHERE qst.Qst_DMSId = d.DMSId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Discussions] = CASE WHEN @PrintDiscussions <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([disc].[Discuss_Msg],'')+@FieldDelimiter+' '+ISNULL(disc.Discuss_Recommendation,'') +@FieldDelimiter+' '+ISNULL(disc.Discuss_PostedBy,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(disc.Discuss_PostedOn,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(disc.[Discuss_Replies],''))
								FROM ( 
								Select d.DMSId AS Discuss_DMSId, d.[DiscussId] AS Discuss_DiscussId, d.[DiscussionMsg] AS Discuss_Msg, d.[OrderOfEntry] AS Discuss_OrderOfEntry, d.[Recommendation] AS Discuss_Recommendation
								, d.[CreatedBy] AS Discuss_PostedBy, d.[DateCreated] AS Discuss_PostedOn
										,[Discuss_Replies] = STUFF((SELECT ( '|'+' ' + ISNULL([reply].[Reply_msg],'')+@FieldDelimiter+' '+ISNULL(reply.Reply_PostedBy,'')
										+@FieldDelimiter+' '+ISNULL(FORMAT(reply.Reply_PostedOn,@SettingDateFormat,@SettingLanguageCode),''))
										FROM ( 
										Select dr.[DiscussId] AS Reply_DiscussId, dr.[ReplyMsg] AS Reply_msg, dr.[OrderOfEntry] AS Reply_OrderOfEntry
											, dr.[CreatedBy] AS Reply_PostedBy, dr.[DateCreated] AS Reply_PostedOn
										From [dbo].[tblDMSDiscussionReply] dr WITH (NOLOCK)
										WHERE dr.DiscussId = d.DiscussId
										) AS reply
        										Order by reply.Reply_OrderOfEntry
        										FOR XML PATH( '' )), 1, 2, '')	
								From @t [t] 
								INNER JOIN [tblDMSDisclosure] [disclosure] WITH (NOLOCK) ON [disclosure].[DMSId] = [t].[DMSId]
								Inner Join [tblDMSDiscussion] d WITH (NOLOCK) ON d.DMSId = [t].[DMSId] 
								Left Join tblDMSInventor i WITH (NOLOCK) ON i.DMSId = [t].[DMSId] 
								Where @PrintDiscussions<>0 AND (d.[isPrivate]=0 OR @IsAdmin=1 
								OR (@IsUserReviewerInDMS=1 AND ((Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND r.EntityType=1 AND r.EntityId=disclosure.ClientID)) OR(Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND r.EntityType=3 AND r.EntityId=disclosure.OwnerID)) AND (Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND @EntityFilterType=r.EntityType AND r.ReviewerId=@ReviewerId))))
								OR (@IsUserInventorInDMS=1 AND i.InventorID = 1 AND i.InventorID=@ReviewerId)
								OR @IsUserDMSModify=1)
								) AS disc
								WHERE disc.Discuss_DMSId = [d].[DMSId]
        						Order by disc.Discuss_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gen].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gen.Gen_DocDesc,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(gen.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(gen.Gen_GenBy,''))
								FROM ( 
								Select [t].[DMSId] As Gen_DMSId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[DMSId] 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'DMSId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'D') 
								Union
								Select [t].[DMSId] As Gen_DMSId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[DMSId] And (logMain.DataKey = 'DMSId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'D') 
								Union
								Select [t].[DMSId] As Gen_DMSId, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[DMSId] And (logMain.DataKey = 'DMSId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'D') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gen
								WHERE gen.Gen_DMSId = [d].[DMSId]
        						Order by gen.Gen_DocDesc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[DMSId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.DMSId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = d.[DMSId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblDMSDisclosure] [d] WITH (NOLOCK) ON [d].[DMSId] = [t].[DMSId]
	LEFT JOIN [tblClient] [c] WITH (NOLOCK) ON [d].[ClientID] = [c].[ClientID]
	LEFT JOIN [tblOwner] [o] WITH (NOLOCK) ON [d].[OwnerID] = [o].[OwnerID]
	LEFT JOIN [tblAttorney] [att] WITH (NOLOCK) ON [d].[AttorneyID] = [att].[AttorneyID]
	) AS MainTable

	LEFT JOIN
	(select DATA_DMSID = CASE WHEN Img_LinkId IS NOT null THEN Img_LinkId
							WHEN RelInv_DMSId IS NOT null THEN RelInv_DMSId
							WHEN RelApp_DMSId IS NOT null THEN RelApp_DMSId
							WHEN RelDisc_DMSId IS NOT null THEN RelDisc_DMSId
							WHEN Act_DMSId IS NOT null THEN Act_DMSId
							WHEN Gen_DMSId IS NOT null THEN Gen_DMSId
							WHEN Qst_DMSId IS NOT null THEN Qst_DMSId
							WHEN Discuss_DMSId IS NOT null THEN Discuss_DMSId
					 END
	, * from

		-- 1 Image 
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.DMSId order by fl.FileId) as RowNumber, t.DMSId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.DMSId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.DMSId order by fl.FileId) as RowNumber, t.DMSId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.DMSId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.DMSId order by fl.FileId) as Img_OrderOfEntry, t.DMSId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.DMSId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images
		FULL OUTER JOIN(

	-- Related Invention  
		Select t1.DMSId AS RelInv_DMSId, t1.InvId AS RelInv_InvId, t2.CaseNumber AS RelInv_CaseNumber
		, t2.InvTitle AS RelInv_InvTitle, t2.DisclosureStatus AS RelInv_DisclosureStatus, 
		RelInv_Owner = STUFF((SELECT ( '; ' + [o].[Owner] )
									FROM tblPatOwnerInv [oi] WITH (NOLOCK)
									inner join tblOwner [o] WITH (NOLOCK) ON oi.OwnerID = o.OwnerID
									WHERE [oi].[InvId] = [t2].[InvId]
        							ORDER BY [oi].[OrderOfEntry]
        							FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 
		a1.Attorney AS RelInv_Attorney1, a2.Attorney AS RelInv_Attorney2, a3.Attorney AS RelInv_Attorney3
		, a4.Attorney AS RelInv_Attorney4, a5.Attorney AS RelInv_Attorney5
		, [RelInv_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, ROW_NUMBER() OVER(PARTITION BY t1.DMSId ORDER BY t1.[OrderOfEntry]) AS RelInv_OrderOfEntry
		From @t [t]
		inner join tblPatInventionRelatedDisclosure t1 WITH (NOLOCK) ON t1.[DMSId] = [t].[DMSId] 
		inner join tblPatInvention t2 WITH (NOLOCK) on  t1.InvId = t2.InvId
		left join tblAttorney a1 WITH (NOLOCK) on t2.Attorney1ID=a1.AttorneyID
		left join tblAttorney a2 WITH (NOLOCK) on t2.Attorney2ID=a2.AttorneyID
		left join tblAttorney a3 WITH (NOLOCK) on t2.Attorney3ID=a3.AttorneyID
		left join tblAttorney a4 WITH (NOLOCK) on t2.Attorney4ID=a4.AttorneyID
		left join tblAttorney a5 WITH (NOLOCK) on t2.Attorney5ID=a5.AttorneyID
		where @PrintRelatedInv <> 0 AND @ElementOutput<>1
		) AS RelatedInvention

		ON 1=0
		FULL OUTER JOIN(
	-- Related App  		 
	   Select t1.AppId AS RelApp_AppId, t2.DMSId AS RelApp_DMSId, t2.InvId AS RelApp_InvId, t1.CaseNumber AS RelApp_CaseNumber, t1.Country AS RelApp_Country, 
	   t1.SubCase AS RelApp_SubCase, t1.CaseType AS RelApp_CaseType, t1.ApplicationStatus AS RelApp_ApplicationStatus,
	   t1.AppNumber AS RelApp_AppNumber, t1.FilDate AS RelApp_FilDate, t1.PatNumber AS RelApp_PatNumber, t1.IssDate AS RelApp_IssDate
	   , t1.AppTitle AS RelApp_AppTitle
	   , ROW_NUMBER() OVER(PARTITION BY t2.DMSId ORDER BY t2.[OrderOfEntry]) AS RelApp_OrderOfEntry
	   From @t [t] 
	   inner join tblPatInventionRelatedDisclosure t2 WITH (NOLOCK) ON t2.[DMSId] = [t].[DMSId]
	   inner join tblPatCountryApplication t1 WITH (NOLOCK) on  t1.InvId = t2.InvId
	   where (@PrintRelatedApp <> 0) AND @ElementOutput<>1
	   ) AS RelatedApp

	   ON 1=0
		FULL OUTER JOIN(
	-- Related Disc  		 
	   Select t1.DMSId AS RelDisc_RelatedDMSId, t2.DMSId AS RelDisc_DMSId, t1.DisclosureNumber AS RelDisc_DisclosureNumber, 
	   t1.DisclosureTitle AS RelDisc_DisclosureTitle, t1.DisclosureStatus AS RelDisc_DisclosureStatus, t1.DisclosureDate AS RelDisc_DisclosureDate
	   , ROW_NUMBER() OVER(PARTITION BY t2.DMSId ORDER BY t1.[DisclosureNumber]) AS RelDisc_OrderOfEntry
	   From @t [t] 
	   inner join tblDMSDisclosureRelatedDisclosure t2 WITH (NOLOCK) ON t2.[DMSId] = [t].[DMSId]
	   inner join [tblDMSDisclosure] t1 WITH (NOLOCK) on  t1.DMSId = t2.RelatedDMSId
	   where (@PrintRelatedDisclosures <> 0) AND @ElementOutput<>1
	   ) AS RelatedDisclosures

		ON 1=0
		FULL OUTER JOIN(
   
    -- Actions Due 
	Select d.ActId AS Act_ActId, d.ActionDue AS Act_ActionDue, d.CreatedBy AS Act_CreatedBy, d.DDId AS Act_DDId, d.DateTaken AS Act_DateTaken
	, d.DueDate AS Act_DueDate, d.Indicator AS Act_Indicator,
	CASE WHEN @PrintDueDateRemarks=1 THEN IsNull(d.Remarks, '') ELSE '' END as Act_Remarks, IsNull(att.Attorney, '') as Act_Responsible, A.DMSId AS Act_DMSId
	, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName
	, ISNULL(ic.value, '#ffffff') AS Act_IndicatorColor
	, ROW_NUMBER() OVER(PARTITION BY A.DMSId ORDER BY D.[DueDate] ASC, D.[ActionDue]) AS Act_OrderOfEntry
	from @t [t]
	inner join tblDMSActionDue A WITH (NOLOCK) ON A.[DMSId] = [t].[DMSId] 
	inner join tblDMSDueDate D WITH (NOLOCK) On D.ActId = A.ActId
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(d.Indicator, substring(d.Indicator, patindex('%[^a-zA-Z0-9]%', d.Indicator), 1), '_')
	left join tblAttorney att WITH (NOLOCK) on a.ResponsibleID=att.AttorneyID
	left join tblAttorney atty WITH (NOLOCK) on D.AttorneyID=atty.AttorneyID
	WHERE (@PrintActions <> 0)
	AND (@PrintActionsAll <> 0 OR (@PrintActionsAll = 0 AND [d].[DateTaken] IS NULL) )
	 AND @ElementOutput<>1
	) AS Actions

	ON 1=0
	FULL OUTER JOIN
	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_DMSId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(
    -- GenDoc  
	Select [t].[DMSId] As Gen_DMSId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[DMSId] 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'DMSId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'D') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].[DMSId] As Gen_DMSId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[DMSId] And (logMain.DataKey = 'DMSId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'D') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].[DMSId] As Gen_DMSId, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[DMSId] And (logMain.DataKey = 'DMSId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'D') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GenDoc
	) AS GenDocTable
	ON 1=0
	FULL OUTER JOIN(

	-- Questionnaire
	SELECT [t].DMSId AS Qst_DMSId
		, [qg].GroupId AS Qst_GroupId
		, qgp.GroupName AS Qst_GroupName
		, qg.Question AS Qst_Question
		, qg.AnswerType AS Qst_AnswerType
		, q.Answer AS Qst_Answer
		, ROW_NUMBER() OVER(PARTITION BY [t].DMSId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblDMSQuestion] q WITH (NOLOCK) ON [q].DMSId = [t].DMSId AND Q.Answer IS NOT NULL
	INNER JOIN [tblDMSQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
	INNER JOIN [tblDMSQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
	WHERE @PrintQuestionnaire <> '|'  AND @ElementOutput<>1
	) AS Questionnaire
	ON 1 = 0
	FULL OUTER JOIN(
	SELECT *
	, MAX(Reply_OrderOfEntry) OVER(PARTITION BY Reply_DiscussId) AS Reply_MaxOrderOfEntry
	FROM
	--Discussion
	(Select d.DMSId AS Discuss_DMSId, d.[DiscussId] AS Discuss_DiscussId, d.[DiscussionMsg] AS Discuss_Msg, d.[Recommendation] AS Discuss_Recommendation
	, d.[CreatedBy] AS Discuss_PostedBy, d.[DateCreated] AS Discuss_PostedOn
	, ROW_NUMBER() OVER(PARTITION BY d.DMSId ORDER BY d.[OrderOfEntry]) AS Discuss_OrderOfEntry
	From @t [t] 
	INNER JOIN [tblDMSDisclosure] [disclosure] WITH (NOLOCK) ON [disclosure].[DMSId] = [t].[DMSId]
	Inner Join [tblDMSDiscussion] d WITH (NOLOCK) ON d.DMSId = [t].[DMSId] 
	Left Join tblDMSInventor i WITH (NOLOCK) ON i.DMSId = [t].[DMSId] 
	Where @PrintDiscussions<>0 AND (d.[isPrivate]=0 OR @IsAdmin=1 
	OR (@IsUserReviewerInDMS=1 AND ((Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND r.EntityType=1 AND r.EntityId=disclosure.ClientID)) OR(Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND r.EntityType=3 AND r.EntityId=disclosure.OwnerID)) AND (Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND @EntityFilterType=r.EntityType AND r.ReviewerId=@ReviewerId))))
	OR (@IsUserInventorInDMS=1 AND i.InventorID = 1 AND i.InventorID=@ReviewerId)
	OR @IsUserDMSModify=1)
	 AND @ElementOutput<>1
	) AS Discussion

	LEFT JOIN(

	--Discussion Replies
	Select dr.[DiscussId] AS Reply_DiscussId, dr.[ReplyMsg] AS Reply_msg
	, dr.[CreatedBy] AS Reply_PostedBy, dr.[DateCreated] AS Reply_PostedOn
	, ROW_NUMBER() OVER(PARTITION BY dr.[DiscussId] ORDER BY dr.[OrderOfEntry]) AS Reply_OrderOfEntry
	From @t [t] 
	INNER JOIN [tblDMSDisclosure] [disclosure] WITH (NOLOCK) ON [disclosure].[DMSId] = [t].[DMSId]
	Inner Join [dbo].[tblDMSDiscussion] d WITH (NOLOCK) ON d.DMSId = [t].[DMSId] 
	Left Join [dbo].[tblDMSDiscussionReply] dr WITH (NOLOCK) ON d.[DiscussId] = dr.[DiscussId] 
	Left Join tblDMSInventor i WITH (NOLOCK) ON i.DMSId = [t].[DMSId] 

	Where @PrintDiscussions<>0 AND (d.[isPrivate]=0 OR @IsAdmin=1 
	OR (@IsUserReviewerInDMS=1 AND ((Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND r.EntityType=1 AND r.EntityId=disclosure.ClientID)) OR(Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND r.EntityType=3 AND r.EntityId=disclosure.OwnerID)) AND (Exists(SELECT 1 From tblDMSEntityReviewer r WITH (NOLOCK) where r.ReviewerType = 6 AND @EntityFilterType=r.EntityType AND r.ReviewerId=@ReviewerId))))
	OR (@IsUserInventorInDMS=1 AND i.InventorID = 1 AND i.InventorID=@ReviewerId)
	OR @IsUserDMSModify=1)
	 AND @ElementOutput<>1
	) AS Reply
	ON Reply.Reply_DiscussId = Discussion.Discuss_DiscussId
	) AS DesCtry

	ON 1=0
	) AS SubTable
	ON MainTable.[DMSId] = SubTable.DATA_DMSID
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                             PROCEDURE [dbo].[procWebPatInventionPrintScreen]
	(	@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @PrintInventors bit = 1
		, @PrintAbstract bit = 1
		, @PrintImage bit = 1
		, @PrintPriorities bit = 1
		, @PrintImageDetail bit = 0
		, @PrintCountryApplications bit = 1
		, @PrintRelatedMatter bit = 0
		, @PrintKeywords bit = 1
		, @PrintGenDocs bit = 1
		, @PrintRelatedDisclosures bit = 0
		, @PrintCustomFields bit = 0
		, @PrintRelatedInventions bit = 0
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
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

	DECLARE @FamilyNumberOn AS bit
	IF EXISTS(SELECT 1 FROM [tblPubOptions] [o] WITH (NOLOCK)
			WHERE ([o].[OptionKey] = 'PMS') 
				AND ([o].[OptionSubKey] = 'IsFamilyNumberOn') 
				AND  ([o].[OptionValue] = 'YES'))
		SET @FamilyNumberOn = 1
	ELSE
		SET @FamilyNumberOn = 0
	
	DECLARE @t TABLE (
		[InvId] [int] NOT NULL PRIMARY KEY,
		[CaseNumber] [varchar](max) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[FamilyLink] [varchar](max) COLLATE SQL_Latin1_General_CP1_CI_AS NULL )

	INSERT INTO @t([InvId], [CaseNumber], [FamilyLink])
	SELECT DISTINCT [i].[InvId], [i].[CaseNumber]
		, CASE @FamilyNumberOn 
			WHEN 0 THEN '|' + CAST([i].[InvID] AS varchar(25)) + '|'
			ELSE
				CASE COALESCE ([i].[FamilyNumber], '') 
					WHEN '' THEN '|' + CAST([i].[InvID] AS varchar(25)) + '|' 
					ELSE [i].[FamilyNumber] END 
			END AS FamilyLink
	FROM [tblPatInvention] [i] WITH (NOLOCK)
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[InvId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY Inv_CaseNumber) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY Inv_CaseNumber ORDER BY 
				MainTable.Inv_CaseNumber
				, Abs_InvID desc, Pri_InvID desc, Case When @FamilyNumberOn=1 Then CA_FamilyLink Else CAST(Ca_InvID AS varchar(25)) End desc, Disc_InvID desc, RelInv_InvId desc, RelMat_InvID desc, Gen_InvID desc, Cf_InvId desc, Img_LinkId desc
				, Abs_OrderOfEntry, Pri_OrderOfEntry, CA_OrderOfEntry, RelInv_OrderOfEntry, Disc_OrderOfEntry, RelMat_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	-- 0 Invention - tblPatInvention
	SELECT  [t].[FamilyLink] AS Inv_FamilyLink
		, [i].[InvId] AS Inv_InvID, [i].[CaseNumber] AS Inv_CaseNumber
		, [i].[FamilyNumber] AS Inv_FamilyNumber, [i].[InvTitle] AS Inv_InvTitle
		, [a1].Attorney AS Inv_Attorney1,[a2].Attorney AS Inv_Attorney2,[a3].Attorney AS Inv_Attorney3,[a4].Attorney AS Inv_Attorney4,[a5].Attorney AS Inv_Attorney5
		, [Inv_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, [Inv_OwnerNames] = 
						   LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [c].[Client] AS Inv_Client, [c].[ClientName] AS Inv_ClientName, [i].[ClientRef] AS Inv_ClientRef
		, [i].[DisclosureStatus] AS Inv_DisclosureStatus, [i].[DisclosureDate] AS Inv_DisclosureDate
		, [i].[InvMatterNumber] AS Inv_InvMatterNumber
		, CASE	WHEN @PrintRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL 
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([i].[Remarks],''), 32767),ISNULL([i].[Remarks],'')) 
		  END AS [Inv_Remarks]
		, [i].[RespOffice] AS Inv_RespOffice
		, [i].[CreatedBy] AS Inv_CreateBy, [i].[UpdatedBy] AS Inv_UpdatedBy, [i].[DateCreated] AS Inv_DateCreated, [i].[LastUpdate] AS Inv_LastUpdate
		, [xa].[isLimitedUser]  AS Inv_isLimitedUser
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
		,[c].ClientID as Inv_ClientId
		,null as Inv_OwnerId
		, [Inv_DefaultImage] = CASE When exists(SELECT [fd].DataKeyValue FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='InvId' AND fd.DataKeyValue=i.InvId AND [doc].IsDefault=1) THEN 
		(SELECT TOP 1 [fl].DocFileName FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='InvId' AND fd.DataKeyValue=i.InvId AND [doc].IsDefault=1) Else null END
		,[DefaultDriveItemId] = CASE When exists(SELECT [fd].DataKeyValue FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='InvId' AND fd.DataKeyValue=i.InvId AND [doc].IsDefault=1) THEN 
		(SELECT TOP 1 [fl].DriveItemId FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='InvId' AND fd.DataKeyValue=i.InvId AND [doc].IsDefault=1) Else null END
		,[DefaultFileName] = CASE When exists(SELECT [fd].DataKeyValue FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='InvId' AND fd.DataKeyValue=i.InvId AND [doc].IsDefault=1) THEN 
		(SELECT TOP 1 [fl].UserFileName FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='InvId' AND fd.DataKeyValue=i.InvId AND [doc].IsDefault=1) Else null END


		, [Inv_Abstracts] = CASE WHEN @PrintAbstract <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(abst.Abs_Language,'')
								+@FieldDelimiter+' '+ISNULL(abst.Abs_Abstract,'') 
								)
								FROM ( 
								Select a.Invid AS Abs_InvID,a.[Language] AS Abs_Language,a.Abstract AS Abs_Abstract 
								From @t [t]
								inner Join tblPatAbstract a WITH (NOLOCK) ON [a].[InvId] = [t].[InvId]
								) AS abst
								WHERE abst.Abs_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Priorities] = CASE WHEN @PrintPriorities <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(pri.Pri_Country,'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_CountryName,'')
								+@FieldDelimiter+' '+ ISNULL(pri.Pri_AppNumber,'') 
								+@FieldDelimiter+' '+ISNULL(FORMAT(pri.Pri_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT [i].[InvId] AS Pri_InvID, [i].[CaseType] AS Pri_CaseType, [i].[AppNumber] AS Pri_AppNumber, [i].[FilDate] AS Pri_FilDate
								, [i].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName
								FROM @t [t]
								INNER JOIN [tblPatPriority] [i] WITH (NOLOCK) ON [i].[InvId] = [t].[InvId]
  								LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [i].[Country] = [c].[Country]
								) AS pri
								WHERE pri.Pri_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_CountryApplications] = CASE WHEN @PrintCountryApplications <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(capp.CA_CaseNumber,'')
								+@FieldDelimiter+' '+ISNULL(capp.CA_Country,'')
								+@FieldDelimiter+' '+ ISNULL(capp.CA_SubCase,'') 
								+@FieldDelimiter+' '+ ISNULL(capp.CA_CaseType,'') 
								+@FieldDelimiter+' '+ ISNULL(capp.CA_ApplicationStatus,'') 
								+@FieldDelimiter+' '+ ISNULL(capp.CA_AppNumber,'') 
								+@FieldDelimiter+' '+ISNULL(FORMAT(capp.CA_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(capp.CA_PatNumber,'') 
								+@FieldDelimiter+' '+ISNULL(FORMAT(capp.CA_IssDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT 
								CA_FamilyLink = Case @FamilyNumberOn 
								when 1 THEN CASE COALESCE ([i].[FamilyNumber], '') 
								WHEN '' THEN '|' + CAST([i].[InvID] AS varchar(25)) + '|' 
								ELSE [i].[FamilyNumber]
								end
								else '|' + CAST([ca].[InvID] AS varchar(25)) + '|'  end
								, [ca].[InvId] AS CA_InvID, [ca].[CaseNumber] AS CA_CaseNumber, [ca].[Country] AS CA_Country, [ca].[SubCase] AS CA_SubCase
								, [ca].[CaseType] AS CA_CaseType, [ca].[ApplicationStatus] AS CA_ApplicationStatus, [ca].[AppNumber] AS CA_AppNumber, [ca].[FilDate] AS CA_FilDate
								, [ca].[PatNumber] AS CA_PatNumber, [ca].[IssDate] AS CA_IssDate,[ca].AppId AS CA_AppID
								FROM [tblPatCountryApplication] [ca] WITH (NOLOCK)
								INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
								INNER JOIN @t [t] ON 
								CASE @FamilyNumberOn WHEN 1 THEN 
								(CASE COALESCE ([i].[FamilyNumber], '') 
								WHEN '' THEN '|' + CAST([i].[InvID] AS varchar(25)) + '|' 
								ELSE [i].[FamilyNumber] END)
								ELSE CAST([ca].[InvID] AS varchar(25)) END 
								= 
								CASE @FamilyNumberOn WHEN 1 THEN [t].[FamilyLink] ELSE CAST([t].[InvID] AS varchar(25)) END
								) AS capp
								WHERE capp.CA_InvID = i.[InvId]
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
		, [Inv_Disclosures] = CASE WHEN @PrintRelatedDisclosures <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(disc.Disc_DisclosureNumber,'')
								+@FieldDelimiter+' '+ISNULL(disc.Disc_DisclosureStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(disc.Disc_DisclosureDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(disc.Disc_Client,'') 
								+@FieldDelimiter+' '+ ISNULL(disc.Disc_Recommendation,'') 
								+@FieldDelimiter+' '+ ISNULL(disc.Disc_DisclosureTitle,'') 
								)
								FROM ( 
								Select t1.InvId AS Disc_InvID, t2.DisclosureNumber AS Disc_DisclosureNumber, t2.DisclosureStatus AS Disc_DisclosureStatus, t2.DisclosureDate AS Disc_DisclosureDate
								, c.Client AS Disc_Client, t2.Recommendation AS Disc_Recommendation, t2.DisclosureTitle AS Disc_DisclosureTitle, OrderOfEntry AS Disc_OrderOfEntry
								From @t [t] 
								INNER JOIN tblPatInventionRelatedDisclosure t1 WITH (NOLOCK) ON t1.InvId = [t].InvId
								INNER JOIN tblDMSDisclosure t2 WITH (NOLOCK) ON t1.DMSId = t2.DMSId     
								LEFT JOIN tblClient [c] WITH (NOLOCK) ON c.ClientID=t2.ClientID 
								) AS disc
								WHERE disc.Disc_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')
								+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].[InvId] As Gen_InvID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]  
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[InvId]  
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'InvId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'P')
								Union
								Select [t].[InvId] As Gen_InvID, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[InvId] And (logMain.DataKey = 'InvId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'P') 
								Union
								Select [t].[InvId] As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[InvId] And (logMain.DataKey = 'InvId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'P') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes') 
								) AS gd 
								WHERE [gd].Gen_InvID = i.[InvId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(rm.RelMat_CaseNumberSubCase,'')
								+@FieldDelimiter+' '+ISNULL(rm.RelMat_MatterType,'')
								+@FieldDelimiter+' '+ ISNULL(rm.RelMat_MatterTitle,'')  
								)
								FROM ( 
								SELECT CASE [m].[SubCase] 
								WHEN '' THEN [m].[CaseNumber] 
								ELSE [m].[CaseNumber] + '/' + [m].[SubCase] END AS [RelMat_CaseNumberSubCase]
								, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle
								, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID, [t].InvId AS RelMat_InvID
								, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
								FROM @t [t]
								INNER JOIN [tblGMMatterPatent] [mp] WITH (NOLOCK) ON [t].[CaseNumber] = [mp].[CaseNumber] and mp.AppID is null
								INNER JOIN [tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
								) AS rm
								WHERE rm.RelMat_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_RelatedInventions] = CASE WHEN @PrintRelatedInventions <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(ri.RelInv_CaseNumber,'')
								+@FieldDelimiter+' '+ISNULL(ri.RelInv_InvTitle,'')
								+@FieldDelimiter+' '+ ISNULL(ri.RelInv_DisclosureStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ri.RelInv_DisclosureDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT t.InvId AS RelInv_InvId, rinv.InvId AS RelInv_RelInvId
								, rinv.CaseNumber AS RelInv_CaseNumber, rinv.InvTitle AS RelInv_InvTitle
								, rinv.DisclosureStatus AS RelInv_DisclosureStatus, rinv.DisclosureDate AS RelInv_DisclosureDate
								, ROW_NUMBER() OVER(PARTITION BY [t].InvId ORDER BY rinv.CaseNumber) AS RelInv_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblPatInventionRelatedInvention] [ri] WITH (NOLOCK) ON [t].[InvId] = [ri].[InvId]
								INNER JOIN [tblPatInvention] [rinv] WITH (NOLOCK) ON [ri].[RelatedInvId] = [rinv].[InvId]
								) AS ri
								WHERE ri.RelInv_InvId = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_CustomFieldsLabel] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([ColumnLabel],''))
								FROM [dbo].[tblSysCustomFieldSetting] [i] WITH (NOLOCK) 
								WHERE TableName = 'tblPatInvention' AND [Visible] = 1
								Order by OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_CustomFields] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + 
								CASE WHEN Cf_DataType = 'String' THEN ISNULL([cfs].[Cf_ColumnValue],'')
									WHEN Cf_DataType = 'Date' THEN ISNULL(FORMAT(convert(datetime2, [cfs].[Cf_ColumnValue]),@SettingDateFormat,@SettingLanguageCode),'')
									WHEN Cf_DataType = 'Boolean' THEN IIF(ISNULL(convert(bit ,[cfs].[Cf_ColumnValue]),'') <> 0, 'Yes','No')
									END
								)
								FROM ( 
								SELECT unpvt.InvId AS Cf_InvId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
								, ROW_NUMBER() OVER(PARTITION BY [unpvt].[InvId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
								[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
								INNER JOIN
								(SELECT InvId, [ColumnName], [ColumnValue]  
								FROM   
								(SELECT InvId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2
								, convert(varchar(max), CustomField3) as CustomField3, convert(varchar(max), CustomField4) as CustomField4
								, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
								,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8
								,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10
								FROM tblPatInvention WITH (NOLOCK) WHERE InvId in (SELECT InvId FROM @t)) p  
								UNPIVOT  
								([ColumnValue] FOR [ColumnName] IN   
								(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6,
								CustomField7, CustomField8, CustomField9,  CustomField10)  
								)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatInvention' AND Visible = 1 AND @PrintCustomFields = 1
								) AS cfs
								WHERE cfs.[Cf_InvId] = [i].[InvId]
								Order by cfs.Cf_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvId] = [t].[InvId]
	LEFT JOIN [tblClient] [c] WITH (NOLOCK) ON [i].[ClientID] = [c].[ClientID]
	LEFT JOIN [tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
	) AS MainTable

	LEFT JOIN
	(select DATA_InvID = CASE WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
						WHEN Pri_InvId IS NOT null THEN Pri_InvId
						WHEN CA_InvID IS NOT null THEN CA_InvID
						WHEN RelMat_InvID IS NOT null THEN RelMat_InvID
						WHEN RelInv_InvId IS NOT null THEN RelInv_InvId
						WHEN Disc_InvID IS NOT null THEN Disc_InvID
						WHEN Gen_InvID IS NOT null THEN Gen_InvID
						WHEN Abs_InvID IS NOT null THEN Abs_InvID
						WHEN Cf_InvId IS NOT null THEN Cf_InvId
					 END
	, * from


	-- 1 Image - tblPatImageInv
		--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = doc.DocName
		--, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
		--FROM @t [t]
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		--) AS Images
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as Img_OrderOfEntry, t.InvId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

		FULL OUTER JOIN

	-- 3 Priority Country - tblPatPriorityInv
	(SELECT [i].[InvId] AS Pri_InvID, [i].[CaseType] AS Pri_CaseType, [i].[AppNumber] AS Pri_AppNumber, [i].[FilDate] AS Pri_FilDate
		, [i].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName
		, ROW_NUMBER() OVER(PARTITION BY [i].[InvId] ORDER BY [i].[FilDate], [c].[CountryName], [i].[CaseType]) AS Pri_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPatPriority] [i] WITH (NOLOCK) ON [i].[InvId] = [t].[InvId]
  	LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [i].[Country] = [c].[Country]
	WHERE (@PrintPriorities <> 0) AND @ElementOutput<>1
	) AS PriorityCountry

		ON 1=0
		FULL OUTER JOIN

	-- 5 Ctry Application - tblPatCountryApplication
	(
		SELECT 
		CA_FamilyLink = [family].[FamilyLink]
			, [ca].[InvId] AS CA_InvID, [ca].[CaseNumber] AS CA_CaseNumber, [ca].[Country] AS CA_Country, [ca].[SubCase] AS CA_SubCase
			, [ca].[CaseType] AS CA_CaseType, [ca].[ApplicationStatus] AS CA_ApplicationStatus, [ca].[AppNumber] AS CA_AppNumber, [ca].[FilDate] AS CA_FilDate
			, [ca].[PatNumber] AS CA_PatNumber, [ca].[IssDate] AS CA_IssDate,[ca].AppId AS CA_AppID
		, ROW_NUMBER() OVER(PARTITION BY [family].[FamilyLink] ORDER BY [ca].[CaseNumber], [ca].[Country], [ca].[SubCase]) AS CA_OrderOfEntry
		FROM [tblPatCountryApplication] [ca] WITH (NOLOCK)
		INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		CROSS APPLY ( 
				VALUES(
					Case @FamilyNumberOn 
		when 1 THEN CASE COALESCE ([i].[FamilyNumber], '') 
					WHEN '' THEN '|' + CAST([i].[InvID] AS varchar(25)) + '|' 
					ELSE [i].[FamilyNumber]
				end
		else '|' + CAST([ca].[InvID] AS varchar(25)) + '|'  end
					)
						) AS family([FamilyLink])
		INNER JOIN @t [t] ON (@FamilyNumberOn=1 AND [family].[FamilyLink]=[t].[FamilyLink]) OR (@FamilyNumberOn<>1 AND [ca].[InvID]=[t].[InvID])
		--CASE @FamilyNumberOn WHEN 1 THEN 
		--	(CASE COALESCE ([i].[FamilyNumber], '') 
		--	WHEN '' THEN '|' + CAST([i].[InvID] AS varchar(25)) + '|' 
		--	ELSE [i].[FamilyNumber] END)
		--			ELSE CAST([ca].[InvID] AS varchar(25)) END 
		--= 
		--CASE @FamilyNumberOn WHEN 1 THEN [t].[FamilyLink] ELSE CAST([t].[InvID] AS varchar(25)) END
		WHERE (@PrintCountryApplications <> 0) AND @ElementOutput<>1
		) AS CountryApplication

		ON 1=0
		FULL OUTER JOIN

	-- 6 Related Matter		- tblGMMatterPatent	
	(SELECT CASE [m].[SubCase] 
			WHEN '' THEN [m].[CaseNumber] 
			ELSE [m].[CaseNumber] + '/' + [m].[SubCase] END AS [RelMat_CaseNumberSubCase]
		, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle
		, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID, [t].InvId AS RelMat_InvID
		, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
		, ROW_NUMBER() OVER(PARTITION BY [t].InvId ORDER BY [mp].[CaseNumber], [mp].[Country], [mp].[SubCase]) AS RelMat_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblGMMatterPatent] [mp] WITH (NOLOCK) ON [t].[CaseNumber] = [mp].[CaseNumber] and mp.AppID is null
	INNER JOIN [tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
	WHERE (@PrintRelatedMatter <> 0) AND @ElementOutput<>1
	) AS RelatedMatter

	ON 1=0
	FULL OUTER JOIN

	-- Related Invetnions
	(SELECT t.InvId AS RelInv_InvId, rinv.InvId AS RelInv_RelInvId
		, rinv.CaseNumber AS RelInv_CaseNumber, rinv.InvTitle AS RelInv_InvTitle
		, rinv.DisclosureStatus AS RelInv_DisclosureStatus, rinv.DisclosureDate AS RelInv_DisclosureDate
		, ROW_NUMBER() OVER(PARTITION BY [t].InvId ORDER BY rinv.CaseNumber) AS RelInv_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPatInventionRelatedInvention] [ri] WITH (NOLOCK) ON [t].[InvId] = [ri].[InvId]
	INNER JOIN [tblPatInvention] [rinv] WITH (NOLOCK) ON [ri].[RelatedInvId] = [rinv].[InvId]
	WHERE (@PrintRelatedInventions <> 0) AND @ElementOutput<>1
	) AS RelatedInventions

	ON 1=0
	FULL OUTER JOIN

    -- Related Disclosure	
    (Select t1.InvId AS Disc_InvID, t2.DisclosureNumber AS Disc_DisclosureNumber, t2.DisclosureStatus AS Disc_DisclosureStatus, t2.DisclosureDate AS Disc_DisclosureDate
	, c.Client AS Disc_Client, t2.Recommendation AS Disc_Recommendation, t2.DisclosureTitle AS Disc_DisclosureTitle--, OrderOfEntry AS Disc_OrderOfEntry
    , ROW_NUMBER() OVER(PARTITION BY [t].InvId ORDER BY OrderOfEntry) AS Disc_OrderOfEntry
	From @t [t] 
	INNER JOIN tblPatInventionRelatedDisclosure t1 WITH (NOLOCK) ON t1.InvId = [t].InvId
    INNER JOIN tblDMSDisclosure t2 WITH (NOLOCK) ON t1.DMSId = t2.DMSId     
	LEFT JOIN tblClient [c] WITH (NOLOCK) ON c.ClientID=t2.ClientID
    WHERE (@PrintRelatedDisclosures <> 0)    AND @ElementOutput<>1  
	) AS RelatedDisclosure

	ON 1=0
	FULL OUTER JOIN
	
	--8 GenDoc 
	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_InvID ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(Select [t].[InvId] As Gen_InvID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]  
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[InvId]  
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'InvId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].[InvId] As Gen_InvID, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[InvId] And (logMain.DataKey = 'InvId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].[InvId] As Gen_Id, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[InvId] And (logMain.DataKey = 'InvId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GenDoc
	) AS GenDocTable
	ON 1=0
	FULL OUTER JOIN

	
	--9 Abstract
   (Select a.Invid AS Abs_InvID,a.[Language] AS Abs_Language,a.Abstract AS Abs_Abstract 
   , ROW_NUMBER() OVER(PARTITION BY [t].InvId ORDER BY a.[Language]) AS Abs_OrderOfEntry
   From @t [t]
   inner Join tblPatAbstract a WITH (NOLOCK) ON [a].[InvId] = [t].[InvId]	
   WHERE (@PrintAbstract <> 0) AND @ElementOutput<>1
	) AS Abstract
	
	ON 1=0

	FULL OUTER JOIN


	--10 Custom Fields
	(SELECT unpvt.InvId AS Cf_InvId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
		, ROW_NUMBER() OVER(PARTITION BY [unpvt].[InvId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
		[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
		INNER JOIN
		(SELECT InvId, [ColumnName], [ColumnValue]  
		FROM   
		(SELECT InvId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2
		, convert(varchar(max), CustomField3) as CustomField3, convert(varchar(max), CustomField4) as CustomField4
		, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
		,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8
		,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10
		FROM [tblPatInvention] WITH (NOLOCK) WHERE InvId in (SELECT InvId FROM @t)) p  
		UNPIVOT  
			([ColumnValue] FOR [ColumnName] IN   
				(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6,
				CustomField7, CustomField8, CustomField9,  CustomField10)  
			)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatInvention' AND Visible = 1 AND @PrintCustomFields = 1 AND @ElementOutput<>1
		) AS CustomFields

		ON 1=0
	) AS SubTable
	ON MainTable.Inv_InvID = SubTable.DATA_InvID OR (@FamilyNumberOn=1 AND MainTable.Inv_FamilyNumber = SubTable.CA_FamilyLink)
	) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                PROCEDURE [dbo].[procWebPacClearancePrintScreen]
	(	@IDs varchar(max) = null
		, @PrintQuestionnaire varchar(max) = null
		, @PrintDiscussions bit = 0
		, @PrintKeywords bit = 0
		, @PrintImage bit = 0
		, @PrintImageDetail bit = 0
		, @PrintRemarks bit = 0
		, @PrintGenDocs bit = 0
		, @PrintStatusHistory bit = 0
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	DECLARE @t TABLE( [PacID] [int] NOT NULL PRIMARY KEY)

	INSERT INTO @t([PacID])
	SELECT DISTINCT [i].[PacID]
	FROM [dbo].[tblPacClearance] [i] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[PacID] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY Pac_CaseNumber) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY Pac_CaseNumber ORDER BY 
				MainTable.Pac_CaseNumber
				, Qst_PacId desc, Discuss_PacId desc, Discuss_OrderOfEntry, Reply_DiscussId, Gen_ID desc, [Sh_PacId] desc, [Img_LinkId] desc
				, Qst_GroupId, Qst_OrderOfEntry, Reply_OrderOfEntry, Gen_OrderOfEntry, Sh_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	SELECT t.[PacId] AS Pac_PacId
      ,c.[CaseNumber] AS Pac_CaseNumber
      ,c.[ClearanceStatus] AS Pac_ClearanceStatus
      ,c.[ClearanceStatusDate] AS Pac_ClearanceStatusDate
      ,c.[DateRequested] AS Pac_DateRequested
	  ,c.ClearanceTitle AS Pac_ClearanceTitle
      ,Pac_Requestors = LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL(reqst.Inventor,'')
								+@FieldDelimiter+' '+ISNULL(reqst.Initial,'') 
								+@FieldDelimiter+' '+ISNULL(FORMAT(reqst.InitialDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								Select a.[PacId], invt.Inventor, a.Initial, a.InitialDate
								From @t [t]
								inner Join [tblPacInventor] a WITH (NOLOCK) ON [a].[PacId] = [t].[PacId]
								LEFT JOIN [tblPatInventor] [invt] WITH (NOLOCK) ON a.InventorID = invt.InventorID
								) AS reqst
								WHERE reqst.[PacId] = t.[PacId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
      ,cl.[Client] AS Pac_Client
	  ,cl.[ClientName] AS Pac_ClientName
      ,a.[Attorney] AS Pac_Attorney
	  ,a.[AttorneyName] AS Pac_AttorneyName
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Remarks],''), 32767),c.[Remarks]) AS Pac_Remarks
      ,c.[CreatedBy] AS Pac_CreatedBy
      ,c.[UpdatedBy] AS Pac_UpdatedBy
      ,c.[DateCreated] AS Pac_DateCreated
      ,c.[LastUpdate] AS Pac_LastUpdate
	  , [Pac_Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [k].[Keyword] )
							FROM [tblPacKeyword] [k] WITH (NOLOCK)
							WHERE [k].[PacId] = [c].[PacId]
        					ORDER BY [k].[Keyword]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
	, [Pac_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[PacId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='E' AND fd.DataKey='PacId' AND fd.DataKeyValue=t.PacId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = c.[PacId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Pac_Questionnaire] = CASE WHEN @PrintQuestionnaire <> '|' AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + IIF(Qst_OrderOfEntry = 1, Qst_GroupName + ':', '')
								+ char(10) + ISNULL(qst.Qst_Question,'')
								+@FieldDelimiter+' '+IIf(qst.Qst_AnswerType <> 'DateTime', ISNULL(qst.Qst_Answer,''),
										ISNULL(FORMAT(PARSE(qst.Qst_Answer AS datetime(7)),@SettingDateFormat,@SettingLanguageCode),'')))
								FROM ( 
								SELECT [t].PacId AS Qst_PacId
								, [qg].GroupId AS Qst_GroupId
								, qgp.GroupName AS Qst_GroupName
								, qg.Question AS Qst_Question
								, qg.AnswerType AS Qst_AnswerType
								, q.Answer AS Qst_Answer
								, ROW_NUMBER() OVER(PARTITION BY [t].PacId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblPacQuestion] q WITH (NOLOCK) ON [q].PacId = [t].PacId AND Q.Answer IS NOT NULL
								INNER JOIN [tblPacQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
								INNER JOIN [tblPacQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
								) AS qst
								WHERE qst.Qst_PacId = c.PacId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Pac_Discussions] = CASE WHEN @PrintDiscussions <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([disc].[Discuss_Msg],'')+@FieldDelimiter+' '+ISNULL(disc.Discuss_PostedBy,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(disc.Discuss_PostedOn,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(disc.[Discuss_Replies],''))
								FROM ( 
								Select d.PacId AS Discuss_PacId, d.[DiscussId] AS Discuss_DiscussId, d.[DiscussionMsg] AS Discuss_Msg, d.[OrderOfEntry] AS Discuss_OrderOfEntry
								, d.[CreatedBy] AS Discuss_PostedBy, d.[DateCreated] AS Discuss_PostedOn
										,[Discuss_Replies] = LEFT(STUFF((SELECT ( '|'+' ' + ISNULL([reply].[Reply_msg],'')+@FieldDelimiter+' '+ISNULL(reply.Reply_PostedBy,'')
										+@FieldDelimiter+' '+ISNULL(FORMAT(reply.Reply_PostedOn,@SettingDateFormat,@SettingLanguageCode),''))
										FROM ( 
										Select dr.[DiscussId] AS Reply_DiscussId, dr.[ReplyMsg] AS Reply_msg, dr.[OrderOfEntry] AS Reply_OrderOfEntry
											, dr.[CreatedBy] AS Reply_PostedBy, dr.[DateCreated] AS Reply_PostedOn
										From [dbo].[tblPacDiscussionReply] dr WITH (NOLOCK)
										WHERE dr.DiscussId = d.DiscussId
										) AS reply
        										Order by reply.Reply_OrderOfEntry
        										FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
								From @t [t] 
								Inner Join [tblPacDiscussion] d WITH (NOLOCK) ON d.PacId = [t].[PacId] 
								Where @PrintDiscussions<>0
								) AS disc
								WHERE disc.Discuss_PacId = [c].[PacId]
        						Order by disc.Discuss_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Pac_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')
								+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].[PacID] As Gen_ID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]  
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[PacID]  
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'PacID')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'E')
								Union
								Select [t].[PacID] As Gen_ID, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[PacID] And (logMain.DataKey = 'PacID') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'E') 
								Union
								Select [t].[PacID] As Gen_ID, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[PacID] And (logMain.DataKey = 'PacID')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'E') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes') 
								) AS gd 
								WHERE [gd].Gen_ID = c.[PacID]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Pac_StatusHistory] = CASE WHEN @PrintStatusHistory <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(sh.[Sh_OldStatus],'')
								+@FieldDelimiter+' '+ISNULL(sh.[Sh_NewStatus],'')
								+@FieldDelimiter+' '+ISNULL(sh.[Sh_Remarks],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(sh.[Sh_DateChanged],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(sh.[Sh_CreatedBy],'') 
								)
								FROM ( 
								SELECT TOP 100 PERCENT 
								[csh].[PacId] AS [Sh_PacId]
								, [csh].OldStatus AS [Sh_OldStatus]
								, [csh].NewStatus AS [Sh_NewStatus]
								, [csh].Remarks AS [Sh_Remarks]
								, [csh].DateChanged AS [Sh_DateChanged]
								, [csh].CreatedBy AS [Sh_CreatedBy]
								, ROW_NUMBER() OVER(PARTITION BY [csh].[PacId] ORDER BY [csh].[LogID]) AS Sh_OrderOfEntry
								FROM @t [t] 
								INNER JOIN [dbo].[tblPacClearanceStatusHistory] [csh] WITH (NOLOCK) ON [csh].[PacId] = [t].[PacId] And OldStatus <> '' And OldStatus is not null
								) AS sh
								WHERE sh.[Sh_PacId] = c.[PacId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t t
	INNER JOIN [tblPacClearance] c WITH (NOLOCK) ON t.[PacID] = c.[PacID]
	LEFT JOIN tblClient cl WITH (NOLOCK) ON cl.[ClientID] = c.[ClientID]
	LEFT JOIN tblAttorney a WITH (NOLOCK) ON c.[AttorneyID] = a.[AttorneyID]
		) AS MainTable

	LEFT JOIN
	(select DATA_PacID = CASE WHEN Qst_PacId IS NOT null THEN Qst_PacId
								WHEN Discuss_PacId IS NOT null THEN Discuss_PacId
								WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
								WHEN Gen_ID IS NOT null THEN Gen_ID
								WHEN [Sh_PacId] IS NOT null THEN [Sh_PacId]
					 END
	, * from
	(-- Questionnaire
	SELECT [t].PacId AS Qst_PacId
		, [qg].GroupId AS Qst_GroupId
		, qgp.GroupName AS Qst_GroupName
		, qg.Question AS Qst_Question
		, qg.AnswerType AS Qst_AnswerType
		, q.Answer AS Qst_Answer
		, ROW_NUMBER() OVER(PARTITION BY [t].PacId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPacQuestion] q WITH (NOLOCK) ON [q].PacId = [t].PacId AND Q.Answer IS NOT NULL
	INNER JOIN [tblPacQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
	INNER JOIN [tblPacQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
	WHERE @PrintQuestionnaire <> '|'  AND @ElementOutput<>1
	) AS Questionnaire

	FULL OUTER JOIN(
	SELECT *
	, MAX(Reply_OrderOfEntry) OVER(PARTITION BY Reply_DiscussId) AS Reply_MaxOrderOfEntry
	FROM
	--Discussion
	(Select d.PacId AS Discuss_PacId, d.[DiscussId] AS Discuss_DiscussId, d.[DiscussionMsg] AS Discuss_Msg
	, d.[CreatedBy] AS Discuss_PostedBy, d.[DateCreated] AS Discuss_PostedOn
	, ROW_NUMBER() OVER(PARTITION BY d.PacId ORDER BY d.[OrderOfEntry]) AS Discuss_OrderOfEntry
	From @t [t] 
	Inner Join [tblPacDiscussion] d WITH (NOLOCK) ON d.PacId = [t].PacId 
	--Left Join tblDMSReviewer r WITH (NOLOCK) ON r.DMSId = [t].[DMSId] 
	--Left Join tblDMSInventor i WITH (NOLOCK) ON i.DMSId = [t].[DMSId] 
	Where @PrintDiscussions<>0 
	--AND (d.[isPrivate]=0 OR @IsAdmin=1 
	--OR (@IsUserReviewerInDMS=1 AND ((r.EntityType=1 AND r.EntityId=disclosure.ClientID) OR(r.EntityType=3 AND r.EntityId=disclosure.OwnerID)) AND (@EntityFilterType=r.EntityType AND r.ReviewerId=@ReviewerId))
	--OR (@IsUserInventorInDMS=1 AND i.InventorID = 1 AND i.InventorID=@ReviewerId)
	--OR @IsUserDMSModify=1)
	 AND @ElementOutput<>1
	) AS Discussion

	LEFT JOIN(

	--Discussion Replies
	Select dr.[DiscussId] AS Reply_DiscussId, dr.[ReplyMsg] AS Reply_msg
	, dr.[CreatedBy] AS Reply_PostedBy, dr.[DateCreated] AS Reply_PostedOn
	, ROW_NUMBER() OVER(PARTITION BY dr.[DiscussId] ORDER BY dr.[OrderOfEntry]) AS Reply_OrderOfEntry
	From @t [t] 
	Inner Join [dbo].[tblPacDiscussion] d WITH (NOLOCK) ON d.PacId = [t].PacId 
	Left Join [dbo].[tblPacDiscussionReply] dr WITH (NOLOCK) ON d.[DiscussId] = dr.[DiscussId] 
	--Left Join tblDMSReviewer r WITH (NOLOCK) ON r.DMSId = [t].[DMSId] 
	--Left Join tblDMSInventor i WITH (NOLOCK) ON i.DMSId = [t].[DMSId] 

	Where @PrintDiscussions<>0 
	--AND (d.[isPrivate]=0 OR @IsAdmin=1 
	--OR (@IsUserReviewerInDMS=1 AND ((r.EntityType=1 AND r.EntityId=disclosure.ClientID) OR(r.EntityType=3 AND r.EntityId=disclosure.OwnerID)) AND (@EntityFilterType=r.EntityType AND r.ReviewerId=@ReviewerId))
	--OR (@IsUserInventorInDMS=1 AND i.InventorID = 1 AND i.InventorID=@ReviewerId)
	--OR @IsUserDMSModify=1)
	 AND @ElementOutput<>1
	) AS Reply
	ON Reply.Reply_DiscussId = Discussion.Discuss_DiscussId
	) AS DesCtry

	ON 1=0
	FULL OUTER JOIN


	-- Images    
	--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.PacId order by fl.FileId) as RowNumber, t.PacId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='E' AND fd.DataKey='PacId' AND fd.DataKeyValue=t.PacId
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
	--	, ROW_NUMBER() over (partition by t.PacId order by fl.FileId) as RowNumber, t.PacId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='E' AND fd.DataKey='PacId' AND fd.DataKeyValue=t.PacId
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
		, ROW_NUMBER() over (partition by t.PacID order by fl.FileId) as Img_OrderOfEntry, t.PacID AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='E' AND fd.DataKey='PacID' AND fd.DataKeyValue=t.PacID
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

		ON 1=0
		FULL OUTER JOIN

	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_ID ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(--8 GenDoc  
	Select logDtl.DataKeyValue As Gen_ID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].PacID 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'PacID')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'E') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select logMain.DataKeyValue As Gen_ID, 'Quick Email'  As Gen_DocType, logMain.TemplateName  As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].PacID And (logMain.DataKey = 'PacID') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'E') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].PacID As Gen_ID, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].PacID And (logMain.DataKey = 'PacID')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'E') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GenDoc
	) AS GenDocTable
	ON 1=0
		FULL OUTER JOIN

	
	(-- Statue History  
	SELECT TOP 100 PERCENT 
		[csh].[PacId] AS [Sh_PacId]
		, [csh].OldStatus AS [Sh_OldStatus]
		, [csh].NewStatus AS [Sh_NewStatus]
		, [csh].Remarks AS [Sh_Remarks]
		, [csh].DateChanged AS [Sh_DateChanged]
		, [csh].CreatedBy AS [Sh_CreatedBy]
		, ROW_NUMBER() OVER(PARTITION BY [csh].[PacId] ORDER BY [csh].[LogID]) AS Sh_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblPacClearanceStatusHistory] [csh] WITH (NOLOCK) ON [csh].[PacId] = [t].[PacId] And OldStatus <> '' And OldStatus is not null
	WHERE (@PrintStatusHistory <> 0) AND @ElementOutput<>1 
	) AS StatusHistory

	ON 1=0
	) AS SubTable
	ON MainTable.Pac_PacId = SubTable.DATA_PacID
	) AS DataTable
GO
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER                            PROCEDURE [dbo].[procWebTmcClearancePrintScreen]
	(	@IDs varchar(max) = null
		, @PrintQuestionnaire varchar(max) = null
		, @PrintCountryInformaiton bit = 0
		, @PrintRequestedTerms bit = 0
		, @PrintKeywords bit = 0
		, @PrintImage bit = 0
		, @PrintImageDetail bit = 0
		, @PrintRelatedTrademarks bit = 0
		, @PrintList bit = 0
		, @PrintRemarks bit = 0
		, @PrintGenDocs bit = 0
		, @PrintStatusHistory bit = 0
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	DECLARE @t TABLE( [TmcID] [int] NOT NULL PRIMARY KEY)

	INSERT INTO @t([TmcID])
	SELECT DISTINCT [i].[TmcID]
	FROM [dbo].[tblTmcClearance] [i] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[TmcID] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY Tmc_CaseNumber) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY Tmc_CaseNumber ORDER BY 
				MainTable.Tmc_CaseNumber
				, Qst_TmcId desc, Rt_TmcId desc, List_TmcId desc, Gen_ID desc, [Sh_TmcId] desc, [Img_LinkId] desc
				, Qst_GroupId, Qst_OrderOfEntry, Rt_OrderOfEntry, List_OrderOfEntry, Gen_OrderOfEntry, Sh_OrderOfEntry, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(
	SELECT t.[TmcId] AS Tmc_TmcId
      ,c.[CaseNumber] AS Tmc_CaseNumber
      ,c.[ClearanceStatus] AS Tmc_ClearanceStatus
      ,c.[ClearanceStatusDate] AS Tmc_ClearanceStatusDate
      ,c.[DateRequested] AS Tmc_DateRequested
      ,c.[Requestor] AS Tmc_Requestor
      ,cl.[Client] AS Tmc_Client
	  ,cl.[ClientName] AS Tmc_ClientName
      ,a.[Attorney] AS Tmc_Attorney
	  ,a.[AttorneyName] AS Tmc_AttorneyName
      ,c.[MarkName] AS Tmc_MarkName
      ,IIF(@ElementOutput=1, left(ISNULL([c].[ProposedUse],''), 32767),c.[ProposedUse]) AS Tmc_ProposedUse
      ,IIF(@ElementOutput=1, left(ISNULL([c].[NAmerica],''), 32767),c.[NAmerica]) AS Tmc_NAmerica
      ,IIF(@ElementOutput=1, left(ISNULL([c].[CSAmerica],''), 32767),c.[CSAmerica]) AS Tmc_CSAmerica
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Europe],''), 32767),c.[Europe]) AS Tmc_Europe
      ,IIF(@ElementOutput=1, left(ISNULL([c].[MiddleEast],''), 32767),c.[MiddleEast]) AS Tmc_MiddleEast
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Africa],''), 32767),c.[Africa]) AS Tmc_Africa
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Asia],''), 32767),c.[Asia]) AS Tmc_Asia
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Oceana],''), 32767),c.[Oceana]) AS Tmc_Oceana
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Remarks],''), 32767),c.[Remarks]) AS Tmc_Remarks
      ,c.[CreatedBy] AS Tmc_CreatedBy
      ,c.[UpdatedBy] AS Tmc_UpdatedBy
      ,c.[DateCreated] AS Tmc_DateCreated
      ,c.[LastUpdate] AS Tmc_LastUpdate

	  , [Tmc_Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [k].[Keyword] )
							FROM [tblTmcKeyword] [k] WITH (NOLOCK)
							WHERE [k].[TmcId] = [c].[TmcId]
        					ORDER BY [k].[Keyword]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
	, [Tmc_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[TmcID] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='C' AND fd.DataKey='TmcID' AND fd.DataKeyValue=t.TmcID
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = c.[TmcID]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_Questionnaire] = CASE WHEN @PrintQuestionnaire <> '|' AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + IIF(Qst_OrderOfEntry = 1, Qst_GroupName + ':', '')
								+ char(10) + ISNULL(qst.Qst_Question,'')
								+@FieldDelimiter+' '+IIf(qst.Qst_AnswerType <> 'DateTime', ISNULL(qst.Qst_Answer,''),
										ISNULL(FORMAT(PARSE(qst.Qst_Answer AS datetime(7)),@SettingDateFormat,@SettingLanguageCode),'')))
								FROM ( 
								SELECT [t].TmcId AS Qst_TmcId
								, [qg].GroupId AS Qst_GroupId
								, qgp.GroupName AS Qst_GroupName
								, qg.Question AS Qst_Question
								, qg.AnswerType AS Qst_AnswerType
								, q.Answer AS Qst_Answer
								, ROW_NUMBER() OVER(PARTITION BY [t].TmcId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblTmcQuestion] q WITH (NOLOCK) ON [q].TmcId = [t].TmcId AND Q.Answer IS NOT NULL
								INNER JOIN [tblTmcQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
								INNER JOIN [tblTmcQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
								) AS qst
								WHERE qst.Qst_TmcId = c.TmcId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_RelatedTrademarks] = CASE WHEN @PrintRelatedTrademarks <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(rt.Rt_CaseNumber,'')
								+@FieldDelimiter+' '+ISNULL(rt.Rt_TrademarkStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(rt.Rt_TrademarkStatusDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_Client,'') 
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_TrademarkName,'') 
								)
								FROM ( 
								SELECT DISTINCT TOP 100 PERCENT [rt].TmcId AS Rt_TmcId
								, [tmk].[CaseNumber] AS Rt_CaseNumber
								, [tmk].[TrademarkStatus] AS Rt_TrademarkStatus
								, [tmk].[TrademarkStatusDate] AS Rt_TrademarkStatusDate
								, [c].[Client] AS Rt_Client
								, [tmk].[TrademarkName] AS Rt_TrademarkName
								, ROW_NUMBER() OVER(PARTITION BY [rt].TmcId ORDER BY [rt].OrderOfEntry) AS Rt_OrderOfEntry
								FROM @t [t] 
								INNER JOIN [dbo].[tblTmcRelatedTrademark] [rt] WITH (NOLOCK) ON [rt].[TmcId] = [t].[TmcId]
								INNER JOIN [dbo].[tblTmkTrademark] [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
								LEFT JOIN [dbo].[tblClient] [C] WITH (NOLOCK) ON [tmk].[ClientID] = [C].[ClientID]
								) AS rt
								WHERE rt.Rt_TmcId = c.[TmcId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_List] = CASE WHEN @PrintList <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(list.List_Item,'')
								+@FieldDelimiter+' '+ISNULL(list.List_ItemStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(list.List_StartDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(list.List_EndDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(list.List_Initial,'') 
								)
								FROM ( 
								SELECT [l].TmcId  AS List_TmcId
								, [l].ListItem AS List_Item
								, [l].ItemStatus AS List_ItemStatus
								, [l].StartDate AS List_StartDate
								, [l].EndDate AS List_EndDate
								, [l].Initial AS List_Initial
								, ROW_NUMBER() OVER(PARTITION BY [l].[TmcId] ORDER BY [l].[OrderOfEntry]) AS List_OrderOfEntry
								FROM @t [t]
								INNER JOIN [dbo].[tblTmcList] [l] WITH (NOLOCK) ON [l].[TmcId] = [t].[TmcId]
								) AS list
								WHERE list.List_TmcId = c.[TmcId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')
								+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].[TmcID] As Gen_ID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]  
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[TmcID]  
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'TmcID')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'C')
								Union
								Select [t].[TmcID] As Gen_ID, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[TmcID] And (logMain.DataKey = 'TmcID') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'C') 
								Union
								Select [t].[TmcID] As Gen_ID, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[TmcID] And (logMain.DataKey = 'TmcID')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'C') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes') 
								) AS gd 
								WHERE [gd].Gen_ID = c.[TmcID]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_StatusHistory] = CASE WHEN @PrintStatusHistory <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(sh.[Sh_OldStatus],'')
								+@FieldDelimiter+' '+ISNULL(sh.[Sh_NewStatus],'')
								+@FieldDelimiter+' '+ISNULL(sh.[Sh_Remarks],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(sh.[Sh_DateChanged],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(sh.[Sh_CreatedBy],'') 
								)
								FROM ( 
								SELECT TOP 100 PERCENT 
								[csh].[TmcId] AS [Sh_TmcId]
								, [csh].OldStatus AS [Sh_OldStatus]
								, [csh].NewStatus AS [Sh_NewStatus]
								, [csh].Remarks AS [Sh_Remarks]
								, [csh].DateChanged AS [Sh_DateChanged]
								, [csh].CreatedBy AS [Sh_CreatedBy]
								, ROW_NUMBER() OVER(PARTITION BY [csh].[TmcId] ORDER BY [csh].[LogID]) AS Sh_OrderOfEntry
								FROM @t [t] 
								INNER JOIN [dbo].[tblTmcClearanceStatusHistory] [csh] WITH (NOLOCK) ON [csh].[TmcId] = [t].[TmcId] And OldStatus <> '' And OldStatus is not null
								) AS sh
								WHERE sh.[Sh_TmcId] = c.[TmcId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t t
	INNER JOIN [tblTmcClearance] c WITH (NOLOCK) ON t.[TmcID] = c.[TmcID]
	LEFT JOIN tblClient cl WITH (NOLOCK) ON cl.[ClientID] = c.[ClientID]
	LEFT JOIN tblAttorney a WITH (NOLOCK) ON c.[AttorneyID] = a.[AttorneyID]
		) AS MainTable

	LEFT JOIN
	(select DATA_TmcID = CASE WHEN Qst_TmcId IS NOT null THEN Qst_TmcId
								WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
								WHEN Rt_TmcId IS NOT null THEN Rt_TmcId
								WHEN List_TmcId IS NOT null THEN List_TmcId
								WHEN Gen_ID IS NOT null THEN Gen_ID
								WHEN [Sh_TmcId] IS NOT null THEN [Sh_TmcId]
					 END
	, * from
	(-- Questionnaire
	SELECT [t].TmcId AS Qst_TmcId
		, [qg].GroupId AS Qst_GroupId
		, qgp.GroupName AS Qst_GroupName
		, qg.Question AS Qst_Question
		, qg.AnswerType AS Qst_AnswerType
		, q.Answer AS Qst_Answer
		, ROW_NUMBER() OVER(PARTITION BY [t].TmcId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmcQuestion] q WITH (NOLOCK) ON [q].TmcId = [t].TmcId AND Q.Answer IS NOT NULL
	INNER JOIN [tblTmcQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
	INNER JOIN [tblTmcQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
	WHERE @PrintQuestionnaire <> '|'  AND @ElementOutput<>1
	) AS Questionnaire
		FULL OUTER JOIN


	-- Images    
	--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.TmcID order by fl.FileId) as RowNumber, t.TmcID AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='C' AND fd.DataKey='TmcID' AND fd.DataKeyValue=t.TmcID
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
	--	, ROW_NUMBER() over (partition by t.TmcID order by fl.FileId) as RowNumber, t.TmcID AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='C' AND fd.DataKey='TmcID' AND fd.DataKeyValue=t.TmcID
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
		, ROW_NUMBER() over (partition by t.TmcID order by fl.FileId) as Img_OrderOfEntry, t.TmcID AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='C' AND fd.DataKey='TmcID' AND fd.DataKeyValue=t.TmcID
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images
		ON 1=0
		FULL OUTER JOIN

	(-- Related Trademarks  
	SELECT DISTINCT TOP 100 PERCENT [rt].TmcId AS Rt_TmcId
	, [tmk].[CaseNumber] AS Rt_CaseNumber
	, [tmk].[TrademarkStatus] AS Rt_TrademarkStatus
	, [tmk].[TrademarkStatusDate] AS Rt_TrademarkStatusDate
	, [c].[Client] AS Rt_Client
	, [tmk].[TrademarkName] AS Rt_TrademarkName
	, ROW_NUMBER() OVER(PARTITION BY [rt].TmcId ORDER BY [rt].OrderOfEntry) AS Rt_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblTmcRelatedTrademark] [rt] WITH (NOLOCK) ON [rt].[TmcId] = [t].[TmcId]
	INNER JOIN [dbo].[tblTmkTrademark] [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
	LEFT JOIN [dbo].[tblClient] [C] WITH (NOLOCK) ON [tmk].[ClientID] = [C].[ClientID]
	WHERE (@PrintRelatedTrademarks <> 0) AND @ElementOutput<>1
	) AS RelatedTrademarks
	ON 1=0
		FULL OUTER JOIN

		(-- List    
	SELECT [l].TmcId  AS List_TmcId
		, [l].ListItem AS List_Item
		, [l].ItemStatus AS List_ItemStatus
		, [l].StartDate AS List_StartDate
		, [l].EndDate AS List_EndDate
		, [l].Initial AS List_Initial
		, ROW_NUMBER() OVER(PARTITION BY [l].[TmcId] ORDER BY [l].[OrderOfEntry]) AS List_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblTmcList] [l] WITH (NOLOCK) ON [l].[TmcId] = [t].[TmcId]
	WHERE (@PrintList <> 0) AND @ElementOutput<>1
	) AS List
	ON 1=0
		FULL OUTER JOIN

	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_ID ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(--8 GenDoc  
	Select logDtl.DataKeyValue As Gen_ID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].TmcID 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'TmcID')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'Q') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select logMain.DataKeyValue As Gen_ID, 'Quick Email'  As Gen_DocType, logMain.TemplateName  As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].TmcID And (logMain.DataKey = 'TmcID') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'Q') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].TmcID As Gen_ID, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].TmcID And (logMain.DataKey = 'TmcID')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'Q') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GenDoc
	) AS GenDocTable
	ON 1=0
		FULL OUTER JOIN

	
	(-- Statue History  
	SELECT TOP 100 PERCENT 
		[csh].[TmcId] AS [Sh_TmcId]
		, [csh].OldStatus AS [Sh_OldStatus]
		, [csh].NewStatus AS [Sh_NewStatus]
		, [csh].Remarks AS [Sh_Remarks]
		, [csh].DateChanged AS [Sh_DateChanged]
		, [csh].CreatedBy AS [Sh_CreatedBy]
		, ROW_NUMBER() OVER(PARTITION BY [csh].[TmcId] ORDER BY [csh].[LogID]) AS Sh_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblTmcClearanceStatusHistory] [csh] WITH (NOLOCK) ON [csh].[TmcId] = [t].[TmcId] And OldStatus <> '' And OldStatus is not null
	WHERE (@PrintStatusHistory <> 0) AND @ElementOutput<>1 
	) AS StatusHistory

	ON 1=0
	) AS SubTable
	ON MainTable.Tmc_TmcId = SubTable.DATA_TmcID
	) AS DataTable
GO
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
	, @PrintPatentScore bit = 0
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
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                                                               PROCEDURE [dbo].[procWebSysDueDateList]
	(	
	@SortOrder int = 1	-- 1 Due Date, 2 Attorney, 3 Division, 4 Calendar, 5 Attorney Email
	, @ReportFormat int = 0
	, @PrintActionDueRemarks bit = 0
	, @PrintDueDateRemarks bit = 0
	, @PrintRemarks bit = 0
	, @PrintGoods varchar(1) = '0' --0 Don't Print/1 Classes Only/2 Goods Only/3 Classes and Goods
	, @PrintImage bit = 0, @PrintImageDetail bit = 0	
	, @PrintPastReminders bit = 0
	, @PrintInventors bit = 0
	, @PrintShowCriteria bit = 0
	, @PrintShowCriteriaOnFirstPage bit = 0
	, @DeDocketInstructionOnly bit = 0
	, @PrintSystems nvarchar(20) = null
	, @LayoutFormat int = 0 --0 Comprehensive/ 1 Concise
	, @FromDate datetime = null, @ToDate datetime = null
	, @IndicatorOp nvarchar(3) = null
	, @CountryOp nvarchar(3) = null
	, @Area nvarchar(10) = null
	, @FilterAtty nvarchar(20) = null
	, @ActiveSwitch nvarchar(1) = null -- 1 Active, 0 Inactive, '2' All
	, @ApplicationStatusesOp nvarchar(3) = null
	, @ApplicationStatuses nvarchar(max) = null
	, @CaseTypesOp nvarchar(3) = null
	, @CaseTypes nvarchar(max) = null
	, @ActionTypeOp nvarchar(3) = null
	, @ActionType nvarchar(max) = null
	, @ActionTypes nvarchar(max) = null
	, @ActionDueOp nvarchar(3) = null
	, @ActionDue nvarchar(max) = null
	, @ActionDues nvarchar(max) = null
	, @DueIndicators nvarchar(max) = null
	, @ClientOp nvarchar(3) = null
	, @Client nvarchar(max) = null
	, @Clients nvarchar(max) = null
	, @ClientName nvarchar(max) = null
	, @ClientNames nvarchar(max) = null
	, @Countries nvarchar(max) = null
	, @CountryName nvarchar(max) = null
	, @CountryNames nvarchar(max) = null
	, @Attorney nvarchar(max) = null
	, @Attorneys nvarchar(max) = null
	, @AttorneyName nvarchar(max) = null
	, @AttorneyNames nvarchar(max) = null
	, @Agent nvarchar(max) = null
	, @Agents nvarchar(max) = null
	, @AgentName nvarchar(max) = null
	, @AgentNames nvarchar(max) = null
	, @Owner nvarchar(max) = null
	, @Owners nvarchar(max) = null
	, @OwnerName nvarchar(max) = null
	, @OwnerNames nvarchar(max) = null
	, @ClassesOp nvarchar(3) = null
	, @Classes nvarchar(max) = null
	, @Class nvarchar(max) = null
	, @RespOffice nvarchar(max) = null
	, @RespOffices nvarchar(max) = null
	, @CaseNumber nvarchar(50) = null
	, @CaseNumbers nvarchar(max) = null
	, @Keyword nvarchar(max) = null
	, @Keywords nvarchar(max) = null
	, @DelegatedActionsOnly bit = 0
	, @DelegatedUserGroups nvarchar(max) = null
	, @InstructedBy nvarchar(max) = null
	, @InstructedBys nvarchar(max) = null
	, @TrackOne nvarchar(1) = null -- 1 Yes, 0 No, '2' All
	, @AutoDocketedActions nvarchar(1) = null -- 1 Yes, 0 No, '2' All
	, @UserID nvarchar(max) = null
)
AS

Set NoCount ON
	
	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	Declare @RecordDelimiter varchar(max)
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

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
	Declare @RespOfficeT_IsOn bit
	Declare @RespOfficeG_IsOn bit
	--Declare @RespOfficeD_IsOn bit
	Declare @RespOfficeA_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	BEGIN
	SET @RespOfficeP_IsOn = 0
	SET @RespOfficeT_IsOn = 0
	SET @RespOfficeG_IsOn = 0
	--SET @RespOfficeD_IsOn = 0
	SET @RespOfficeA_IsOn = 0
	END
	ELSE
	BEGIN
	Select @RespOfficeP_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Patent'
	Select @RespOfficeT_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Trademark'
	Select @RespOfficeG_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='GeneralMatter'
	--Select @RespOfficeD_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='DMS'
	Select @RespOfficeA_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='AMS'
	END

    Declare @RespOfficeFilterP table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterT table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterG table (RespOffice varchar(10), RoleId varchar(450))
	--Declare @RespOfficeFilterD table (RespOffice varchar(10), RoleId varchar(450))
	Declare @RespOfficeFilterA table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeP_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterP Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent'
	End

	If @RespOfficeT_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterT Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark'
	End

	If @RespOfficeG_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterG Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter'
	End

	--If @RespOfficeD_IsOn = 1
	--Begin
	--Insert Into @RespOfficeFilterD Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='DMS'
	--End

	If @RespOfficeA_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterA Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='AMS'
	End

	Declare @IsLimitedUserP bit

	if @RespOfficeP_IsOn = 0
	set @IsLimitedUserP = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserP = 0

	Declare @IsLimitedUserT bit

	if @RespOfficeT_IsOn = 0
	set @IsLimitedUserT = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserT = 0

	Declare @IsLimitedUserG bit

	if @RespOfficeG_IsOn = 0
	set @IsLimitedUserG = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserG = 0

	Declare @IsLimitedUserA bit

	if @RespOfficeA_IsOn = 0
	set @IsLimitedUserA = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='AMS' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserA = 0

    -- for inventor entity filter
	declare @InventorsEntityTable table (Appid int primary key, DMSId int)
	if @EntityFilterType = 5
	begin
		insert into @InventorsEntityTable (AppId, DMSId)
		Select distinct AppId, DMSId FROM
		(Select t1.AppId, null AS DMSId
		From tblPatInventorApp t1 WITH (NOLOCK)
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select AppId, null AS DMSId
		From tblPatInventorInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select null AS AppId, t2.DMSId
		From tblDMSInventor t1 WITH (NOLOCK) Inner Join tblDMSDisclosure t2 WITH (NOLOCK) On t1.DMSId=t2.DMSId
		Where  t1.InventorID in (Select EntityId From @EntityFilter)) UnionInventorsEntityTable
	end

	-- for reviewer entity filter
    declare @ReviewersEntityTable table (DMSId int primary key)
    if @EntityFilterType = 6 
    begin

            --Get clientID/OwnerID from tblDMSEntityReviewer first
            --Link clientID/OwnerID to tblDMSDisclosure to get filtered DMSId
            --ClientID           
            insert into @ReviewersEntityTable(DMSId)
            Select dms.DMSId
            From tblDMSDisclosure dms WITH (NOLOCK)
            Left join @ReviewersEntityTable r ON dms.DMSId = r.DMSId
            Where r.DMSId IS NULL AND dms.ClientID IN (SELECT EntityId FROM tblDMSEntityReviewer WITH (NOLOCK)
                                                    WHERE EntityType = 1 AND ReviewerId IN (SELECT EntityId from @EntityFilter))
            --OwnerID            
            insert into @ReviewersEntityTable(DMSId)
            Select dms.DMSId
            From tblDMSDisclosure dms WITH (NOLOCK)
            Left join @ReviewersEntityTable r ON dms.DMSId = r.DMSId
            Where r.DMSId IS NULL AND dms.OwnerID IN (SELECT EntityId FROM tblDMSEntityReviewer  WITH (NOLOCK)
                                                    WHERE EntityType = 3 AND ReviewerId IN (SELECT EntityId from @EntityFilter))
    end

	DECLARE @PrintPatent bit
	DECLARE @PrintTrademark bit 
	DECLARE @PrintGM bit
	DECLARE @PrintOfficeAction bit
	DECLARE @PrintTmkLinksAction bit 
	DECLARE @PrintDMS bit 
	DECLARE @PrintAMS bit

	SET @PrintSystems = ',' + @PrintSystems + ','
	SET @PrintPatent = CASE WHEN @PrintSystems LIKE '%,P,%' THEN 1 ELSE 0 END
	SET @PrintTrademark = CASE WHEN @PrintSystems LIKE '%,T,%' THEN 1 ELSE 0 END
	SET @PrintGM = CASE WHEN @PrintSystems LIKE '%,G,%' THEN 1 ELSE 0 END
	SET @PrintOfficeAction = CASE WHEN @PrintSystems LIKE '%,L,%' THEN 1 ELSE 0 END
	SET @PrintTmkLinksAction = CASE WHEN @PrintSystems LIKE '%,M,%' THEN 1 ELSE 0 END
	SET @PrintDMS = CASE WHEN @PrintSystems LIKE '%,D,%' THEN 1 ELSE 0 END
	SET @PrintAMS = CASE WHEN @PrintSystems LIKE '%,A,%' THEN 1 ELSE 0 END

	DECLARE @AttorneyFilter1 bit
	DECLARE @AttorneyFilter2 bit
	DECLARE @AttorneyFilter3 bit 
	DECLARE @AttorneyFilter4 bit
	DECLARE @AttorneyFilter5 bit 
	DECLARE @AttorneyFilterR bit 
	DECLARE @AttorneyFilterD bit 

	SET @FilterAtty = ',' + @FilterAtty + ','
	SET @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%,A1,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%,A2,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%,A3,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%,A4,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%,A5,%' THEN 1 ELSE 0 END
	SET @AttorneyFilterR = CASE WHEN @FilterAtty LIKE '%,AR,%' THEN 1 ELSE 0 END
	SET @AttorneyFilterD = CASE WHEN @FilterAtty LIKE '%,AD,%' THEN 1 ELSE 0 END

	DECLARE @OwnerOnCtryApp AS bit
	SET @OwnerOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppOwner_On') ) = 'YES') THEN 1 ELSE 0 END
											
	DECLARE @ClientRefOnCtryApp AS bit
	SET @ClientRefOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppClientRef_On') ) = 'YES') THEN 1 ELSE 0 END

	SET @CaseTypesOp = ISNULL(@CaseTypesOp, 'eq')
	SET @ApplicationStatusesOp = ISNULL(@ApplicationStatusesOp, 'eq')
	SET @IndicatorOp = ISNULL(@IndicatorOp, 'eq')
	SET @CountryOp = ISNULL(@CountryOp, 'eq')
	SET @ActionTypeOp = ISNULL(@ActionTypeOp, 'eq')
	SET @ActionDueOp = ISNULL(@ActionDueOp, 'eq')
	SET @ClientOp = ISNULL(@ClientOp, 'eq')
	SET @ActiveSwitch = ISNULL(@ActiveSwitch, '2')
	SET @TrackOne = ISNULL(@TrackOne, '2')
	SET @AutoDocketedActions = ISNULL(@AutoDocketedActions, '2')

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

	DECLARE @tempAD TABLE (	[SysSrc] varchar(1),
							[DDId] [int] NOT NULL
							UNIQUE CLUSTERED ([SysSrc], [DDId]) )

	DECLARE @tempCase TABLE (	[SysSrc] varchar(1),
							[Id] [int] NOT NULL
							UNIQUE CLUSTERED ([SysSrc], [Id]) )

	-- Append Patent
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'P', [dd].[DDId]
	FROM [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	left join (select * from dbo.tblPatDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintPatent <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ad].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [ca].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ca].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2'
				OR (@AutoDocketedActions = '0' AND NOT (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1))
				OR (@AutoDocketedActions = '1' AND (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1) ))
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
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
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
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
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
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
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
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
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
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
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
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
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

-- Append Trademark
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'T', [dd].[DDId]
	FROM [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
	INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
	left join (select * from dbo.tblTmkDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintTrademark <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [ad].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [t].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [t].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [t].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [t].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%'))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%')))	
		AND (@Class IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class)))	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@TrackOne IS NULL OR @TrackOne = '2' )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [t].[TrademarkStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [t].[TrademarkStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [t].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [t].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [t].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [t].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)  
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeT_IsOn = 0 Or [t].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([t].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([t].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = t.TmkID)) )) Or
			(@EntityFilterType = 4 And (([t].Attorney1ID In (Select EntityId From @EntityFilter)) Or([t].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
          
	-- Append GM
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'G', [dd].[DDId]
	FROM [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
	INNER JOIN [dbo].[tblGMMatterStatus] [s] WITH (NOLOCK) ON [g].[MatterStatus] = [s].[MatterStatus]
	left join (select * from dbo.tblGMDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintGM <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
							INNER JOIN [dbo].[tblGMAreaCountry] [iac] WITH (NOLOCK) ON [imc].[Country] = [iac].[Country]
							INNER JOIN [dbo].[tblGMArea] [ga] WITH (NOLOCK) ON [iac].[AreaID] = [ga].[AreaID]
							WHERE [imc].[MatId] = [g].[MatId] AND [ga].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [g].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [g].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [g].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [g].[CaseNumber] + '|%')
		AND (@Keyword IS NULL)
		AND (@Keywords IS NULL)
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch = '2'
			OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
			OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
			OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [g].[MatterStatus] + '|%')
			OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [g].[MatterStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
			OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [g].[MatterType] + '|%')
			OR ( @CaseTypesOp = 'neq' AND ([g].[MatterType] IS NULL OR @CaseTypes NOT LIKE '%|' + [g].[MatterType] + '|%')) )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%')))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%')))
		AND (@Attorneys IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%')))
		AND (@AttorneyNames IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%')))
		AND (@Owners IS NULL)
		AND (@OwnerNames IS NULL)
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName)))
		AND (@Attorney IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[Attorney] LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND [atty].[Attorney] LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND [atty].[Attorney] LIKE @Attorney)))
		AND (@AttorneyName IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[AttorneyName] LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND [atty].[AttorneyName] LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND [atty].[AttorneyName] LIKE @AttorneyName)))
		AND (@Owner IS NULL)
		AND (@OwnerName IS NULL)
		AND (@PrintPastReminders <> 0
			OR (@PrintPastReminders = 0 
					AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
							OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeG_IsOn = 0 Or [g].[RespOffice] IN (Select RespOffice From @RespOfficeFilterG)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([g].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([g].AgentID In (Select EntityId From @EntityFilter))) 
            ))

	-- Append Patent Office
	DECLARE @PL TABLE(	[PLAppId] int, 
						[ActId] int,
						[ActionDue] nvarchar(100)
						UNIQUE CLUSTERED ([PLAppId], [ActId], [ActionDue]) 
						)

	INSERT INTO @PL
	SELECT DISTINCT [dd].[PLAppID], [dd].[ActId], [dd].[ActionDue]
	FROM (
Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where t1.SearchAction In(
                                             Select src.MapSearchAction  From dbo.tblPLMapActionDueSource AS src WITH (NOLOCK)
                                                   Inner Join dbo.tblPLMapActionDocument AS doc WITH (NOLOCK) ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
                                                Where Not Exists(Select 1 From tblPLMapActionDue md WITH (NOLOCK) Where md.MapSearchAction=src.MapSearchAction and md.MapCountry=src.MapCountry and md.IncludeUpdate=1)
                                                   And doc.DocumentDescription Not In(
                                             Select frDocType.DocDesc From  dbo.tblFRIFWDocType AS frDocType WITH (NOLOCK) 
                                                  Inner Join tblFRIFWActMap mhdr WITH (NOLOCK) on mhdr.DocTypeId=frDocType.DocTypeId
                                                 Where (frDocType.IsEnabled = 1) And mhdr.IsGenAction=1 And Exists(Select 1 From tblFRIFWActMapPat mdtl WITH (NOLOCK) Where mdtl.MapHdrId=mhdr.MapHdrId))
                                          )
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
) AS dd
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]					
	WHERE (@PrintOfficeAction <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [dd].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [dd].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [dd].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%')
		AND (@CaseNumber IS NULL OR [ca].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ca].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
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
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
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
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [dd].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [dd].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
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
										AND [atty].Attorney LIKE @Attorney)) )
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
										AND [atty].AttorneyName LIKE @AttorneyName)) )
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
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND (@DeDocketInstructionOnly = 0)
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

	
	-- Append Trademark Links Actions
	DECLARE @TL TABLE(	[TLTmkId] int, [ActId] int, [ActionDue] nvarchar(100)
						UNIQUE CLUSTERED ([TLTmkId], [ActId], [ActionDue]) 
						)

	INSERT INTO @TL	
	SELECT DISTINCT [dd].[TLTmkId], [dd].[ActId], [dd].[ActionDue]
	FROM (
			Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where t1.SearchAction In(
                                 Select src.MapSearchAction  From dbo.tblTLMapActionDueSource AS src WITH (NOLOCK)
                                 Inner Join dbo.tblTLMapActionDocument AS doc WITH (NOLOCK) ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
                                 Where Not Exists(Select 1 From tblTLMapActionDue md WITH (NOLOCK) Where md.MapSearchAction=src.MapSearchAction and md.MapCountry=src.MapCountry and md.IncludeUpdate=1))
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
	) AS dd
	INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
	INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
	WHERE (@PrintTmkLinksAction <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [t].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [t].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [dd].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [t].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [t].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [t].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [t].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%'))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%')))	
		AND (@Class IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class)))	
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [t].[TrademarkStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [t].[TrademarkStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [t].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [t].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [dd].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [dd].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [dd].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [dd].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND (@DeDocketInstructionOnly = 0)
		And (@RespOfficeT_IsOn = 0 Or [t].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([t].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([t].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = t.TmkID)) )) Or
			(@EntityFilterType = 4 And (([t].Attorney1ID In (Select EntityId From @EntityFilter)) Or([t].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
	
	--Append DMS Actions							
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'D', [dd].[DDId]
	FROM [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]	
	INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
	INNER JOIN [dbo].[tblDMSDisclosureStatus] [s] WITH (NOLOCK) ON [d].[DisclosureStatus] = [s].[DisclosureStatus]	
	WHERE (@PrintDMS <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@RespOffice IS NULL OR [d].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [d].[RespOffice] + '|%') 	
		AND (@CaseNumber IS NULL OR [d].[DisclosureNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [d].[DisclosureNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblDMSKeyword] [k] WITH (NOLOCK)
					WHERE [d].[DMSId] = [k].[DMSId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblDMSKeyword] [k] WITH (NOLOCK)
					WHERE [d].[DMSId] = [k].[DMSId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [AD].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@Agents IS NULL)
		AND (@AgentNames IS NULL)
		AND (@Agent IS NULL)
		AND (@AgentName IS NULL)
		AND (@Countries IS NULL )
		AND (@CountryName IS NULL )
		AND (@CountryNames IS NULL )
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										 AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										 AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND (@DeDocketInstructionOnly = 0)
		--And (@RespOfficeD_IsOn = 0 Or [d].[RespOffice] IN (Select RespOffice From @RespOfficeFilterD)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And (@EntityFilterType = 1 And ([d].ClientID In (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 3 And (@EntityFilterType = 1 And ([d].OwnerID In (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 4 And (@EntityFilterType = 1 And ([d].AttorneyID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[DMSId] = [d].[DMSId])) Or
			(@EntityFilterType = 6 And exists (select 1 from @ReviewersEntityTable [t2] where [t2].[DMSId] = [d].[DMSId])))) 
	
	--Append AMS Actions
	DECLARE @GraceEndDate as date = dbo.fnAddWorkingDays(NULL, 2)		--CPIInstructable
	
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'A', [dd].[DueID]
	FROM [dbo].[tblAMSDue] [dd] WITH (NOLOCK) 
	
	INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
	LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	----------
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]  	-- ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ams].[CPIAttorney] = [a].Attorney
	LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].Client
	LEFT JOIN [dbo].[tblAgent] [ag] WITH (NOLOCK) ON [ams].[CPIAgent] = [ag].Agent
	WHERE (@PrintAMS <> 0)
		AND  (	((dd.PaymentType LIKE 'ANN%' OR dd.PaymentType = 'WORKING') 
						 And (ISNULL(dd.IgnoreRecord, 0) = 0) AND (ISNULL(dd.CPIDeleteFlag, 0) = 0) 
						 And (ISNULL(ams.EndClientHandles, 0) = 0)) 
					OR
				((dd.PaymentType LIKE 'ANN%' OR dd.PaymentType = 'WORKING')
						 And (ISNULL(dd.IgnoreRecord, 0) = 0) AND (ISNULL(dd.CPIDeleteFlag, 0) = 0) 
						 And (ams.SendReminder = 1)) 	)
		AND  dbo.fnAMSIsInstructable(ams.Country, CPICaseType, CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1	 	--CPIInstructable										 
	
	--Do not display due date if instruction Pay(Y)/Abandoned(A)/not this year (P) already sent to CPI
		--AND  (  dbo.fnAMSIsInstructable(ams.Country, CPICaseType, CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1	 	--CPIInstructable										 
		--			AND
		--		( (ClientInstructionSentToCPI is null) or (ClientInstructionType ='H'))
		--	  )
    ---------------
		AND (@FromDate IS NULL OR [dd].[AnnuityDueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[AnnuityDueDate] <= @ToDate  )
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ams].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ams].[CPIClientCode] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ams].[CPIClientCode] + '|%') 
		AND (@CaseNumber IS NULL OR [ams].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ams].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = '='  AND @ApplicationStatuses LIKE '%|' + [ams].[CPIStatus] + '|%')
				OR ( @ApplicationStatusesOp = '<>' AND @ApplicationStatuses NOT LIKE '%|' + [ams].[CPIStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = '='  AND @CaseTypes LIKE '%|' + [ams].[CPICaseType] + '|%')
				OR ( @CaseTypesOp = '<>' AND @CaseTypes NOT LIKE '%|' + [ams].[CPICaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|AMS Annuity Due|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|AMS Annuity Due|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|AMS Annuity Due|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|AMS Annuity Due|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|Due Date|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|Due Date|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND @Clients LIKE '%|' + [ams].[CPIClient] + '|%')
				OR ( @ClientOp = 'neq' AND ([ams].[CPIClient] IS NULL OR @Clients NOT LIKE '%|' + [ams].[CPIClient] + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')
				OR ( @ClientOp = 'neq' AND ([cl].ClientName IS NULL OR @ClientNames NOT LIKE '%|' + [cl].ClientName + '|%')) )
		AND (@Agents IS NULL OR @Agents LIKE '%|' + [ams].CPIAgent + '|%')
		AND (@AgentNames IS NULL OR @AgentNames LIKE '%|' + [ag].AgentName + '|%')
		AND (@Agent IS NULL OR [ams].CPIAgent LIKE @Agent)
		AND (@AgentName IS NULL OR [ag].AgentName LIKE @AgentName)
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ams].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ams].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].[Country]
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].[Country]
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [ams].CPIAttorney + '|%')
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a].AttorneyName + '|%')
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Owners IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE @Owners LIKE '%|' + [o].[Owner] + '|%'
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND 'AMS Annuity Due' LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND 'AMS Annuity Due' NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND 'AMS Annuity Due' LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND 'AMS Annuity Due' NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND [ams].[CPIClient] LIKE @Client)
				OR ( @ClientOp = 'neq' AND ([ams].[CPIClient] IS NULL OR [ams].[CPIClient] NOT LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND [cl].ClientName LIKE @ClientName)
				OR ( @ClientOp = 'neq' AND ([cl].ClientName IS NULL OR [cl].ClientName NOT LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND [ams].CPIAttorney LIKE @Attorney)
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND [a].AttorneyName LIKE @AttorneyName)
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE [o].[Owner] LIKE @Owner
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE [o].[OwnerName] LIKE @OwnerName
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
	  AND (@DeDocketInstructionOnly = 0)
	  And (@RespOfficeA_IsOn = 0 Or [ams].[CPIClientCode] IN (Select RespOffice From @RespOfficeFilterA))
	  And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([cl].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ams].CPIAgent In (Select Agent From tblAgent WITH (NOLOCK) Where AgentID in (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([a].AttorneyID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))
	
	If @PrintImage <> 0 AND @PrintImageDetail<>0
	BEGIN
		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.AppId
		FROM @tempAD t
		INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'P'
		INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.TmkId
		FROM @tempAD t
		INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'T'
		INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.MatId
		FROM @tempAD t
		INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'G'
		INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.DMSId
		FROM @tempAD t
		INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'D'
		INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	END

	DECLARE @IsPatCtryAppTitle_ON AS bit
	SET @IsPatCtryAppTitle_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppTitle_ON') ) = 'YES') THEN 1 ELSE 0 END


	DECLARE @IsPatCtryAppInventor_ON AS bit
	SET @IsPatCtryAppInventor_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppInventor_ON') ) = 'YES') THEN 1 ELSE 0 END


		IF (@SortOrder = 2)
				select MAX(DATA_OrderOfEntry) OVER(PARTITION BY [Attorney], [SysSrc], [DDId]) AS DATA_MaxOrderOfEntry, *
				from
				(select ROW_NUMBER() OVER(PARTITION BY [DueDateMain].[Attorney], [SysSrc], [DDId] ORDER BY [DueDateMain].[Attorney] ASC, [DueDateMain].[DueDate]
						, [CaseNumber], [Country], [SubCase]
						, Img_LinkId desc, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
				from (
				SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'P') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, ca.TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)					   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767), ISNULL([ca].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767), ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767), ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, [ca].[RespOffice]	
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [ca].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=ca.AppId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM  @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'P'
			LEFT JOIN dbo.tblPatDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					WHERE ( 
								([i].[Attorney1ID] IS NULL OR [i].[Attorney1ID] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '') 
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ar].[Attorney] IS NOT NULL AND [ar].[Attorney] <> '') 
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )
				
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[Attorney] IS NOT NULL AND [ddatty].[Attorney] <> '') 
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a1].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a2].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a3].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		
			UNION
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'T') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767), dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767), dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767), dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, [t].[RespOffice]
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [t].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.TmkId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK)  ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'T'
			LEFT JOIN dbo.tblTmkDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					WHERE ( 
								([t].[Attorney1ID] IS NULL OR [t].[Attorney1ID] = '') 
							AND ([t].[Attorney2ID] IS NULL OR [t].[Attorney2ID] = '') 
							AND ([t].[Attorney3ID] IS NULL OR [t].[Attorney3ID] = '') 
							AND ([t].[Attorney4ID] IS NULL OR [t].[Attorney4ID] = '') 
							AND ([t].[Attorney5ID] IS NULL OR [t].[Attorney5ID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '')
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '')  
						)
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ar].[Attorney] IS NOT NULL AND [ar].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[Attorney] IS NOT NULL AND [ddatty].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a1].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a2].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a3].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId] 
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		
			
			UNION
			SELECT TOP 100 PERCENT
				[g].[MatId] 
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], dbo.fnGetGMMatterCountries([g].[MatId],0) AS [Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'G') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, dbo.fnGetGMMatterCountries([g].[MatId],1) AS [CountryName]
				, [g].[MatterStatus] AS [Status]
				, [g].[MatterTitle] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, '' AS [AppNumber], [g].[EffectiveOpenDate] AS [FilDate]
				, '' AS [PatNumber], [g].[TerminationEndDate] AS [IssDate]
				, '' as [Attorney1], '' as [Attorney2], '' as [Attorney3], '' as Attorney4, '' as Attorney5, dbo.fnGetGMMatterAttorneys([g].[MatId],0) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = g.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = g.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([g].[Remarks],''), 32767),ISNULL([g].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, ' Title: ' AS [Type]	--ISNULL([g].[MatterType],'') + ' Title: ' AS [Type]
				, ISNULL([ua].[Attorney],'') AS [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[CaseNumber] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, [g].[RespOffice]
				, [g].[ClientRef]
				, isnull([g].[MatterType],'') as [CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + isnull(' ' + [ad].[SubCase], '')
				,[g].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=g.MatId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD  [temp1]
			INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'G'
			LEFT JOIN dbo.tblGMDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
			LEFT JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], ISNULL([a].[Attorney],'') AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'G'
					INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [ad].[ActID] = [dd].[ActID] 
					INNER JOIN [dbo].[tblGMMatterAttorney] [ga] WITH (NOLOCK) ON [ga].[MatID] = [ad].[MatID] 
					Left Join tblAttorney a  WITH (NOLOCK) on ga.AttorneyID= a.AttorneyID
					WHERE 
					(@Attorneys IS NULL OR @Attorneys LIKE '%|' + [a].[Attorney] + '|%')
					AND (@AttorneyNames IS NULL OR @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%')
					AND (@Attorney IS NULL OR [a].[Attorney] LIKE @Attorney)
					AND (@AttorneyName IS NULL OR [a].[AttorneyName] LIKE @AttorneyName)

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a].[Attorney] AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'G'
					INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					Left Join tblAttorney a  WITH (NOLOCK) on ad.ResponsibleID= a.AttorneyID
					WHERE 
							([a].[AttorneyID] IS NOT NULL AND [a].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [a].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [a].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [a].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a].[Attorney] AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'G'
					INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					Left Join tblAttorney a  WITH (NOLOCK) on dd.AttorneyID= a.AttorneyID
					WHERE 
							([a].[AttorneyID] IS NOT NULL AND [a].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [a].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [a].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [a].[AttorneyName] LIKE @AttorneyName) )
				) [ua] ON [temp1].[DDId] = [ua].[DDId] 
			cross apply ( values(
				cast(case when @IsLimitedUserG=1 Then 1
				when [g].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [g].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]
			

			UNION -- Office Action
			SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator],'' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]	--[dd].[Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],''))
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]	
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, 'L' AS [SysSrc]	--[temp1].[SysSrc]
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END 
				, [ca].[RespOffice]
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
			Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
			INNER JOIN @PL [t1] ON [dd].[PLAppId] = [t1].[PLAppId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue] = [t1].[ActionDue]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], '' AS [Attorney] 
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					WHERE 
						( 
								([i].[Attorney1ID] IS NULL OR [i].[Attorney1ID] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a1].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a2].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a3].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a4].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a5].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [t1].[PLAppId] = [ua].[PLAppId] AND [t1].[ActId] = [ua].[ActId]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		


			UNION -- Tmk Links
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys]  
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767),dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767),dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767),dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, 'M' AS [SysSrc]				
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END
				, [t].[RespOffice]
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [t].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
			INNER JOIN @TL [t1] ON [dd].[TLTmkId] = [t1].[TLTmkId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue]=[t1].[ActionDue]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], '' AS [Attorney] 
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					WHERE 
						( 
								([ut].[Attorney1ID] IS NULL OR [ut].[Attorney1ID] = '') 
							AND ([ut].[Attorney2ID] IS NULL OR [ut].[Attorney2ID] = '') 
							AND ([ut].[Attorney3ID] IS NULL OR [ut].[Attorney3ID] = '')  
							AND ([ut].[Attorney4ID] IS NULL OR [ut].[Attorney4ID] = '') 
							AND ([ut].[Attorney5ID] IS NULL OR [ut].[Attorney5ID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a1].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [ut].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a2].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [ut].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a3].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [ut].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a4].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [ut].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a5].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [ut].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [t1].[TLTmkId] = [ua].[TLTmkId] AND [t1].[ActId] = [ua].[ActId]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		
			
			---- DMS START
			UNION
			SELECT TOP 100 PERCENT 
				[d].[DMSId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[DisclosureNumber] AS CaseNumber
				, '' AS Country, '' AS SubCase				 
				, CASE WHEN [ad].[ActionType] = [dd].[ActionDue] THEN '' ELSE [ad].[ActionType] END AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, [d].[DisclosureStatus] AS [Status]
				, [d].[DisclosureTitle] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, '' AS AppNumber, '' AS FilDate
				, '' AS PatNumber, '' AS IssDate				
				, [att].[Attorney] AS Attorney1, '' AS Attorney2, '' AS Attorney3, '' AS Attorney4, '' AS Attorney5		
				, [att].[Attorney] AS Attorneys				
				, 0 as TrackOne
				, Agent = ''
				, AgentName = ''
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''											   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblDMSInventor] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[DMSId] = [d].[DMSId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	 WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([d].[Remarks],''), 32767),ISNULL([d].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				,'' AS [ClassGoods]
				, 'Invention Disclosure: ' AS [Type]
				, isnull([ua].[Attorney],'') as [Attorney], [a].[AttorneyName]
				, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[DisclosureNumber]
				, [d].[RespOffice]
				, '' AS ClientRef
				, '' AS CaseType
				, [CaseNumbercountrySubCase] = [ad].[DisclosureNumber]
				, '' AS  [OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=d.DMSId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1] 
			INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'D'
			INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] , '' AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [d].[DMSId] = [ad].[DMSId] 
					WHERE ( 
								([d].[AttorneyID] IS NULL OR [d].[AttorneyID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '')  
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '')  
						)
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney], CASE WHEN @AttorneyFilterR = 0 THEN '' ELSE [ar].[EMail] END AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
                    LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ad].[ResponsibleID] IS NOT NULL AND [ad].[ResponsibleID] <> '')  
						AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
						AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney], CASE WHEN @AttorneyFilterR = 0 THEN '' ELSE [ddatty].[EMail] END AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
                    LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[AttorneyID] IS NOT NULL AND [ddatty].[AttorneyID] <> '')  
						AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
						AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a].[Attorney] AS [Attorney], CASE WHEN @AttorneyFilter1 = 0 THEN '' ELSE [a].[EMail] END AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [d].[DMSId] = [ad].[DMSId] 
					LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [d].[AttorneyID] = [a].[AttorneyID]
					WHERE 
							([a].[Attorney] IS NOT NULL AND [a].[Attorney] <> '')
						AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a].[Attorney] + '|%') )	
						AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId] 
			--cross apply ( values(
			--	cast(case when [d].[RespOffice] In (Select RespOffice From @RespOfficeFilterD where RoleId='Limited')  then 1 else 0 end as bit)
			--	) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [d].[ClientID] = [cl].[ClientID]		
			LEFT JOIN [dbo].[tblAttorney] [att] WITH (NOLOCK) ON [d].[AttorneyID] = [att].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a]  WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]
			
			UNION -- AMS Due Dates
			SELECT TOP 100 PERCENT 
				  [ams].[AnnID] AS [Id]
				, [dd].[DueID] AS [ActId], [dd].[DueID] AS [DDId]
				, [ams].[CaseNumber], [ams].[Country], [ams].[SubCase]
				, '' AS [ActionType2]
				, 'AMS Annuity Due' AS [ActionType], [dd].[AnnuityDueDate] AS [BaseDate]		--[dd].[PaymentType] AS [ActionType]
				, 'AMS Annuity Due' AS [ActionDue], [dd].[AnnuityDueDate] AS [DueDate], 'Due Date' AS [Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[CPIPaymentDate] AS [DateTaken], '' AS [Responsible]	--[dd].[PaymentType] AS [ActionDue]
				, null AS FinalDate
				, '#ffffff' AS IndicatorColor
				, [c].[CountryName]
				, [ams].[CPIStatus] AS [Status]		--[ca].[ApplicationStatus]
				, CASE WHEN [ca].[AppId] is null THEN [ams].[CPITitle]	
						WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				--[i].[Client], [cl].[ClientName]
				, [ams].[CPIClient] as [Client], [cl].[ClientName]
				, [ams].[CPIAppNo] AS [AppNumber], [ams].[CPIFilDate] AS [FilDate]
				, [ams].[CPIPatNo] AS [PatNumber], [ams].[CPIIssDate] AS [IssDate]
				--, [i].[Attorney1], [i].[Attorney2], [i].[Attorney3], dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, [ams].[CPIAttorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = ISNULL((select Agent from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, AgentName = ISNULL((select AgentName from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
										
										WHEN [ca].[AppId] is null THEN [ams].[CPIInventors]	
											WHEN @IsPatCtryAppInventor_ON <> 0 THEN
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[AppId] = [ca].[AppId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
											ELSE 
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[InvId] = [i].[InvId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
											  
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ams].[Remarks],''), 32767),ISNULL([ams].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'AMS: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], [a].[AttorneyName], ISNULL([a].[EMail],'') AS [EMail]
					--, CASE	WHEN [a].[EMail] >'' and [a].[StaffEmail] >'' THEN  
					--		ISNULL([a].[EMail],'') + '; ' + ISNULL([a].[StaffEmail],'')
					--	ELSE 
					--		ISNULL([a].[EMail],'') 
				 -- END
				 -- AS [EMail]
				 ---------------
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ams].[CaseNumber] + ',' + [ams].[Country] + CASE WHEN ISNULL([ams].[SubCase],'') = '' THEN '' ELSE ',' + [ams].[SubCase] END
				, [ams].[CPIClientCode]	AS [RespOffice]			--[ca].[RespOffice]
				, [ams].[ClientRef]
				, [ams].[CPICaseType] AS [CaseType]
				, [CaseNumbercountrySubCase] = [ams].[CaseNumber] + ' ' + [ams].[Country] + isnull(' ' + [ams].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = ''
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM  @tempAD [temp1]
			INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [dd].[DueID] = [temp1].[DDId] AND [temp1].[SysSrc] = 'A'
			INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND 
										[ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase]
			LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			--LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[Client] = [cl].[Client]
			--LEFT JOIN [dbo].[tblOwner] [o] WITH (NOLOCK) ON [ca].[AppOwner] = [o].[Owner]
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].[Client]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			--LEFT JOIN [dbo].[tblOwner] [o] WITH (NOLOCK) ON [ca].[AppOwner] = [o].[Owner]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ams].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]		--ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
			cross apply ( values(
				cast(case  when @IsLimitedUserA=1 Then 1
				when [ams].[CPIClientCode] In (Select RespOffice From @RespOfficeFilterA where RoleId='Limited')  then 1 else 0 end as bit)
				--cast(case when @isLimitedUserA <> 0 or @ROLimitedRolesA Like '%|' + [ams].[CPIClientCode] + '|%'  then 1 else 0 end as bit)	--[ca].[RespOffice]
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], '' AS [Attorney] 
					FROM [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK)  ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					WHERE (  
								([ams].[CPIAttorney] IS NULL OR [ams].[CPIAttorney] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], [ams].[CPIAttorney] AS [Attorney]
					FROM  [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)  
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [ams].[CPIAttorney] = [a1].[Attorney]
					WHERE 
						([ams].[CPIAttorney] IS NOT NULL AND [ams].[CPIAttorney] <> '')
						--todo: change to attorney code
						AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [ams].[CPIAttorney] + '|%') ) --@Attorneys LIKE '%|' + [ams].[CPIAttorney] + '|%'
						AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [ams].[CPIAttorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], [a2].[Attorney] AS [Attorney]
					FROM  [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)  
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId] 
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], [a3].[Attorney] AS [Attorney]
					FROM  [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)  
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId] 
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId] 
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]	
			) AS DueDateMain

			LEFT OUTER JOIN
		(

		SELECT DATA_ID = CASE WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
							 ELSE ''
					END,
				DATA_Sys = CASE WHEN [Img_SysSrc] IS NOT null THEN [Img_SysSrc]
							 ELSE ''
					END
					, * FROM
		(
		SELECT * FROM
		-- Patent Images
		--(SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'P'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'P'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		--(SELECT ImageTable.Img_SysSrc AS [Img_SysSrc], ImageTable.Img_LinkId AS [Img_LinkId] FROM
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		
		Union

		--Trademark Images
		--SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'T'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'T'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		
		Union
		--Matter Images
		--SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'G'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'G'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0

		Union

		-- DMS Images
		--SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'D'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'D'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		
		) AS ImagesSource
		) AS Images 
		) AS SubTable ON SubTable.DATA_Sys = DueDateMain.SysSrc AND SubTable.DATA_ID = DueDateMain.Id
		--ORDER BY [Attorney], [DueDate]
		) AS DataTable

		ELSE	

			-- 1 DueDates
			select MAX(DATA_OrderOfEntry) OVER(PARTITION BY [Attorney], [SysSrc], [DDId]) AS DATA_MaxOrderOfEntry, *
				from
			(select ROW_NUMBER() OVER(PARTITION BY [DueDateMain].[Sort], [SysSrc], [DDId] ORDER BY [DueDateMain].[Sort] ASC, [DueDateMain].[DueDate]
						, [CaseNumber], [Country], [SubCase]
						, Img_LinkId desc, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
			from (
			select *
			from (
			SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'P') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, ca.TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, ISNULL([ca].[RespOffice],'') AS RespOffice
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [ca].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=ca.AppId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDate] [dd]  WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'P'
			LEFT JOIN dbo.tblPatDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]

			UNION
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'T') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767), dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767), dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767), dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, ISNULL([t].[RespOffice],'') AS RespOffice
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [t].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.TmkId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'T'
			LEFT JOIN dbo.tblTmkDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			
			UNION
			SELECT TOP 100 PERCENT
				[g].[MatId] 
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], dbo.fnGetGMMatterCountries([g].[MatId],0) AS [Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'G') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, dbo.fnGetGMMatterCountries([g].[MatId],1) AS [CountryName]
				, [g].[MatterStatus] AS [Status]
				, [g].[MatterTitle] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, '' AS [AppNumber], [g].[EffectiveOpenDate] AS [FilDate]
				, '' AS [PatNumber], [g].[TerminationEndDate] AS [IssDate]
				, '' as [Attorney1], '' as [Attorney2], '' as [Attorney3], '' as Attorney4, '' as Attorney5, dbo.fnGetGMMatterAttorneys([g].[MatId],0) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = g.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = g.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([g].[Remarks],''), 32767),ISNULL([g].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, ISNULL([g].[MatterType],'') + ' Title: ' AS [Type]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ad].[CaseNumber] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, ISNULL([g].[RespOffice],'') AS RespOffice
				, [g].[ClientRef]
				, [CaseType] = ''
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + isnull(' ' + [ad].[SubCase], '')
				, [g].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=g.MatId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK)  ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'G'
			LEFT JOIN dbo.tblGMDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
			cross apply ( values(
				cast(case when @IsLimitedUserG=1 Then 1
				when [g].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [g].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]	
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			
			UNION -- Office Action
			SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]	--[dd].[Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys]  
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)					   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]	
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				--, [ua].[Attorney], [a].[AttorneyName], ISNULL([a].[EMail],'') AS [EMail]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, 'L' AS [SysSrc]	--[temp1].[SysSrc]				
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END
				, ISNULL([ca].[RespOffice],'') AS RespOffice
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
			INNER JOIN @PL [t1] ON [dd].[PLAppId] = [t1].[PLAppId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue] = [t1].[ActionDue]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			
			
			UNION	-- Tmk Links
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				--, CASE WHEN [ad].[ActionType] = [dd].[ActionDue] THEN '' ELSE [ad].[ActionType] END AS [ActionType2]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767), dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767), dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767), dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				--, [ua].[Attorney], [a].[AttorneyName], ISNULL([a].[EMail],'') AS [EMail]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, 'M' AS [SysSrc]				
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END
				, [t].[RespOffice]
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [t].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
			INNER JOIN @TL [t1] ON [dd].[TLTmkId] = [t1].[TLTmkId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue]=[t1].[ActionDue]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]

			UNION
			SELECT TOP 100 PERCENT 
				[d].[DMSId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[DisclosureNumber] AS CaseNumber, '' AS Country, '' AS SubCase
				, CASE WHEN [ad].[ActionType] = [dd].[ActionDue] THEN '' ELSE [ad].[ActionType] END AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, [d].[DisclosureStatus] AS [Status]
				, [d].[DisclosureTitle] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, '' AS AppNumber, null AS FilDate
				, '' AS PatNumber, null AS IssDate
				, [att].[Attorney] AS Attorney1, '' AS Attorney2, '' AS Attorney3, '' AS Attorney4, '' AS Attorney5, [att].[Attorney] AS [Attorneys] 
				, 0 as TrackOne
				, Agent = ''
				, AgentName = ''
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''											   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblDMSInventor] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[DMSId] = [d].[DMSId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([d].[Remarks],''), 32767),ISNULL([d].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Invention Disclosure: ' AS [Type]				
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, 'D' AS [SysSrc]				
				, [CaseNumberSubCase] = [ad].[DisclosureNumber] 
				, [d].[RespOffice]
				, '' AS [ClientRef]
				, '' AS [CaseType]
				, [CaseNumbercountrySubCase] = [ad].[DisclosureNumber]
				, '' AS  [OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=d.DMSId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1] 
			INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'D'
			INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
			--cross apply ( values(
			--	cast(case when [d].[RespOffice] In (Select RespOffice From @RespOfficeFilterD where RoleId='Limited')  then 1 else 0 end as bit)
			--	) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [d].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblOwner] [o] WITH (NOLOCK) ON [d].[OwnerID] = [o].[OwnerID]		
			LEFT JOIN [dbo].[tblAttorney] [att] WITH (NOLOCK) ON [d].[AttorneyID] = [att].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]

			UNION -- AMS annuity due dates
			SELECT TOP 100 PERCENT 
				  [ams].[annid] AS [Id]
				, [dd].[DueID] AS [ActId], [dd].[DueID] AS [DDId]
				, [ams].[CaseNumber], [ams].[Country], [ams].[SubCase]
				, '' AS [ActionType2]
				--, 'AMS Annuity Due' AS [ActionType], [dd].[AnnuityDueDate] AS [BaseDate]		--[dd].[PaymentType] AS [ActionType]
				, 'AMS Annuity Due'  AS [ActionType], [dd].[AnnuityDueDate] AS [BaseDate]
				, 'AMS Annuity Due' AS [ActionDue], [dd].[AnnuityDueDate] AS [DueDate]
				, 'Due Date' AS [Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName
				, [dd].[CPIPaymentDate] AS [DateTaken], '' AS [Responsible]	--[dd].[PaymentType] AS [ActionDue]
				, null AS FinalDate
				, '#ffffff' AS IndicatorColor
				, [c].[CountryName]
				, [ams].[CPIStatus] AS [Status]	--[ca].[ApplicationStatus]
				--, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, CASE WHEN [ca].[AppID] is null  THEN [ams].[CPITitle]	
						WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				--, [i].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ams].[CPIClient] as [Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ams].[CPIAppNo] AS [AppNumber], [ams].[CPIFilDate] AS [FilDate]
				, [ams].[CPIPatNo] AS [PatNumber], [ams].[CPIIssDate] AS [IssDate]
				--, [i].[Attorney1], [i].[Attorney2], [i].[Attorney3], dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, [ams].[CPIAttorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = ISNULL((select Agent from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, AgentName = ISNULL((select AgentName from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
										WHEN [ca].[AppId] is null THEN [ams].[CPIInventors]
											WHEN @IsPatCtryAppInventor_ON <> 0 THEN
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[AppId] = [ca].[AppId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)					   
											ELSE 
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[InvId] = [i].[InvId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ams].[Remarks],''), 32767),ISNULL([ams].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, '' AS [ClassGoods]
				--, 'Title: ' AS [Type] 
				, 'AMS: ' AS [Type] 
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ams].[CaseNumber] + ',' + [ams].[Country] + CASE WHEN ISNULL([ams].[SubCase],'') = '' THEN '' ELSE ',' + [ams].[SubCase] END
				, [ams].[CPIClientCode]	AS [RespOffice]		--[ca].[RespOffice]
				, [ams].[ClientRef]
				, [ams].[CPICaseType]		--[ca].[CaseType]
				, [CaseNumbercountrySubCase] = [ams].[CaseNumber] + ' ' + [ams].[Country] + isnull(' ' + [ams].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = ''
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM [dbo].[tblAMSDue] [dd] WITH (NOLOCK)
			--INNER JOIN [dbo].[tblAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			--INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase]
			INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase]
			cross apply ( values(
				cast(case when @IsLimitedUserA=1 Then 1
				when [ams].[CPIClientCode] In (Select RespOffice From @RespOfficeFilterA where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].[Client]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ams].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]		--[ca].[ApplicationStatus]
			INNER JOIN @tempAD [temp1] ON [dd].[DueID] = [temp1].[DDId] AND [temp1].[SysSrc] = 'A'
			) AS [DueDates]
			cross apply (
				values( case when @SortOrder = 1 then convert(varchar(30), [DueDates].[DueDate], 21) else isnull([DueDates].[ClientName], '') end
				
				)
				) as SortOrder(Sort)
			) AS DueDateMain

		LEFT OUTER JOIN
		(

		SELECT DATA_ID = CASE WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
							 ELSE ''
					END,
				DATA_Sys = CASE WHEN [Img_SysSrc] IS NOT null THEN [Img_SysSrc]
							 ELSE ''
					END
					, * FROM
		(

		SELECT * FROM
		-- Patent Images
		--(SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'P'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'P'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		
		Union

		--Trademark Images
		--SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'T'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'T'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		
		Union

		--Matter Images
		--SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'G'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'G'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union

		-- DMS Images
		--SELECT ImageTable.SysSrc AS [Img_SysSrc], ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		--FROM
		--(
		--SELECT SysSrc, ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT t.SysSrc, ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'D'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageFile)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS ImageTable
		--INNER JOIN 
		--(
		--SELECT SysSrc, ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		--FROM
		--(
		--SELECT SysSrc, ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		--FROM
		--(SELECT ImageTitle = ISNULL(doc.DocName, ''), t.SysSrc
		--, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		--FROM @tempCase [t]	
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=[t].[Id] AND t.SysSrc = 'D'
		--INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		--INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		--WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		--) AS SourceTable
		--) AS T3
		--PIVOT
		--(
		--max(ImageTitle)
		--FOR RowNumber IN ([0],[1],[2],[3],[4])
		--) AS PivotTable
		--) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber AND ImageTable.SysSrc = TitleTable.SysSrc
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS ImagesSource
		) AS Images 
		) AS SubTable ON SubTable.DATA_Sys = DueDateMain.SysSrc AND SubTable.DATA_ID = DueDateMain.Id
		--order by [Sort], [DueDate], [CaseNumber], [Country], [SubCase]
		) AS DataTable
GO
/* ethan 20240209 end*/

/* Yi 20240209 */
SET NOCOUNT ON
GO

DECLARE @taskName varchar(100)
DECLARE @MainControlID int
DECLARE @Country varchar(100) = 'BE'

SET @taskName = @Country + '-TMView'
SELECT @MainControlID = MAX(MainControlID) + 1 FROM tblTLDloadControl

DELETE FROM tblTLSchMain WHERE SchedCode = @taskName
DBCC CHECKIDENT (tblTLSchMain, RESEED)
INSERT INTO tblTLSchMain (SchedCode, SchedDesc, SchedFreq, SchedFreqSub, SchedFreqMonOption, SchedDay, IsActive)
VALUES(@taskName, @taskName, 2, 1, 1, 2, 1)

DELETE FROM tblTLDloadControl WHERE MainControlCode = @taskName
INSERT INTO tblTLDloadControl (MainControlID, MainControlCode, Country, DefaultValue, ProcessOrder, DownloadMode, NoParse, [Description], Details, WebSite, NoHitsBatch, LinkNoHits, URLGroup, MainLink, SubLink, WLModuleID, WLMainID, AllowMassDownload, InUse, InUseWeb, HasDocuments, Downloader, Repository)
VALUES (@MainControlID, @taskName, @Country, 0, 50, 'U', 0, @taskName, @taskName, 'TMView', 10, 1, @taskName, 1, 0, 0, 0, 1, 1, 1, 1, @Country + 'Downloader', 'TMView_' + @Country)

EXEC procTL_SyncTMS_Insert

DECLARE @SchedID int
SELECT @SchedID = SchedID FROM tblTLSchMain WHERE SchedCode = @taskName

DELETE FROM tblTLSchParam WHERE SchedID = @SchedID
DBCC CHECKIDENT (tblTLSchParam, RESEED)
INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'Country', 50, @Country)

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'CaseType', 10, '''ORD'', ''PRI'', ''MPR'', ''IR''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'ActiveSwitch', 50, '1')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'TrademarkStatus', 10, '''Registered'', ''Pending''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1, Sort)
VALUES(@SchedID, 'LastWebCheckDate', 80, 'null or lastwebcheckdate < getdate()', 'A')

DELETE FROM tblTLSchPTOSite WHERE SchedID = @SchedID OR MainControlID = @MainControlID
DBCC CHECKIDENT (tblTLSchPTOSite, RESEED)
INSERT INTO tblTLSchPTOSite (SchedID, MainControlID)
VALUES (@SchedID, @MainControlID)
GO

DECLARE @taskName varchar(100)
DECLARE @MainControlID int
DECLARE @Country varchar(100) = 'LU'

SET @taskName = @Country + '-TMView'
SELECT @MainControlID = MAX(MainControlID) + 1 FROM tblTLDloadControl

DELETE FROM tblTLSchMain WHERE SchedCode = @taskName
DBCC CHECKIDENT (tblTLSchMain, RESEED)
INSERT INTO tblTLSchMain (SchedCode, SchedDesc, SchedFreq, SchedFreqSub, SchedFreqMonOption, SchedDay, IsActive)
VALUES(@taskName, @taskName, 2, 1, 1, 2, 1)

DELETE FROM tblTLDloadControl WHERE MainControlCode = @taskName
INSERT INTO tblTLDloadControl (MainControlID, MainControlCode, Country, DefaultValue, ProcessOrder, DownloadMode, NoParse, [Description], Details, WebSite, NoHitsBatch, LinkNoHits, URLGroup, MainLink, SubLink, WLModuleID, WLMainID, AllowMassDownload, InUse, InUseWeb, HasDocuments, Downloader, Repository)
VALUES (@MainControlID, @taskName, @Country, 0, 50, 'U', 0, @taskName, @taskName, 'TMView', 10, 1, @taskName, 1, 0, 0, 0, 1, 1, 1, 1, @Country + 'Downloader', 'TMView_' + @Country)

EXEC procTL_SyncTMS_Insert

DECLARE @SchedID int
SELECT @SchedID = SchedID FROM tblTLSchMain WHERE SchedCode = @taskName

DELETE FROM tblTLSchParam WHERE SchedID = @SchedID
DBCC CHECKIDENT (tblTLSchParam, RESEED)
INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'Country', 50, @Country)

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'CaseType', 10, '''ORD'', ''PRI'', ''MPR'', ''IR''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'ActiveSwitch', 50, '1')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'TrademarkStatus', 10, '''Registered'', ''Pending''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1, Sort)
VALUES(@SchedID, 'LastWebCheckDate', 80, 'null or lastwebcheckdate < getdate()', 'A')

DELETE FROM tblTLSchPTOSite WHERE SchedID = @SchedID OR MainControlID = @MainControlID
DBCC CHECKIDENT (tblTLSchPTOSite, RESEED)
INSERT INTO tblTLSchPTOSite (SchedID, MainControlID)
VALUES (@SchedID, @MainControlID)
GO

DECLARE @taskName varchar(100)
DECLARE @MainControlID int
DECLARE @Country varchar(100) = 'NL'

SET @taskName = @Country + '-TMView'
SELECT @MainControlID = MAX(MainControlID) + 1 FROM tblTLDloadControl

DELETE FROM tblTLSchMain WHERE SchedCode = @taskName
DBCC CHECKIDENT (tblTLSchMain, RESEED)
INSERT INTO tblTLSchMain (SchedCode, SchedDesc, SchedFreq, SchedFreqSub, SchedFreqMonOption, SchedDay, IsActive)
VALUES(@taskName, @taskName, 2, 1, 1, 2, 1)

DELETE FROM tblTLDloadControl WHERE MainControlCode = @taskName
INSERT INTO tblTLDloadControl (MainControlID, MainControlCode, Country, DefaultValue, ProcessOrder, DownloadMode, NoParse, [Description], Details, WebSite, NoHitsBatch, LinkNoHits, URLGroup, MainLink, SubLink, WLModuleID, WLMainID, AllowMassDownload, InUse, InUseWeb, HasDocuments, Downloader, Repository)
VALUES (@MainControlID, @taskName, @Country, 0, 50, 'U', 0, @taskName, @taskName, 'TMView', 10, 1, @taskName, 1, 0, 0, 0, 1, 1, 1, 1, @Country + 'Downloader', 'TMView_' + @Country)

EXEC procTL_SyncTMS_Insert

DECLARE @SchedID int
SELECT @SchedID = SchedID FROM tblTLSchMain WHERE SchedCode = @taskName

DELETE FROM tblTLSchParam WHERE SchedID = @SchedID
DBCC CHECKIDENT (tblTLSchParam, RESEED)
INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'Country', 50, @Country)

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'CaseType', 10, '''ORD'', ''PRI'', ''MPR'', ''IR''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'ActiveSwitch', 50, '1')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'TrademarkStatus', 10, '''Registered'', ''Pending''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1, Sort)
VALUES(@SchedID, 'LastWebCheckDate', 80, 'null or lastwebcheckdate < getdate()', 'A')

DELETE FROM tblTLSchPTOSite WHERE SchedID = @SchedID OR MainControlID = @MainControlID
DBCC CHECKIDENT (tblTLSchPTOSite, RESEED)
INSERT INTO tblTLSchPTOSite (SchedID, MainControlID)
VALUES (@SchedID, @MainControlID)
GO

DROP PROCEDURE IF EXISTS [dbo].[procTL_SaveBE_MainData]
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_BE_Main]
GO

CREATE TYPE [dbo].[TVP_TL_BE_Main] AS TABLE(
	AppNo [nvarchar](20) NULL,
	FilDate [datetime] NULL,
	RegNo [nvarchar](20) NULL,
	RegDate [datetime] NULL,
	NextRenewalDate [datetime] NULL,
	CurrentStatus [nvarchar](100) NULL,
	--StatusDate [datetime] NULL,
	Applicant [nvarchar](max) NULL,
	ApplicantAddress [nvarchar](max) NULL,
	ApplicantCountry [nvarchar](max) NULL,
	TrademarkName [nvarchar](max) NULL
)
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_BE_Goods]
GO

CREATE TYPE [dbo].[TVP_TL_BE_Goods] AS TABLE(
	[OrderOfEntry] [int] NULL,
	[Class] [varchar](max) NULL,
	[Goods] [nvarchar](max) NULL
)
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveBE_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_BE_Main readonly, 
	@Goods AS TVP_TL_BE_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

DROP PROCEDURE IF EXISTS [dbo].[procTL_SaveLU_MainData]
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_LU_Main]
GO

CREATE TYPE [dbo].[TVP_TL_LU_Main] AS TABLE(
	AppNo [nvarchar](20) NULL,
	FilDate [datetime] NULL,
	RegNo [nvarchar](20) NULL,
	RegDate [datetime] NULL,
	NextRenewalDate [datetime] NULL,
	CurrentStatus [nvarchar](100) NULL,
	--StatusDate [datetime] NULL,
	Applicant [nvarchar](max) NULL,
	ApplicantAddress [nvarchar](max) NULL,
	ApplicantCountry [nvarchar](max) NULL,
	TrademarkName [nvarchar](max) NULL
)
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_LU_Goods]
GO

CREATE TYPE [dbo].[TVP_TL_LU_Goods] AS TABLE(
	[OrderOfEntry] [int] NULL,
	[Class] [varchar](max) NULL,
	[Goods] [nvarchar](max) NULL
)
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveLU_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_LU_Main readonly, 
	@Goods AS TVP_TL_LU_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

DROP PROCEDURE IF EXISTS [dbo].[procTL_SaveNL_MainData]
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_NL_Main]
GO

CREATE TYPE [dbo].[TVP_TL_NL_Main] AS TABLE(
	AppNo [nvarchar](20) NULL,
	FilDate [datetime] NULL,
	RegNo [nvarchar](20) NULL,
	RegDate [datetime] NULL,
	NextRenewalDate [datetime] NULL,
	CurrentStatus [nvarchar](100) NULL,
	--StatusDate [datetime] NULL,
	Applicant [nvarchar](max) NULL,
	ApplicantAddress [nvarchar](max) NULL,
	ApplicantCountry [nvarchar](max) NULL,
	TrademarkName [nvarchar](max) NULL
)
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_NL_Goods]
GO

CREATE TYPE [dbo].[TVP_TL_NL_Goods] AS TABLE(
	[OrderOfEntry] [int] NULL,
	[Class] [varchar](max) NULL,
	[Goods] [nvarchar](max) NULL
)
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveNL_MainData] 
	@TLTmkId INT, 
	@Biblio AS TVP_TL_NL_Main readonly, 
	@Goods AS TVP_TL_NL_Goods readonly 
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
	INSERT INTO tblTLSearchBiblio (TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate)
	SELECT @TLTmkId, ISNULL(t1.AppNo, ''), ISNULL(t1.RegNo, ''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus, 255), t1.NextRenewalDate, @LastWebUpdate
	FROM @Biblio t1
	WHERE NOT EXISTS (
			SELECT 1
			FROM tblTLSearchBiblio t2
			WHERE t2.TLTmkID = @TLTmkID
			)

	UPDATE t1
	SET t1.AppNo = ISNULL(t2.AppNo, ''), t1.RegNo = ISNULL(t2.RegNo, ''), t1.FilDate = t2.FilDate, t1.RegDate = t2.RegDate, t1.CurrentStatus = left(t2.CurrentStatus, 255),
		--t1.StatusDate=t2.StatusDate,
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

SET NOCOUNT OFF
GO
/* Yi 20240209 end */

/* jay 02/09/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-02-09'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 02/09/2024 end */