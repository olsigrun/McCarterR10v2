/* Yi 11/13/2023 */
UPDATE tblDOCXMain SET ScreenId = (SELECT ScreenId FROM tblSysScreen WHERE ScreenCode = 'CA-DOCX')
GO

DELETE FROM tblSysScreen WHERE ScreenCode = 'IDS-DOCX'
GO
/* Yi 11/13/2023 end */

/* jay 11/14/2023 begin */
/* UPDATE MAIL DOWNLOAD RULES RESPONSIBLE FIELD TO MULTIPLE RESPONSIBLE USERS/GROUPS */
IF EXISTS (SELECT 1 FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblMailDownloadRule]') AND name = 'Responsible')
	ALTER TABLE [tblMailDownloadRule] DROP COLUMN [Responsible]
GO


IF  EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblMailDownloadRuleResponsible]') AND type in (N'U'))
ALTER TABLE [dbo].[tblMailDownloadRuleResponsible] DROP CONSTRAINT IF EXISTS [FK_tblMailDownloadRuleResponsible_tblMailDownloadRule]
GO

IF  EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblMailDownloadRuleResponsible]') AND type in (N'U'))
ALTER TABLE [dbo].[tblMailDownloadRuleResponsible] DROP CONSTRAINT IF EXISTS [DF_tblMailDownloadRuleResponsible_LastUpdate]
GO
IF  EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblMailDownloadRuleResponsible]') AND type in (N'U'))
ALTER TABLE [dbo].[tblMailDownloadRuleResponsible] DROP CONSTRAINT IF EXISTS [DF_tblMailDownloadRuleResponsible_DateCreated]
GO


DROP TABLE IF EXISTS [dbo].[tblMailDownloadRuleResponsible]
GO


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[tblMailDownloadRuleResponsible](
	[Id] [int] IDENTITY(1,1) NOT NULL,
	[RuleId] [int] NOT NULL,
	[Responsible] [nvarchar](450) NOT NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblMailDownloadRuleResponsible] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO

ALTER TABLE [dbo].[tblMailDownloadRuleResponsible] ADD  CONSTRAINT [DF_tblMailDownloadRuleResponsible_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO
ALTER TABLE [dbo].[tblMailDownloadRuleResponsible] ADD  CONSTRAINT [DF_tblMailDownloadRuleResponsible_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO


ALTER TABLE [dbo].[tblMailDownloadRuleResponsible]  WITH CHECK ADD  CONSTRAINT [FK_tblMailDownloadRuleResponsible_tblMailDownloadRule] FOREIGN KEY([RuleId])
REFERENCES [dbo].[tblMailDownloadRule] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[tblMailDownloadRuleResponsible] CHECK CONSTRAINT [FK_tblMailDownloadRuleResponsible_tblMailDownloadRule]
GO

/* jay 11/14/2023 end */

/* ty 20231114 */
/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActViewSP]    Script Date: 11/14/2023 2:31:30 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER         PROCEDURE [dbo].[procSysDocumentVerificationActViewSP]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,

	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
)
AS	
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	--Default sortCol
	If (IsNull(@SortCol, '') = '')
		SET @SortCol = 'DueDate'

	---- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, VerifyId int null )
	    If @SortCol In ( 'DueDate', 'BaseDate', 'UploadedDate', 'FilDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate Desc,[System],VerifyId
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate,[System],VerifyId
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText Desc,[System],VerifyId 
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText,[System],VerifyId	


	Declare @IsAdmin bit = 0
	Declare @CreatedBy varchar(20)
	
	Select @CreatedBy = SUBSTRING(UserName, 1, CHARINDEX('@', UserName)-1) From tblCPiUsers Where UserName=@UserName
	
	If exists (Select 1 From tblCPiUsers Where UserName=@UserName And UserType In (3,99))
		Set @IsAdmin = 1
	
 	-- return select		
	Select [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator]
	Into #tempActDV
		From 
		(	-- Patent --
			Select  					
				act.ActId, 						
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName, 					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				app.CaseNumber, 
				app.Country, 
				app.SubCase, 
				app.CaseType, 
				app.AppNumber as AppNumber,
				app.FilDate as FilDate,
				app.ApplicationStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId	and spf.DocLibrary = 'Patent' and spf.DocLibraryFolder = 'Application'		
				LEFT JOIN tblPatActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblPatDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblPatCountryApplication app on app.AppId = spf.ParentId				
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					 
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				tmk.CaseNumber, 
				tmk.Country, 
				tmk.SubCase, 
				tmk.CaseType,
				tmk.AppNumber as AppNumber,
				tmk.FilDate as FilDate,
				tmk.TrademarkStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'Trademark' and spf.DocLibraryFolder = 'Trademark'	 				
				LEFT JOIN tblTmkActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblTmkDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblTmkTrademark tmk on tmk.TmkId = spf.ParentId				
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				mat.CaseNumber, 
				'' AS Country, 
				mat.SubCase, 
				mat.MatterType AS CaseType, 
				'' AS AppNumber,
				mat.EffectiveOpenDate AS FilDate,
				mat.MatterStatus AS [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'General Matter' and spf.DocLibraryFolder = 'General Matter'	
				LEFT JOIN tblGMActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblGMDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblGMMatter mat on mat.MatId = spf.ParentId				
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
	
		) As tmp
				
	;WITH CTE AS(
	   SELECT [UId], [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator], 
		  STUFF((SELECT ( ';' + [o].[DriveItemId] + '|' + [o].[DocName] )
					FROM #tempActDV [o] 				
					WHERE [o].[UId] = res.[UId]				
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 1, '') AS [DocNames],
		RN = ROW_NUMBER()OVER(PARTITION BY [UId] ORDER BY [UId])
		FROM #tempActDV res
	)	
	SELECT * INTO #tempData	FROM CTE WHERE RN = 1	
		
	IF (@SortCol NOT IN ('DueDate', 'Indicator', 'ActionDue', 'DocName', 'UploadedDate'))
	BEGIN
		If (@SortOrder = 'ASC') Begin
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			FROM #tempData
			ORDER BY
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)	
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]	
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
		 End
		 Else Begin
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate],
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator] 
			FROM #tempData			
			ORDER BY 
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
			DESC
		 End
	END
	--Order by sub-tables
	ELSE 
	BEGIN
		Declare @sortedData table (xRowNo int identity, [ActId] int null)

		If (@SortOrder = 'ASC') Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
				End	

			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
									End	
		End
		Else Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
			End
			DESC	
			
			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
				
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActView]    Script Date: 11/14/2023 2:31:10 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procSysDocumentVerificationActView]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,
	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
)
AS	
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	--Default sortCol
	If (IsNull(@SortCol, '') = '')
		SET @SortCol = 'DueDate'

	---- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, VerifyId int null )
	    If @SortCol In ( 'DueDate', 'BaseDate', 'UploadedDate', 'FilDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate Desc,[System],VerifyId
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate,[System],VerifyId
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText Desc,[System],VerifyId 
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText,[System],VerifyId	


	Declare @IsAdmin bit = 0
	Declare @CreatedBy varchar(20)
	
	Select @CreatedBy = SUBSTRING(UserName, 1, CHARINDEX('@', UserName)-1) From tblCPiUsers Where UserName=@UserName
	
	If exists (Select 1 From tblCPiUsers Where UserName=@UserName And UserType In (3,99))
		Set @IsAdmin = 1
	
 	-- return select		
	Select [ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator]
	Into #tempActDV
		From 
		(	-- Patent --
			Select  					
				act.ActId, 						
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName, 					
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				app.CaseNumber, 
				app.Country, 
				app.SubCase, 
				app.CaseType, 
				app.AppNumber as AppNumber,
				app.FilDate as FilDate,
				app.ApplicationStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblDocDocument doc On vef.DocId = doc.DocId
				Inner Join tblDocFile f on doc.FileId = f.FileId
				Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'CA' and folder.DataKey = 'AppId'	
				LEFT JOIN tblPatActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblPatDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblPatCountryApplication app on app.AppId = folder.DataKeyValue				
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					 
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				tmk.CaseNumber, 
				tmk.Country, 
				tmk.SubCase, 
				tmk.CaseType,
				tmk.AppNumber as AppNumber,
				tmk.FilDate as FilDate,
				tmk.TrademarkStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblDocDocument doc On vef.DocId = doc.DocId
				Inner Join tblDocFile f on doc.FileId = f.FileId
				Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'Tmk' and folder.DataKey = 'TmkId'	
				LEFT JOIN tblTmkActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblTmkDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblTmkTrademark tmk on tmk.TmkId = folder.DataKeyValue				
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				mat.CaseNumber, 
				'' AS Country, 
				mat.SubCase, 
				mat.MatterType AS CaseType, 
				'' AS AppNumber,
				mat.EffectiveOpenDate AS FilDate,
				mat.MatterStatus AS [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblDocDocument doc On vef.DocId = doc.DocId
				Inner Join tblDocFile f on doc.FileId = f.FileId
				Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'GM' and folder.DataKey = 'MatId'	
				LEFT JOIN tblGMActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblGMDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblGMMatter mat on mat.MatId = folder.DataKeyValue				
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
	
		) As tmp
				
	;WITH CTE AS(
	   SELECT [UId], [ActId], [DocId], [System], [DocName], [ParentId], [FamilyId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator], 
		  STUFF((SELECT ( ';' + [o].[DocFileName] + '|' + [o].[DocName] )
					FROM #tempActDV [o] 				
					WHERE [o].[UId] = res.[UId]				
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 1, '') AS [DocFileName],
		RN = ROW_NUMBER()OVER(PARTITION BY [UId] ORDER BY [UId])
		FROM #tempActDV res
	)	
	SELECT * INTO #tempData	FROM CTE WHERE RN = 1	
		
	IF (@SortCol NOT IN ('DueDate', 'Indicator', 'ActionDue', 'DocName', 'UploadedDate'))
	BEGIN
		If (@SortOrder = 'ASC') Begin
			SELECT [ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			FROM #tempData
			ORDER BY
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)	
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]	
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
		 End
		 Else Begin
			SELECT [ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId],
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate],
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator] 
			FROM #tempData			
			ORDER BY 
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
			DESC
		 End
	END
	--Order by sub-tables
	ELSE 
	BEGIN
		Declare @sortedData table (xRowNo int identity, [ActId] int null)

		If (@SortOrder = 'ASC') Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
				End	

			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
									End	

		End
		Else Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
			End
			DESC	
			
			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
		
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO
/* ty 20231114 */

/* jack 11/15/2023 start */
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EligibleForBasicAward' AND Object_ID = Object_ID(N'dbo.tblPatInventor'))
ALTER TABLE [tblPatInventor] Add [EligibleForBasicAward] bit default 1
GO

Update tblPatInventor
Set EligibleForBasicAward = 1
Where EligibleForBasicAward is null
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IndividualMaxAmount' AND Object_ID = Object_ID(N'dbo.tblPatInventorAwardCriteria'))
ALTER TABLE [tblPatInventorAwardCriteria] Add [IndividualMaxAmount] money null
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DivideMaxAmount' AND Object_ID = Object_ID(N'dbo.tblPatInventorAwardCriteria'))
ALTER TABLE [tblPatInventorAwardCriteria] Add [DivideMaxAmount] bit default 1
GO

Update tblPatInventorAwardCriteria
Set DivideMaxAmount = 1
Where DivideMaxAmount is null
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'FirstFiled' AND Object_ID = Object_ID(N'dbo.tblPatInventorAwardCriteria'))
ALTER TABLE [tblPatInventorAwardCriteria] Add [FirstFiled] bit default 0
GO

Update tblPatInventorAwardCriteria
Set FirstFiled = 0
Where FirstFiled is null
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'FirstGranted' AND Object_ID = Object_ID(N'dbo.tblPatInventorAwardCriteria'))
ALTER TABLE [tblPatInventorAwardCriteria] Add [FirstGranted] bit default 0
GO

Update tblPatInventorAwardCriteria
Set FirstGranted = 0
Where FirstGranted is null
GO

CREATE OR ALTER     FUNCTION [dbo].[fnGetFamilyAppIds] (						
	@AppId int
	)
RETURNS @AppIds TABLE ( [AppId] INT )
AS
BEGIN
	
	Declare @CaseNumber nvarchar(25)
	Declare @FamilyNumber nvarchar(25)

	Select @CaseNumber = ca.CaseNumber, @FamilyNumber = i.FamilyNumber From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.AppId = @AppId And ca.InvId = i.InvId

	Insert Into @AppIds
	Select AppId From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.InvId = i.InvId AND (i.CaseNumber = @CaseNumber OR (ISNULL(@FamilyNumber, '') <> '' And i.FamilyNumber = @FamilyNumber))

	return
END
GO


CREATE OR ALTER     FUNCTION [dbo].[fnGetFirstFilingFamilyAppIds] (						
	@AppId int,
	@FirstFiling bit
	)
RETURNS @AppIds TABLE ( [AppId] INT )
AS
BEGIN
	
	Declare @FirstFilingFamilyAppId int
	Declare @CaseNumber nvarchar(25)
	Declare @FamilyNumber nvarchar(25)

	If @FirstFiling <> 1
		return 

	Select @CaseNumber = ca.CaseNumber, @FamilyNumber = i.FamilyNumber From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.AppId = @AppId And ca.InvId = i.InvId

	Insert Into @AppIds
	Select AppId From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.InvId = i.InvId AND (i.CaseNumber = @CaseNumber OR (ISNULL(@FamilyNumber, '') <> '' And i.FamilyNumber = @FamilyNumber))
	Where FilDate = (Select Min(Fildate) From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.InvId = i.InvId AND (i.CaseNumber = @CaseNumber OR (ISNULL(@FamilyNumber, '') <> '' And i.FamilyNumber = @FamilyNumber)) where FilDate is not null)

	return
END
GO


CREATE OR ALTER     FUNCTION [dbo].[fnGetFirstIssueFamilyAppIds] (						
	@AppId int,
	@FirstIssue bit
	)
RETURNS @AppIds TABLE ( [AppId] INT )
AS
BEGIN

	Declare @CaseNumber nvarchar(25)
	Declare @FamilyNumber nvarchar(25)

	If @FirstIssue <> 1
		return

	Select @CaseNumber = ca.CaseNumber, @FamilyNumber = i.FamilyNumber From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.AppId = @AppId And ca.InvId = i.InvId

	Insert Into @AppIds
	Select AppId From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.InvId = i.InvId AND (i.CaseNumber = @CaseNumber OR (ISNULL(@FamilyNumber, '') <> '' And i.FamilyNumber = @FamilyNumber))
	Where FilDate = (Select Min(FilDate) From tblPatCountryApplication ca INNER JOIN tblPatInvention i on ca.InvId = i.InvId AND (i.CaseNumber = @CaseNumber OR (ISNULL(@FamilyNumber, '') <> '' And i.FamilyNumber = @FamilyNumber)) where IssDate is not null)

	return
END
GO


CREATE OR ALTER     FUNCTION [dbo].[fnGetInventorAwardAmount] (
	@CriteriaMaxAmount decimal(18, 2),										
	@AwardTypeMaxAmount decimal(18, 2),						
	@NoOfInventorsToAward int,						
	@LeadAmount decimal(18, 2),					
	@IndividualAmount decimal(18, 2),
	@IndividualMaxAmount decimal(18, 2),
	@divide bit,
	@IsLeadInventor bit
	)
RETURNS decimal(18, 2)
AS
BEGIN

	DECLARE @AwardAmount decimal(18, 2)

	Declare @MaxAmount decimal(18, 2)
	Set @MaxAmount = Case When @CriteriaMaxAmount is null Or @CriteriaMaxAmount = 0 Then
						( Case When @AwardTypeMaxAmount is null Or @AwardTypeMaxAmount = 0 Then null Else @AwardTypeMaxAmount End)
					Else @CriteriaMaxAmount End
	
	If @LeadAmount is null or @LeadAmount = 0
	Begin
		If @MaxAmount is null or @MaxAmount = 0
			If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
				Set @AwardAmount = @IndividualAmount
			Else
				Set @AwardAmount = @IndividualMaxAmount
		Else 
			If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
				If @divide = 1
					Set @AwardAmount = @MaxAmount / @NoOfInventorsToAward
				Else
					Set @AwardAmount = @IndividualAmount
			Else
				If @MaxAmount >= @IndividualMaxAmount * @NoOfInventorsToAward
					Set @AwardAmount = @IndividualMaxAmount
				Else
					If @divide = 1
						Set @AwardAmount = @MaxAmount / @NoOfInventorsToAward
					Else
						Set @AwardAmount = @IndividualAmount
	End
	Else
	Begin
		If @MaxAmount is null or @MaxAmount = 0
			If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
				Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else @IndividualAmount End
			Else
				Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else @IndividualMaxAmount End
		Else 
			If @LeadAmount > @MaxAmount
				Set @AwardAmount = Case When @IsLeadInventor = 1 Then @MaxAmount Else 0 End
			Else 
				If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
					If @divide = 1
						Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else (Case When @NoOfInventorsToAward = 1 Then 0 Else (@MaxAmount-@LeadAmount)/(@NoOfInventorsToAward-1) End) End
					Else
						Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else @IndividualAmount End
				Else
					If @MaxAmount >= @LeadAmount + @IndividualMaxAmount*(@NoOfInventorsToAward-1)
						Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else @IndividualMaxAmount End
					Else
						If @divide = 1
							Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else (Case When @NoOfInventorsToAward = 1 Then 0 Else (@MaxAmount-@LeadAmount)/(@NoOfInventorsToAward-1) End) End
						Else
							Set @AwardAmount = Case When @IsLeadInventor = 1 Then @LeadAmount Else @IndividualAmount End
	End
		  
	Return @AwardAmount
END
GO


CREATE OR ALTER   FUNCTION [dbo].[fnGetNoOfInventorToAward] (
	@CriteriaMaxAmount decimal,										
	@AwardTypeMaxAmount decimal,						
	@NoOfInventorsToAward int,						
	@LeadAmount decimal,					
	@IndividualAmount decimal,
	@IndividualMaxAmount decimal,
	@divide bit,
	@IsLeadInventor bit
	)
RETURNS decimal
AS
BEGIN

	DECLARE @AwardNoOfInventors decimal

	Declare @MaxAmount decimal
	Set @MaxAmount = Case When @CriteriaMaxAmount is null Or @CriteriaMaxAmount = 0 Then
						( Case When @AwardTypeMaxAmount is null Or @AwardTypeMaxAmount = 0 Then null Else @AwardTypeMaxAmount End)
					Else @CriteriaMaxAmount End
	
	If @LeadAmount is null or @LeadAmount = 0
	Begin
		If @MaxAmount is null or @MaxAmount = 0
			If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
				Set @AwardNoOfInventors = @NoOfInventorsToAward
			Else
				Set @AwardNoOfInventors = @NoOfInventorsToAward
		Else 
			If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
				If @divide = 1
					Set @AwardNoOfInventors = @NoOfInventorsToAward
				Else
					Set @AwardNoOfInventors = Case When @NoOfInventorsToAward >= Floor(@MaxAmount/@IndividualAmount) Then Floor(@MaxAmount/@IndividualAmount) Else @NoOfInventorsToAward End
			Else
				If @MaxAmount >= @IndividualMaxAmount * @NoOfInventorsToAward
					Set @AwardNoOfInventors = @NoOfInventorsToAward
				Else
					If @divide = 1
						Set @AwardNoOfInventors = @NoOfInventorsToAward
					Else
						Set @AwardNoOfInventors = Case When @NoOfInventorsToAward >= Floor(@MaxAmount/@IndividualAmount) Then Floor(@MaxAmount/@IndividualAmount) Else @NoOfInventorsToAward End
	End
	Else
	Begin
		If @MaxAmount is null or @MaxAmount = 0
			If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
				Set @AwardNoOfInventors = @NoOfInventorsToAward
			Else
				Set @AwardNoOfInventors = @NoOfInventorsToAward
		Else 
			If @LeadAmount > @MaxAmount
				Set @AwardNoOfInventors = 1
			Else 
				If @IndividualMaxAmount is null or @IndividualMaxAmount = 0
					If @divide = 1
						Set @AwardNoOfInventors = @NoOfInventorsToAward
					Else
						Set @AwardNoOfInventors = Case When @NoOfInventorsToAward >= 1 + Floor((@MaxAmount-@LeadAmount)/@IndividualAmount) Then 1 + Floor((@MaxAmount-@LeadAmount)/@IndividualAmount) Else @NoOfInventorsToAward End
				Else
					If @MaxAmount >= @LeadAmount + @IndividualMaxAmount*(@NoOfInventorsToAward-1)
						Set @AwardNoOfInventors = @NoOfInventorsToAward
					Else
						If @divide = 1
							Set @AwardNoOfInventors = @NoOfInventorsToAward
						Else
							Set @AwardNoOfInventors = Case When @NoOfInventorsToAward >= 1 + Floor((@MaxAmount-@LeadAmount)/@IndividualAmount) Then 1 + Floor((@MaxAmount-@LeadAmount)/@IndividualAmount) Else @NoOfInventorsToAward End
	End
		  
	Return @AwardNoOfInventors
END
GO



CREATE OR ALTER                                     PROCEDURE [dbo].[procWebPatInventorAwardsGenerate]
	(	
	@AwardCriteriaId int,	
	@UserName nvarchar(20)
)
AS

Set NoCount ON

Declare @CurrentTime datetime2(7) = GetDate()
Declare @BasedOn varchar(20)
Declare @AwardType varchar(20)

Select @BasedOn = BasedOn, @AwardType = AwardType
from [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
inner join [tblPatInventorAwardType] [at] WITH (NOLOCK) ON ac.AwardTypeId = [at].AwardTypeId
WHERE ac.AwardCriteriaId = @AwardCriteriaId

if @BasedOn = 'Filing'
begin
INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
SELECT Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = Case When ac.FirstFiled = 1 Then caFirstFiled.FilDate Else ca.FilDate End
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
LEFT JOIN [tblPatCountryApplication] caFirstFiled WITH (NOLOCK) ON ac.FirstFiled = 1 AND caFirstFiled.AppId in (select * From dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.FirstFiled, 0)))
INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt.AppId
LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate is null or ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.FilDate <= ac.EffEndDate))
	    OR (ac.FirstFiled = 1 AND (ac.EffStartDate is null or caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstFiled.FilDate <= ac.EffEndDate)))
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.AppId is null AND st.ActiveSwitch = 1

end
else if @BasedOn = 'Issue'
begin
INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
SELECT Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = Case When ac.FirstGranted = 1 Then caFirstGranted.IssDate Else ca.IssDate End
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
LEFT JOIN [tblPatCountryApplication] caFirstGranted WITH (NOLOCK) ON ac.FirstGranted = 1 AND caFirstGranted.AppId in (select * From dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.FirstGranted, 0)))
INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt.AppId
LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	   AND ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate))
		OR (ac.FirstGranted = 1 AND (ac.EffStartDate is null or caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstGranted.IssDate <= ac.EffEndDate)))
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.AppId is null AND st.ActiveSwitch = 1

end
else if @BasedOn = 'Disclosure'
begin
INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
SELECT ca.AppId, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = i.DisclosureDate
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON ca.AppId = invt.AppId
INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate)
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.AppId is null AND st.ActiveSwitch = 1

end
else if @BasedOn = 'Submission'
begin
INSERT INTO [tblPatInventorDMSAward] ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
select d.DMSId, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = d.SubmittedDate
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.SubmittedDate is not null AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
LEFT JOIN tblPatInventorDMSAward iaa ON d.DMSId = iaa.DMSId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND d.SubmittedDate IS NOT NULL AND (ac.EffStartDate is null or d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.SubmittedDate <= ac.EffEndDate)
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.DMSId is null
end

else if @BasedOn = 'Recommendation'
begin
INSERT INTO [tblPatInventorDMSAward] ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
select d.DMSId, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = d.RecommendationDate
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.RecommendationDate is not null and (ac.Recommendation is null or ac.Recommendation=d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
LEFT JOIN tblPatInventorDMSAward iaa ON d.DMSId = iaa.DMSId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND d.RecommendationDate IS NOT NULL AND (ac.EffStartDate is null or d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.RecommendationDate <= ac.EffEndDate)
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.DMSId is null
end

GO


CREATE OR ALTER                                     PROCEDURE [dbo].[procWebPatInventorAwardsUpdate]
	(
	@System varchar(3),
	@BasedOn nvarchar(20),
	@Id int,	
	@UserName nvarchar(20)
)
AS

Set NoCount ON

Declare @CurrentTime datetime2(7) = GetDate()

if @System = 'Pat'
begin
	if @BasedOn = 'Filing'
	begin
		--Filed Awards
		SELECT Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End AS AppId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = Case When ac.FirstFiled = 1 Then caFirstFiled.FilDate Else ca.FilDate End
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #FiledAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Filing'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
		LEFT JOIN [tblPatCountryApplication] caFirstFiled WITH (NOLOCK) ON ac.FirstFiled = 1 AND caFirstFiled.AppId in (select * From dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.FirstFiled, 0)))
		INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt.AppId
		where ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate is null or ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.FilDate <= ac.EffEndDate))
	    OR (ac.FirstFiled = 1 AND (ac.EffStartDate is null or caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstFiled.FilDate <= ac.EffEndDate)))
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND st.ActiveSwitch = 1

		--Delete old unpaid that should not award anymore
		Delete old
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		INNER JOIN [tblPatInventorAwardCriteria] ac WITH (NOLOCK) ON old.AwardCriteriaId = ac.AwardCriteriaId
		where new.AppId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #FiledAwards) and (ac.FirstFiled <> 1 Or (ac.FirstFiled = 1 and old.AppId in (SELECT * from dbo.fnGetFamilyAppIds(old.AppId))))

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[AppId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		Right Join #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where old.AppId is null
	end
	if @BasedOn = 'Issue'
	begin
		--Issued Awards
		SELECT Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End AS AppId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = Case When ac.FirstGranted = 1 Then caFirstGranted.IssDate Else ca.IssDate End
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #IssuedAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Issue'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
		LEFT JOIN [tblPatCountryApplication] caFirstGranted WITH (NOLOCK) ON ac.FirstGranted = 1 AND caFirstGranted.AppId in (select * From dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.FirstGranted, 0)))
		INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt.AppId
		where ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate))
		OR (ac.FirstGranted = 1 AND (ac.EffStartDate is null or caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstGranted.IssDate <= ac.EffEndDate)))
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND st.ActiveSwitch = 1

		--Delete old unpaid that should not award anymore
		Delete old
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		INNER JOIN [tblPatInventorAwardCriteria] ac WITH (NOLOCK) ON old.AwardCriteriaId = ac.AwardCriteriaId
		where new.AppId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #IssuedAwards) and (ac.FirstFiled <> 1 Or (ac.FirstGranted = 1 and old.AppId in (SELECT * from dbo.fnGetFamilyAppIds(old.AppId))))

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[AppId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		Right Join #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where old.AppId is null
	end
	if @BasedOn = 'Disclosure'
	begin
		--Disclosure Awards
		SELECT ca.AppId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = i.DisclosureDate
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #DisclosureAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Disclosure'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
		INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON ca.AppId = invt.AppId
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
		where (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate)
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) Where ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND st.ActiveSwitch = 1

		--Delete old unpaid that should not award anymore
		Delete old
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #DisclosureAwards) and old.AppId = @Id

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[AppId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		Right Join #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where old.AppId is null
	end
end
else if @System = 'DMS'
begin
	if @BasedOn = 'Submission'
	begin
		--Submission Awards
		select d.DMSId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = d.SubmittedDate
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #SubmissionAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Submission'
		INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON @Id = d.DMSId AND d.SubmittedDate is not null AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
		INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
		where d.SubmittedDate IS NOT NULL AND (ac.EffStartDate is null or d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.SubmittedDate <= ac.EffEndDate)
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))

		--Delete old unpaid that should not award anymore
		Delete old
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #SubmissionAwards) and old.DMSId = @Id

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO tblPatInventorDMSAward ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[DMSId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From tblPatInventorDMSAward old WITH (NOLOCK)
		Right Join #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where old.DMSId is null
	end
	if @BasedOn = 'Recommendation'
	begin
		--Submission Awards
		select d.DMSId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = d.RecommendationDate
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #RecommendationAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Recommendation'
		INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON @Id = d.DMSId AND d.RecommendationDate is not null and (ac.Recommendation is null or ac.Recommendation=d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
		INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
		where d.RecommendationDate IS NOT NULL AND (ac.EffStartDate is null or d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.RecommendationDate <= ac.EffEndDate)
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) Where d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))

		--Delete old unpaid that should not award anymore
		Delete old
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #RecommendationAwards) and old.DMSId = @Id

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO tblPatInventorDMSAward ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[DMSId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From tblPatInventorDMSAward old WITH (NOLOCK)
		Right Join #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where old.DMSId is null
	end
end

GO



/* jack 11/15/2023 end */

/* ty 20231115 */
/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActView]    Script Date: 11/15/2023 10:54:28 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procSysDocumentVerificationActView]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,
	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
)
AS	
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	--Default sortCol
	If (IsNull(@SortCol, '') = '')
		SET @SortCol = 'DueDate'

	---- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, VerifyId int null )
	    If @SortCol In ( 'DueDate', 'BaseDate', 'UploadedDate', 'FilDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate Desc,[System],VerifyId
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate,[System],VerifyId
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText Desc,[System],VerifyId 
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText,[System],VerifyId	


	Declare @IsAdmin bit = 0
	Declare @CreatedBy varchar(20)
	
	Select @CreatedBy = SUBSTRING(UserName, 1, CHARINDEX('@', UserName)-1) From tblCPiUsers Where UserName=@UserName
	
	If exists (Select 1 From tblCPiUsers Where UserName=@UserName And UserType In (3,99))
		Set @IsAdmin = 1
	
 	-- return select		
	Select [ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator]
	Into #tempActDV
		From 
		(	-- Patent --
			Select  					
				act.ActId, 						
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + ISNULL(LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') + ')' AS DocName, 					
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				app.CaseNumber, 
				app.Country, 
				app.SubCase, 
				app.CaseType, 
				app.AppNumber as AppNumber,
				app.FilDate as FilDate,
				app.ApplicationStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblDocDocument doc On vef.DocId = doc.DocId
				Inner Join tblDocFile f on doc.FileId = f.FileId
				Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'CA' and folder.DataKey = 'AppId'	
				LEFT JOIN tblPatActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblPatDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblPatCountryApplication app on app.AppId = folder.DataKeyValue				
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + ISNULL(LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') + ')' AS DocName,					 
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				tmk.CaseNumber, 
				tmk.Country, 
				tmk.SubCase, 
				tmk.CaseType,
				tmk.AppNumber as AppNumber,
				tmk.FilDate as FilDate,
				tmk.TrademarkStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblDocDocument doc On vef.DocId = doc.DocId
				Inner Join tblDocFile f on doc.FileId = f.FileId
				Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'Tmk' and folder.DataKey = 'TmkId'	
				LEFT JOIN tblTmkActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblTmkDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblTmkTrademark tmk on tmk.TmkId = folder.DataKeyValue				
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + ISNULL(LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') + ')' AS DocName,					
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				mat.CaseNumber, 
				'' AS Country, 
				mat.SubCase, 
				mat.MatterType AS CaseType, 
				'' AS AppNumber,
				mat.EffectiveOpenDate AS FilDate,
				mat.MatterStatus AS [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblDocDocument doc On vef.DocId = doc.DocId
				Inner Join tblDocFile f on doc.FileId = f.FileId
				Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'GM' and folder.DataKey = 'MatId'	
				LEFT JOIN tblGMActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblGMDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblGMMatter mat on mat.MatId = folder.DataKeyValue				
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
	
		) As tmp
				
	;WITH CTE AS(
	   SELECT [UId], [ActId], [DocId], [System], [DocName], [ParentId], [FamilyId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator], 
		  STUFF((SELECT ( ';' + [o].[DocFileName] + '|' + [o].[DocName] )
					FROM #tempActDV [o] 				
					WHERE [o].[UId] = res.[UId]				
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 1, '') AS [DocFileName],
		RN = ROW_NUMBER()OVER(PARTITION BY [UId] ORDER BY [UId])
		FROM #tempActDV res
	)	
	SELECT * INTO #tempData	FROM CTE WHERE RN = 1	
		
	IF (@SortCol NOT IN ('DueDate', 'Indicator', 'ActionDue', 'DocName', 'UploadedDate'))
	BEGIN
		If (@SortOrder = 'ASC') Begin
			SELECT [ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			FROM #tempData
			ORDER BY
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)	
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]	
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
		 End
		 Else Begin
			SELECT [ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId],
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate],
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator] 
			FROM #tempData			
			ORDER BY 
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
			DESC
		 End
	END
	--Order by sub-tables
	ELSE 
	BEGIN
		Declare @sortedData table (xRowNo int identity, [ActId] int null)

		If (@SortOrder = 'ASC') Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
				End	

			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
									End	

		End
		Else Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
			End
			DESC	
			
			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
		
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActViewSP]    Script Date: 11/15/2023 10:55:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER         PROCEDURE [dbo].[procSysDocumentVerificationActViewSP]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,

	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
)
AS	
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	--Default sortCol
	If (IsNull(@SortCol, '') = '')
		SET @SortCol = 'DueDate'

	---- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, VerifyId int null )
	    If @SortCol In ( 'DueDate', 'BaseDate', 'UploadedDate', 'FilDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate Desc,[System],VerifyId
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnDate,[System],VerifyId
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText Desc,[System],VerifyId 
			Else
				Insert Into @tmpSort ( [System], VerifyId )
					Select [System], VerifyId 
						From #tmpDV Where VerifyId Is Not Null And VerifyId > 0
						Order By SortColumnText,[System],VerifyId	


	Declare @IsAdmin bit = 0
	Declare @CreatedBy varchar(20)
	
	Select @CreatedBy = SUBSTRING(UserName, 1, CHARINDEX('@', UserName)-1) From tblCPiUsers Where UserName=@UserName
	
	If exists (Select 1 From tblCPiUsers Where UserName=@UserName And UserType In (3,99))
		Set @IsAdmin = 1
	
 	-- return select		
	Select [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator]
	Into #tempActDV
		From 
		(	-- Patent --
			Select  					
				act.ActId, 						
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + ISNULL(LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') + ')' AS DocName, 					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				app.CaseNumber, 
				app.Country, 
				app.SubCase, 
				app.CaseType, 
				app.AppNumber as AppNumber,
				app.FilDate as FilDate,
				app.ApplicationStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId	and spf.DocLibrary = 'Patent' and spf.DocLibraryFolder = 'Application'		
				LEFT JOIN tblPatActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblPatDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblPatCountryApplication app on app.AppId = spf.ParentId				
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + ISNULL(LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') + ')' AS DocName,					 
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				tmk.CaseNumber, 
				tmk.Country, 
				tmk.SubCase, 
				tmk.CaseType,
				tmk.AppNumber as AppNumber,
				tmk.FilDate as FilDate,
				tmk.TrademarkStatus as [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'Trademark' and spf.DocLibraryFolder = 'Trademark'	 				
				LEFT JOIN tblTmkActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblTmkDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblTmkTrademark tmk on tmk.TmkId = spf.ParentId				
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + ISNULL(LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') + ')' AS DocName,					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				act.VerifiedBy AS VerifiedBy,
				act.DateVerified AS VerifiedDate,
				mat.CaseNumber, 
				'' AS Country, 
				mat.SubCase, 
				mat.MatterType AS CaseType, 
				'' AS AppNumber,
				mat.EffectiveOpenDate AS FilDate,
				mat.MatterStatus AS [Status],
				dd.ActionDue,
				dd.DueDate,
				dd.Indicator
			From @tmpSort tmp
				Inner Join tblDocVerification vef On tmp.VerifyId = vef.VerifyId and vef.ActId > 0
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'General Matter' and spf.DocLibraryFolder = 'General Matter'	
				LEFT JOIN tblGMActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblGMDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblGMMatter mat on mat.MatId = spf.ParentId				
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
	
		) As tmp
				
	;WITH CTE AS(
	   SELECT [UId], [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator], 
		  STUFF((SELECT ( ';' + [o].[DriveItemId] + '|' + [o].[DocName] )
					FROM #tempActDV [o] 				
					WHERE [o].[UId] = res.[UId]				
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 1, '') AS [DocNames],
		RN = ROW_NUMBER()OVER(PARTITION BY [UId] ORDER BY [UId])
		FROM #tempActDV res
	)	
	SELECT * INTO #tempData	FROM CTE WHERE RN = 1	
		
	IF (@SortCol NOT IN ('DueDate', 'Indicator', 'ActionDue', 'DocName', 'UploadedDate'))
	BEGIN
		If (@SortOrder = 'ASC') Begin
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			FROM #tempData
			ORDER BY
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)	
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]	
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
		 End
		 Else Begin
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate],
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator] 
			FROM #tempData			
			ORDER BY 
				Case @SortCol 					
					When 'BaseDate' Then CAST(BaseDate AS varchar)
					When 'ActionType' Then ActionType					
					When 'CaseNumber' Then CaseNumber
					When 'Country' Then Country
					When 'SubCase' Then SubCase
					When 'CaseType' Then CaseType 
					When 'System' Then [System]
					When 'AppNumber' Then [AppNumber]
					When 'FilDate' Then CAST(FilDate AS varchar)
					When 'Status' Then [Status]
				End
			DESC
		 End
	END
	--Order by sub-tables
	ELSE 
	BEGIN
		Declare @sortedData table (xRowNo int identity, [ActId] int null)

		If (@SortOrder = 'ASC') Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
				End	

			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
									End	
		End
		Else Begin
			Insert Into @sortedData (ActId)
			Select [ActId] From #tempData s 
			Order By Case @SortCol 
				When 'DueDate' Then Cast(DueDate As varchar)	
				When 'UploadedDate' Then Cast(DueDate As varchar)
				When 'ActionDue' Then ActionDue
				When 'Indicator' Then Indicator	
				When 'DocName' Then DocName
			End
			DESC	
			
			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
				
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Source'
          AND Object_ID = Object_ID(N'dbo.tblDocDocument'))
BEGIN
    ALTER TABLE tblDocDocument
	ADD [Source] [nvarchar](20) NULL

	ALTER TABLE tblSharePointFile
	ADD [Source] [nvarchar](20) NULL

	ALTER TABLE tblSharePointFile
	ADD [IsVerified] [bit] NOT NULL
	CONSTRAINT [DF_tblSharePointFile_IsVerified] DEFAULT(0)
	WITH VALUES
END
GO
/* ty 20231115 */


/* ronald 11/17/2023*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Patent' AND Object_ID = Object_ID(N'dbo.tblDeDocketInstruction'))
BEGIN
    ALTER TABLE tblDeDocketInstruction
	ADD  Patent bit not null default 0,
	     Trademark bit not null default 0,
		 GeneralMatter bit not null default 0
END
go
update tblDeDocketInstruction set Patent=1,Trademark=1,GeneralMatter=1
go
/* ronald 11/17/2023 end*/



/* jay 11/10/2023 begin */
DECLARE @ReleaseDate varchar(10) = '2023-11-17'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 11/10/2023 end */