/* ty 20240116 */

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActView]    Script Date: 1/16/2024 2:18:48 PM ******/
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
				and (act.CreatedBy <> @CreatedBy)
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
				and (act.CreatedBy <> @CreatedBy)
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
				and (act.CreatedBy <> @CreatedBy)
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

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActViewSP]    Script Date: 1/16/2024 2:19:49 PM ******/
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
				and (act.CreatedBy <> @CreatedBy)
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
				and (act.CreatedBy <> @CreatedBy)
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
				and (act.CreatedBy <> @CreatedBy)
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


IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DefaultInventor'
          AND Object_ID = Object_ID(N'dbo.tblDMSInventor'))
BEGIN
    DELETE f 
	FROM tblAudFields f
	INNER JOIN tblAudTables t ON t.TableId = f.TableId
	WHERE t.TableName = 'tblDMSInventor' AND f.FieldName IN ('DefaultInventor', 'InventorDMSID1')

	ALTER TABLE [dbo].[tblDMSInventor] DROP CONSTRAINT [DF_tblDMSInventor_DefaultInventor]

	ALTER TABLE tblDMSInventor
	DROP COLUMN DefaultInventor, InventorDMSID1, ____delete__below
END
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'IsReviewed'
          AND Object_ID = Object_ID(N'dbo.tblDMSInventor'))
BEGIN    
	ALTER TABLE tblDMSInventor
	ADD [IsReviewed] [bit] NOT NULL
	CONSTRAINT [DF_tblDMSInventor_IsReviewed]  DEFAULT(0) WITH VALUES
END
GO

IF NOT EXISTS (SELECT 1 FROM tblDMSDisclosureStatus WHERE DisclosureStatus = 'Pending Signature')
BEGIN	
	UPDATE tblDMSDisclosureStatus
	SET WorkflowOrder = WorkflowOrder + 1
	WHERE WorkflowOrder >= 2

	INSERT INTO tblDMSDisclosureStatus (DisclosureStatus, [Description], [IsDefault], [CanReview], [CanSubmit], [LockRecord], [WorkflowOrder], [GroupName], [CPIDiscStatus], [CanCopyToClearance], [CanPreview], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES ('Pending Signature', 'Waiting for signatures from inventors', 0, 0, 1, 1, 2, null, 1, 0, 0, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
END
GO

UPDATE tblDMSDisclosureStatus
SET CPIDiscStatus = 1, WorkflowOrder = 1
WHERE DisclosureStatus = 'Draft'
GO

UPDATE tblDMSDisclosureStatus
SET CPIDiscStatus = 1
WHERE DisclosureStatus = 'Submitted'
GO

IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionKey = 'DMS' AND OptionSubKey = 'IsESignatureOn')
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('DMS', 'IsESignatureOn', 'yes', 'yes/no? is dms electronic signature on? This will replace inventor initial-date requirement', null, null, GETDATE(), GETDATE())
END
GO
/* ty 20240116 The End */

/* ethan 20240117 begin*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                       PROCEDURE [dbo].[procWebTmkTrademarkPrintScreen]
	(	@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @PrintClassGoods bit = 1
		, @PrintKeywords bit = 1
		, @PrintAssignments bit = 1
		, @PrintConflicts bit = 1
		, @PrintGenDocs bit = 1
		, @PrintCosts bit = 1
		, @PrintDesCountries bit = 1
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @PrintActions bit = 1
		, @PrintActionsAll bit = 1
		, @PrintDueDateRemarks bit=0
		, @PrintRelatedMatter bit = 1
		, @PrintRelatedPatent bit = 1
		, @PrintRelatedCases bit = 1
		, @PrintRelatedSearchRequest bit = 1
		, @PrintProducts bit = 0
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

	DECLARE @FamilyNumberOn AS bit
	IF EXISTS(SELECT 1 FROM [tblPubOptions] [o] WITH (NoLock)
			WHERE ([o].[OptionKey] = 'TMS') 
				AND ([o].[OptionSubKey] = 'IsFamilyNumberOn') 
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

	DECLARE @t TABLE ([Id] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([Id])
	SELECT DISTINCT [tm].[TmkId]
	FROM [tblTmkTrademark] [tm] WITH (NOLOCK)
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [tm].[TmkId] = [t].[Id]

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

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY Tmk_CaseNumber, Tmk_CountryName, Tmk_SubCase) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY Tmk_CaseNumber, Tmk_CountryName, Tmk_SubCase ORDER BY
				MainTable.Tmk_CaseNumber, MainTable.Tmk_CountryName, MainTable.Tmk_SubCase
				, Act_TmkId desc, Con_TmkId  desc, Cost_TmkId  desc, RelTmk_TmkId desc, RelPat_TmkId  desc, Rel_TmkId  desc, RelSR_TmkId desc, Ass_TmkId  desc, Gen_TmkId  desc, Cf_TmkId  desc, Img_LinkId desc, Map_TmkId  desc
				, Act_OrderOfEntry, Con_OrderOfEntry, Cost_OrderOfEntry, RelTmk_OrderOfEntry, RelPat_OrderOfEntry, Rel_OrderOfEntry, RelSR_OrderOfEntry, Ass_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Map_Country) AS DATA_OrderOfEntry, *
	FROM
	-- 0 tblTmkTrademark
	(SELECT [tm].[TmkId] AS Tmk_TmkId, [tm].[CaseNumber] AS Tmk_CaseNumber, [tm].[Country] AS Tmk_Country, [c].[CountryName] AS Tmk_CountryName, [tm].[SubCase] AS Tmk_SubCase
		, [tm].[CaseType] AS Tmk_CaseType, [tm].[MarkType] AS Tmk_MarkType, [tm].[TrademarkName] AS Tmk_TrademarkName
		, [a1].[Attorney] AS Tmk_Attorney1, [a2].[Attorney] AS Tmk_Attorney2, [a3].[Attorney] AS Tmk_Attorney3, [a4].[Attorney] AS Tmk_Attorney4, [a5].[Attorney] AS Tmk_Attorney5
		, [Tmk_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, [Tmk_Owners] = LEFT(STUFF((SELECT ( '; ' + [o].[Owner] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID] 
                           WHERE [to].[TmkID] = [tm].[TmkId]
                           ORDER BY [to].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [Tmk_OwnerNames] = LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID] 
                           WHERE [to].[TmkID] = [tm].[TmkId]
                           ORDER BY [to].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [cl].[Client] AS Tmk_Client, [cl].[ClientName] AS Tmk_ClientName, [tm].[ClientRef] AS Tmk_ClientRef
		, [a].[Agent] AS Tmk_Agent, [a].[AgentName] AS Tmk_AgentName, [tm].[AgentRef] AS Tmk_AgentRef
		, [tm].[TrademarkStatus] AS Tmk_TrademarkStatus, [tm].[TrademarkStatusDate] AS Tmk_TrademarkStatusDate
		, [tm].[IntentToUse] AS Tmk_IntentToUse
		, [tm].[AllowanceDate] AS Tmk_AllowanceDate, [tm].[PriNumber] AS Tmk_PriNumber, [tm].[PriDate] AS Tmk_PriDate
		, [tm].[AppNumber] AS Tmk_AppNumber, [tm].[FilDate] AS Tmk_FilDate
		, [tm].[PubDate] AS Tmk_PubDate, [tm].[PubNumber] AS Tmk_PubNumber
		, [tm].[RegDate] AS Tmk_RegDate, [tm].[RegNumber] AS Tmk_RegNumber
		, [tm].[LastRenewalDate] AS Tmk_LastRenewalDate, [tm].[NextRenewalDate] AS Tmk_NextRenewalDate
		, [tm].LastRenewalNumber AS Tmk_LastRenewalNumber
		, [tm].[MatterNumber] AS Tmk_MatterNumber
		, [tm].[ParentAppNumber] AS Tmk_ParentAppNumber
		, [tm].[ParentFilDate] AS Tmk_ParentFilDate
		, CASE	WHEN @PrintRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([tm].[Remarks],''), 32767),ISNULL([tm].[Remarks],'')) 
		  END AS [Tmk_Remarks]
		, [tm].[OldCaseNumber] AS Tmk_OldCaseNumber, [tm].[RespOffice] AS Tmk_RespOffice,[tm].Storage AS Tmk_Storage
		, [tm].OtherReferenceNumber AS Tmk_OtherReferenceNumber
		, [tm].[CreatedBy] AS Tmk_CreateBy, [tm].[LastUpdate] AS Tmk_LastUpdate, [tm].[DateCreated] AS Tmk_DateCreated, [tm].[UpdatedBy] AS Tmk_UpdatedBy
		, [Tmk_ClassGoods] = CASE WHEN @PrintClassGoods <> 0 THEN IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([tm].[TmkId]), 32767), dbo.fnTmkGetClassGoods([tm].[TmkId]))  ELSE '' END 
		, [Tmk_Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
					LEFT(STUFF((SELECT ( '; ' + [k].[Keyword] )
					FROM [tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [k].[TmkId] = [tm].[TmkId]
					ORDER BY [k].[Keyword]
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				ELSE '' END
		, [Tmk_Products] = CASE WHEN @PrintProducts <> 0 THEN
								LEFT(STUFF((SELECT ( '; ' + [pp].[ProductName] )
								FROM [tblTmkProduct] [p] WITH (NOLOCK)
								INNER JOIN tblPrdProduct pp WITH (NOLOCK) ON p.ProductId = pp.ProductId
								WHERE [p].[TmkId] = [tm].[Tmkid]
        						ORDER BY [p].[OrderOfEntry]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_DesCountries] = CASE WHEN @PrintDesCountries <> 0 THEN IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetDesCountries([tm].[TmkId], 0), 32767), dbo.fnTmkGetDesCountries([tm].[TmkId], 0)) ELSE '' END 
		, [Tmk_DefaultImage] = CASE When exists(SELECT [fd].DataKeyValue FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='T' AND [fd].DataKey='TmkId' AND fd.DataKeyValue=tm.TmkId AND [doc].IsDefault=1) THEN 
		(SELECT TOP 1 [fl].DocFileName FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='T' AND [fd].DataKey='TmkId' AND fd.DataKeyValue=tm.TmkId AND [doc].IsDefault=1) Else null END
		, [Tmk_Actions] = CASE WHEN (@PrintActions <> 0 OR @PrintActionsAll <> 0) AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([act].[Act_ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(act.Act_DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_DueDateAttorneyName,'')
								+ @FieldDelimiter+' '+ISNULL(FORMAT(act.Act_DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_Responsible,'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
									ELSE @FieldDelimiter+' ' + ISNULL([act].[Act_Remarks],'') END
								)
								FROM ( 
								SELECT [dd].[DDId] AS Act_DDId, [ad].[TmkId] AS Act_TmkId
								, [dd].[ActionDue] AS Act_ActionDue, [dd].[DueDate] AS Act_DueDate, [dd].[Indicator] AS Act_Indicator
								, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName, [dd].[DateTaken] AS Act_DateTaken
								, [dd].[Remarks] AS Act_Remarks, [a].[Attorney] as Act_Responsible
								FROM @t [t]
								INNER JOIN [tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[TmkId] = [t].[Id]
								INNER JOIN [tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
								LEFT JOIN [tblAttorney] [a] WITH (NOLOCK) ON [a].AttorneyID = [ad].ResponsibleID
								left join tblAttorney atty WITH (NOLOCK) on dd.AttorneyID=atty.AttorneyID
								WHERE 
								(@PrintActions <> 0 AND @PrintActionsAll = 0 AND [dd].[DateTaken] IS NULL) OR @PrintActionsAll <> 0
								) AS act 
								WHERE [act].[Act_TmkID] = [tm].[TmkId]
								ORDER BY [act].[Act_DueDate], [act].[Act_ActionDue]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_Assignments] = CASE WHEN @PrintAssignments <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ass].[Ass_AssignmentFrom],'') 
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_AssignmentTo,'')
								+ ISNULL(FORMAT(ass.Ass_AssignmentDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_AssignmentStatus,'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_Reel,'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_Frame,'')
								)
								FROM ( 
								SELECT [a].[HistoryId] AS Ass_HID, [a].[TmkId] AS Ass_TmkID, [a].[AssignmentFrom] AS Ass_AssignmentFrom, [a].[AssignmentTo] AS Ass_AssignmentTo, [a].[AssignmentDate] AS Ass_AssignmentDate
								, [a].[Reel] AS Ass_Reel, [a].[Frame] AS Ass_Frame, [a].[AssignmentStatus] AS Ass_AssignmentStatus
								FROM @t [t]
								INNER JOIN [tblTmkAssignmentHistory] [a] WITH (NOLOCK) ON [a].[TmkId] = [t].[Id]
								WHERE (@PrintAssignments <> 0)
									--
								) AS ass 
								WHERE [ass].[Ass_TmkID] = [tm].[TmkId]
								ORDER BY [ass].[Ass_AssignmentDate], [ass].[Ass_AssignmentFrom], [ass].[Ass_AssignmentTo]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_Conflicts] = CASE WHEN @PrintConflicts <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(con.Con_OtherParty,'') 
								+@FieldDelimiter+' '+ ISNULL(con.Con_OtherPartyMark,'')
								)
								FROM ( 
								SELECT [co].[ConflictId] AS Con_ConflictId, [co].[TmkId] AS Con_TmkId, [co].[OtherParty] AS Con_OtherParty, [co].[OtherPartyMark] AS Con_OtherPartyMark
								FROM @t [t]
								INNER JOIN [tblTmkConflict] [co] WITH (NOLOCK) ON [co].[TmkId] = [t].[Id]
								) AS con 
								WHERE [con].[Con_TmkId] = [tm].[TmkId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_CostTrackings] = CASE WHEN @PrintCosts <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ct].[Cost_CostType],'')
								+@FieldDelimiter+' '+ ISNULL([ct].[Cost_InvoiceNumber],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT([ct].[Cost_InvoiceDate],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_PayDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_NetCost,@SettingCurrencyFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT [ct].[CostTrackId] AS Cost_CostTrackId, [ct].[TmkId] AS Cost_TmkId, [ct].[CostType] AS Cost_CostType, [ct].[PayDate] AS Cost_PayDate, [ct].[NetCost] AS Cost_NetCost
								, [ct].InvoiceNumber AS Cost_InvoiceNumber
								, [ct].[InvoiceDate] As Cost_InvoiceDate
								FROM @t [t]
								INNER JOIN [tblTmkCostTracking] [ct] WITH (NOLOCK) ON [ct].[TmkId] = [t].[Id]
								INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [ct].[TmkId] = [tm].[TmkId]
								cross apply ( values(
								cast(case  when @IsLimitedUserT=1 Then 1
								when [tm].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
								) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
								WHERE (@PrintCosts <> 0 and [xa].[isLimitedUser] = 0)
								) AS ct
								WHERE ct.[Cost_TmkId] = [tm].[TmkId]
        						Order by ct.Cost_PayDate, ct.Cost_CostType
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].Id AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = tm.TmkId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rm].[Rel_CaseNumberSubCase],'') 
								+@FieldDelimiter+' '+ ISNULL(rm.Rel_MatterType,'')
								+@FieldDelimiter+' '+ ISNULL(rm.Rel_MatterTitle,'')
								)
								FROM ( 
								SELECT CASE [m].[SubCase] 
								WHEN '' THEN [m].[CaseNumber] 
								ELSE [m].[CaseNumber] + '/' + [m].[SubCase] END AS [Rel_CaseNumberSubCase]
								, [m].[MatterType] AS Rel_MatterType, [m].[MatterTitle] AS Rel_MatterTitle
								, [mp].[MatId] AS Rel_MatID, [tm].[TmkId] AS Rel_TmkID
								FROM @t [t]
								INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [tm].[TmkId] = [t].[Id]
								INNER JOIN [tblGMMatterTrademark] [mp] WITH (NOLOCK) ON [mp].[CaseNumber] = [tm].[CaseNumber]
								INNER JOIN [tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
								) AS rm 
								WHERE [rm].[Rel_TmkID] = [tm].[TmkId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_RelatedPatents] = CASE WHEN @PrintRelatedPatent <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rp].[RelPat_CaseNumber],'') 
								+@FieldDelimiter+' '+ ISNULL(rp.RelPat_Country,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelPat_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelPat_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelPat_Title,'')
								)
								FROM ( 
								Select [rp].TmkId AS RelPat_TmkId, ca.CaseNumber AS RelPat_CaseNumber, ca.Country AS RelPat_Country, ca.SubCase AS RelPat_SubCase, ca.CaseType AS RelPat_CaseType, ca.AppTitle AS RelPat_Title
								FROM @t [t]
								INNER JOIN dbo.tblPatRelatedTrademark rp WITH (NOLOCK) ON [rp].[TmkId] = [t].[Id]
								INNER JOIN dbo.tblPatCountryApplication ca WITH (NOLOCK) ON [rp].[AppId] = [ca].[AppId]
								) AS rp
								WHERE [rp].[RelPat_TmkId] = [tm].[TmkId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_RelatedTrademarks] = CASE WHEN @PrintRelatedCases <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rp].RelTmk_CaseNumber,'') 
								+@FieldDelimiter+' '+ ISNULL(rp.RelTmk_Country,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelTmk_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelTmk_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelTmk_TrademarkStatus,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelTmk_TrademarkName,'')
								)
								FROM ( 
								Select [rt].TmkId AS RelTmk_TmkId, tmk.CaseNumber AS RelTmk_CaseNumber, tmk.Country AS RelTmk_Country, tmk.SubCase AS RelTmk_SubCase, tmk.CaseType AS RelTmk_CaseType, tmk.TrademarkStatus AS RelTmk_TrademarkStatus, tmk.TrademarkName AS RelTmk_TrademarkName
								, ROW_NUMBER() OVER(PARTITION BY [rt].[TmkId] ORDER BY tmk.CaseNumber, tmk.Country, tmk.SubCase) AS RelTmk_OrderOfEntry
								FROM @t [t]
								INNER JOIN dbo.[tblTmkRelatedTrademark] rt WITH (NOLOCK) ON [rt].[TmkId] = [t].[Id]
								INNER JOIN dbo.tblTmkTrademark tmk WITH (NOLOCK) ON [rt].[RelatedTmkId] = [tmk].[TmkId]
								) AS rp
								WHERE [rp].[RelTmk_TmkId] = [tm].[TmkId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_RelatedSearchRequests] = CASE WHEN @PrintRelatedSearchRequest <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([rp].RelSR_CaseNumber,'') 
								+@FieldDelimiter+' '+ ISNULL(rp.RelSR_MarkName,'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelSR_Requestor,'')
								+ ISNULL(FORMAT(rp.RelSR_DateRequested,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(rp.RelSR_ClearanceStatus,'')
								)
								FROM ( 
								Select [rt].TmkId AS RelSR_TmkId, c.CaseNumber AS RelSR_CaseNumber, c.MarkName AS RelSR_MarkName, c.Requestor AS RelSR_Requestor, c.DateRequested AS RelSR_DateRequested, C.ClearanceStatus AS RelSR_ClearanceStatus
								, ROW_NUMBER() OVER(PARTITION BY [rt].[TmkId] ORDER BY c.CaseNumber) AS RelSR_OrderOfEntry
								FROM @t [t]
								INNER JOIN [dbo].[tblTmcRelatedTrademark] [rt] WITH (NOLOCK) ON [rt].[TmkId] = [t].[Id]
								INNER JOIN [tblTmcClearance] c WITH (NOLOCK) ON rt.[TmcID] = c.[TmcID]
								) AS rp
								WHERE [rp].[RelSR_TmkId] = [tm].[TmkId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].[Id] As Gen_TmkId, 'Letter' AS Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK)  ON logDtl.DataKeyValue = [t].[Id] 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock)  ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'TmkId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'T') 
								Union
								Select [t].[Id] As Gen_TmkId, 'Quick Email' AS Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'TmkId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupId = logLookup.CodeId
								Where (logMain.SystemType = 'T') 
								Union
								Select [t].[Id] As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'TmkId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'T') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE gd.Gen_TmkId = [tm].[TmkId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_CustomFieldsLabel] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([ColumnLabel],''))
								FROM [dbo].[tblSysCustomFieldSetting] [i] WITH (NOLOCK) 
								WHERE TableName = 'tblTmkTrademark' AND [Visible] = 1
								Order by OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Tmk_CustomFields] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + 
								CASE WHEN Cf_DataType = 'String' THEN 
								ISNULL([cfs].[Cf_ColumnValue],'')
									WHEN Cf_DataType = 'Date' THEN ISNULL(FORMAT(convert(datetime2, [cfs].[Cf_ColumnValue]),@SettingDateFormat,@SettingLanguageCode),'')
									WHEN Cf_DataType = 'Boolean' THEN IIF(ISNULL(convert(bit ,[cfs].[Cf_ColumnValue]),'') <> 0, 'Yes','No')
									END
								)
								FROM ( 
								SELECT unpvt.TmkId AS Cf_TmkId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
								, ROW_NUMBER() OVER(PARTITION BY [unpvt].[TmkId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
								[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
								INNER JOIN
								(SELECT TmkId, [ColumnName], [ColumnValue]  
								FROM   
								(SELECT TmkId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
								, convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6, convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10,convert(varchar(max), CustomField11) as CustomField11,convert(varchar(max), CustomField12) as CustomField12
								FROM [tblTmkTrademark] WITH (NOLOCK) WHERE TmkId in (SELECT TmkId FROM @t)) p  
								UNPIVOT  
								([ColumnValue] FOR [ColumnName] IN   
								(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6, CustomField7, CustomField8, CustomField9,  CustomField10, CustomField11, CustomField12)  
								)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblTmkTrademark' AND Visible = 1 AND @PrintCustomFields = 1
								) AS cfs
								WHERE cfs.Cf_TmkId = [tm].[TmkId]
								Order by cfs.Cf_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [tm].[TmkId] = [t].[Id]
	INNER JOIN [tblTmkCountry] [c] WITH (NOLOCK) ON [tm].[Country] = [c].[Country]
	LEFT JOIN [tblClient] [cl]WITH (NOLOCK) ON [tm].[ClientID] = [cl].[ClientID]
	--LEFT JOIN tblTmkOwner [to] WITH (NOLOCK) ON [tm].[TmkId] = [to].[TmkID]
	--LEFT JOIN [tblOwner] [o] WITH (NOLOCK) ON [to].[OwnerID] = [o].[OwnerID]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [tm].[AgentID] = [a].[AgentID]
	LEFT JOIN [tblAttorney] [a1] WITH (NOLOCK) ON [tm].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [tblAttorney] [a2] WITH (NOLOCK) ON [tm].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [tblAttorney] [a3] WITH (NOLOCK) ON [tm].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [tblAttorney] [a4] WITH (NOLOCK) ON [tm].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [tblAttorney] [a5] WITH (NOLOCK) ON [tm].[Attorney5ID] = [a5].[AttorneyID]
	cross apply ( values(
		cast(case  when @IsLimitedUserT=1 Then 1
		when [tm].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
	) AS MainTable

	LEFT JOIN
	(select DATA_TmkID = CASE WHEN Act_TmkId IS NOT null THEN Act_TmkId
							WHEN Ass_TmkId IS NOT null THEN Ass_TmkId
							WHEN Con_TmkId IS NOT null THEN Con_TmkId
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
							WHEN Cost_TmkId IS NOT null THEN Cost_TmkId
							WHEN Rel_TmkId IS NOT null THEN Rel_TmkId
							WHEN Gen_TmkId IS NOT null THEN Gen_TmkId
							WHEN RelPat_TmkId IS NOT null THEN RelPat_TmkId
							WHEN RelTmk_TmkId IS NOT null THEN RelTmk_TmkId
							WHEN RelSR_TmkId IS NOT null THEN RelSR_TmkId
							WHEN Map_TmkId IS NOT null THEN Map_TmkId
							WHEN Cf_TmkId IS NOT null THEN Cf_TmkId
					 END
	, * from

	-- 2 Actions
	(SELECT [dd].[DDId] AS Act_DDId, [ad].[TmkId] AS Act_TmkId
		, [dd].[ActionDue] AS Act_ActionDue, [dd].[DueDate] AS Act_DueDate, [dd].[Indicator] AS Act_Indicator
		, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName, [dd].[DateTaken] AS Act_DateTaken
		, [dd].[Remarks] AS Act_Remarks, [a].[Attorney] as Act_Responsible
		, ISNULL(ic.value, '#ffffff') AS Act_IndicatorColor
		, ROW_NUMBER() OVER(PARTITION BY [ad].[TmkId] ORDER BY [dd].[DueDate] ASC, [dd].[ActionDue]) AS Act_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[TmkId] = [t].[Id]
	INNER JOIN [tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
	LEFT JOIN [tblAttorney] [a] WITH (NOLOCK) ON [a].AttorneyID = [ad].ResponsibleID
	left join tblAttorney atty WITH (NOLOCK) on dd.AttorneyID=atty.AttorneyID
	WHERE 
	((@PrintActions <> 0 AND @PrintActionsAll = 0 AND [dd].[DateTaken] IS NULL) 
	OR @PrintActionsAll <> 0) AND @ElementOutput<>1
	) AS Actions

	FULL OUTER JOIN

	-- 3 Assignments
	(SELECT [a].[HistoryId] AS Ass_HId, [a].[TmkId] AS Ass_TmkId
		, [a].[AssignmentFrom] AS Ass_AssignmentFrom, [a].[AssignmentTo] AS Ass_AssignmentTo
		, [a].[AssignmentDate] AS Ass_AssignmentDate, [a].[Reel] AS Ass_Reel, [a].[Frame] AS Ass_Frame, [a].[AssignmentStatus] AS Ass_AssignmentStatus
		, [Ass_ReelFrame] = [a].[Reel] + case when isnull([a].[Frame], '') = '' then '' else '/' + [a].[Frame] end
		, ROW_NUMBER() OVER(PARTITION BY [a].[TmkId] ORDER BY [a].[AssignmentDate], [a].[AssignmentFrom], [a].[AssignmentTo], [a].[Reel], [a].[Frame]) AS Ass_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [tblTmkAssignmentHistory] [a] WITH (NOLOCK) ON [a].[TmkId] = [t].[Id]
	WHERE (@PrintAssignments <> 0) AND @ElementOutput<>1
	) AS Assignments

	ON 1=0
	FULL OUTER JOIN

	-- 4 Conflict/Oppositions
	(SELECT [co].[ConflictId] AS Con_ConflictId, [co].[TmkId] AS Con_TmkId, [co].[OtherParty] AS Con_OtherParty, [co].[OtherPartyMark] AS Con_OtherPartyMark
	, ROW_NUMBER() OVER(PARTITION BY [co].[TmkId] ORDER BY [co].[OtherParty], [co].[OtherPartyMark]) AS Con_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmkConflict] [co] WITH (NOLOCK) ON [co].[TmkId] = [t].[Id]
	WHERE (@PrintConflicts <> 0) AND @ElementOutput<>1
	) AS Conflicts

	ON 1=0
	FULL OUTER JOIN

	-- 5 Images		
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
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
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
		--INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id	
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
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

	ON 1=0
	FULL OUTER JOIN

	-- 6 Cost Information
	(SELECT *, MAX(Cost_OrderOfEntry) OVER(PARTITION BY Cost_TmkId) AS Cost_MaxOrderOfEntry
		, SUM([Cost_NetCost]) OVER(PARTITION BY Cost_TmkId) AS Cost_SumNetCost
	FROM
	(SELECT [ct].[CostTrackId] AS Cost_CostTrackId, [ct].[TmkId] AS Cost_TmkId, [ct].[CostType] AS Cost_CostType, [ct].[PayDate] AS Cost_PayDate, [ct].[NetCost] AS Cost_NetCost
	, [ct].InvoiceNumber AS Cost_InvoiceNumber
	, [ct].[InvoiceDate] As Cost_InvoiceDate
	, ROW_NUMBER() OVER(PARTITION BY [ct].[TmkId] ORDER BY [ct].[PayDate], [ct].[CostType]) AS Cost_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmkCostTracking] [ct] WITH (NOLOCK) ON [ct].[TmkId] = [t].[Id]
	INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [ct].[TmkId] = [tm].[TmkId]
	cross apply ( values(
		cast(case  when @IsLimitedUserT=1 Then 1
		when [tm].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
	WHERE (@PrintCosts <> 0 and [xa].[isLimitedUser] = 0) AND @ElementOutput<>1
	) AS Costs
	) AS CostTrackingTable
	ON 1=0
	FULL OUTER JOIN

	-- 7 Related Matter		- tblGMMatterPatent
	(SELECT CASE [m].[SubCase] 
			WHEN '' THEN [m].[CaseNumber] 
			ELSE [m].[CaseNumber] + '/' + [m].[SubCase] END AS [Rel_CaseNumberSubCase]
		, [m].[MatterType] AS Rel_MatterType, [m].[MatterTitle] AS Rel_MatterTitle
		, [mp].[MatId] AS Rel_MatId, [mp].[TmkId] AS Rel_TmkId
		, [mp].[CaseNumber] AS Rel_CaseNumber, [mp].[Country] AS Rel_Country, [mp].[SubCase] AS Rel_SubCase
		, ROW_NUMBER() OVER(PARTITION BY [mp].[TmkId] ORDER BY [m].[CaseNumber], [m].[SubCase], [m].[MatterType], [m].[MatterTitle]) AS Rel_OrderOfEntry
	FROM @t [t]
	--INNER JOIN [tblTmkTrademark] [tm] WITH (NOLOCK) ON [tm].[TmkId] = [t].[Id]
	INNER JOIN [tblGMMatterTrademark] [mp] WITH (NOLOCK) ON [mp].[TmkId] = [t].[Id]
	INNER JOIN [tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
	WHERE (@PrintRelatedMatter <> 0) AND @ElementOutput<>1
	) AS RelatedMatter

	ON 1=0
	FULL OUTER JOIN

	-- 8 Generated Docs
	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_TmkId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(Select [t].[Id] As Gen_TmkId, 'Letter' AS Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK)  ON logDtl.DataKeyValue = [t].[Id] 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock)  ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'TmkId') 
			  LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'T') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].[Id] As Gen_TmkId, 'Quick Email' AS Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'TmkId') 
			  LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupId = logLookup.CodeId
			Where (logMain.SystemType = 'T') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].[Id] As Gen_Id, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[Id] And (logMain.DataKey = 'TmkId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'T') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0
	FULL OUTER JOIN

	--9 Related Patent
	(Select [rp].TmkId AS RelPat_TmkId, ca.CaseNumber AS RelPat_CaseNumber, ca.Country AS RelPat_Country, ca.SubCase AS RelPat_SubCase, ca.CaseType AS RelPat_CaseType, ca.AppTitle AS RelPat_Title
	, ROW_NUMBER() OVER(PARTITION BY [rp].[TmkId] ORDER BY ca.CaseNumber, ca.Country, ca.SubCase) AS RelPat_OrderOfEntry
	FROM @t [t]
	INNER JOIN dbo.tblPatRelatedTrademark rp WITH (NOLOCK) ON [rp].[TmkId] = [t].[Id]
	INNER JOIN dbo.tblPatCountryApplication ca WITH (NOLOCK) ON [rp].[AppId] = [ca].[AppId]
	WHERE (@PrintRelatedPatent <> 0) AND @ElementOutput<>1
	) AS RelatedPatent
	ON 1=0
	FULL OUTER JOIN

	(Select [rt].TmkId AS RelTmk_TmkId, tmk.CaseNumber AS RelTmk_CaseNumber, tmk.Country AS RelTmk_Country, tmk.SubCase AS RelTmk_SubCase, tmk.CaseType AS RelTmk_CaseType, tmk.TrademarkStatus AS RelTmk_TrademarkStatus, tmk.TrademarkName AS RelTmk_TrademarkName
	, ROW_NUMBER() OVER(PARTITION BY [rt].[TmkId] ORDER BY tmk.CaseNumber, tmk.Country, tmk.SubCase) AS RelTmk_OrderOfEntry
	FROM @t [t]
	INNER JOIN dbo.[tblTmkRelatedTrademark] rt WITH (NOLOCK) ON [rt].[TmkId] = [t].[Id]
	INNER JOIN dbo.tblTmkTrademark tmk WITH (NOLOCK) ON [rt].[RelatedTmkId] = [tmk].[TmkId]
	WHERE (@PrintRelatedCases <> 0) AND @ElementOutput<>1
	) AS RelatedCases
	ON 1=0
	FULL OUTER JOIN

	(Select [rt].TmkId AS RelSR_TmkId, c.CaseNumber AS RelSR_CaseNumber, c.MarkName AS RelSR_MarkName, c.Requestor AS RelSR_Requestor, c.DateRequested AS RelSR_DateRequested, C.ClearanceStatus AS RelSR_ClearanceStatus
	, ROW_NUMBER() OVER(PARTITION BY [rt].[TmkId] ORDER BY c.CaseNumber) AS RelSR_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblTmcRelatedTrademark] [rt] WITH (NOLOCK) ON [rt].[TmkId] = [t].[Id]
	INNER JOIN [tblTmcClearance] c WITH (NOLOCK) ON rt.[TmcID] = c.[TmcID]
	WHERE (@PrintRelatedSearchRequest <> 0) AND @ElementOutput<>1
	) AS RelatedSearchRequests
	ON 1=0
	FULL OUTER JOIN

	(Select TmkId AS Map_TmkId, Country AS Map_Country
	, Count(Country) AS Map_Count
	FROM
	(
	SELECT [tmk].TmkId, Left(tmkmap.Country,2) AS Country
	FROM @t [t]
	INNER JOIN dbo.tblTmkTrademark tmk WITH (NOLOCK) ON [tmk].[TmkId] = [t].[Id]
	INNER JOIN dbo.tblTmkTrademark tmkmap WITH (NOLOCK) ON [tmkmap].[CaseNumber] = [tmk].[CaseNumber] Or [tmkmap].[TrademarkName] = [tmk].[TrademarkName]
	WHERE (@PrintMap <> 0) AND @ElementOutput<>1
	) AS MapTable
	Group By TmkId, Country
	) AS TrademarkMap

	ON 1=0

	FULL OUTER JOIN

	--10 Custom Fields
	(SELECT unpvt.TmkId AS Cf_TmkId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
, ROW_NUMBER() OVER(PARTITION BY [unpvt].[TmkId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
INNER JOIN
(SELECT TmkId, [ColumnName], [ColumnValue]  
FROM   
   (SELECT TmkId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
   , convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10,convert(varchar(max), CustomField11) as CustomField11,convert(varchar(max), CustomField12) as CustomField12
   FROM [tblTmkTrademark] WITH (NOLOCK) WHERE TmkId in (SELECT TmkId FROM @t)) p  
UNPIVOT  
   ([ColumnValue] FOR [ColumnName] IN   
      (CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6, CustomField7, CustomField8, CustomField9,  CustomField10, CustomField11, CustomField12)  
)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblTmkTrademark' AND Visible = 1 AND @PrintCustomFields = 1 AND @ElementOutput<>1
) AS CustomFields

		ON 1=0
	) AS SubTable
	ON MainTable.Tmk_TmkID = SubTable.DATA_TmkID
	) AS DataTable
GO
/* ethan 20240117 end */

/* ronald 20240118*/
ALTER   PROCEDURE [dbo].[procSysQuickDocket]
	(
		 @SystemTypes varchar(50) = null	
		, @ActiveSwitch varchar(1) = null			-- 1 Active, 0 Inactive, 2 All
		, @OfficeAction varchar(1) = null			-- 1 yes, 0 no, 2 All
		, @RespOffice nvarchar(max) = null
		, @FromDueDate datetime = null, @ToDueDate datetime = null
		, @ActionType nvarchar(max) = null
		, @FromBaseDate datetime = null, @ToBaseDate datetime = null
		, @ActionDue nvarchar(100) = null
		, @Responsible nvarchar(10) = null
		, @Attorney nvarchar(max) = null
		, @IndicatorOp varchar(2) = null, @Indicator nvarchar(max) = null
		, @CaseNumber nvarchar(30) = null
		, @CountryOp varchar(2) = null, @Country varchar(10) = null
		, @CaseType varchar(10) = null
		, @Client nvarchar(max)=  null, @ClientRef nvarchar(50) = null
		, @Title nvarchar(255) = null
		, @Owner nvarchar(10) = null
		, @Agent nvarchar(10) = null		
		, @FromInstrxDate datetime = null, @ToInstrxDate datetime = null
		, @FromInstructionDate datetime = null, @ToInstructionDate datetime = null   --dedocket
		, @DeDocketInstruction nvarchar(45) = null
		, @DeDocketInstructedBy nvarchar(20) = null
	    , @DeDocketInstructionOnly bit = 0, @DeDocketUninstructedOnly bit = 0, @DeDocketInstrCompleted  bit = 0
		, @DeDocketUninstructedSwitch  bit = 0
		, @StatusOp varchar(2) = null
		, @Status nvarchar(15)=null
		, @FilterAtty nvarchar(50) = null	
	
		, @SortCol varchar(100) = null, @SortOrder varchar(5) = ''
		, @MaximumRows int = 10, @StartRowIndex int = 0
		, @TargetData varchar(5)  = 'lst'
		, @InBehalfOf varchar(256)=null
		, @Delegated  bit = 0
		, @TrackOne  bit = 0
		, @PODocketed  bit = 0
		, @RowCount int = 0 Output
)
AS

	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0
	Declare @IsDMS_On bit = 0
	Declare @IsRTS_On bit = 0
	Declare @IsTL_On bit = 0
	Declare @IsAMS_On bit = 0
	Declare @IsSearch_DueDateLog bit = 0
	
	Declare @AttorneyIDs varchar(max)
	Declare @ClientIDs varchar(max)
	Declare @ResponsibleID int = 0
	Declare @OwnerID int = 0
	Declare @AgentID int = 0

	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	-- to cover whole day
	if @ToInstrxDate is not null set @ToInstrxDate = dateadd(ms,-3, DATEADD (day,1,DATEADD(dd, DATEDIFF(dd,0,@ToInstrxDate), 0)))
	if @ToInstructionDate is not null set @ToInstructionDate = dateadd(ms,-3, DATEADD (day,1,DATEADD(dd, DATEDIFF(dd,0,@ToInstructionDate), 0)))

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0
		If Charindex('|L|', @SystemTypes) > 0 Set @IsRTS_On = 1 Else Set @IsRTS_On = 0
		If Charindex('|M|', @SystemTypes) > 0 Set @IsTL_On = 1 Else Set @IsTL_On = 0
		If Charindex('|D|', @SystemTypes) > 0 Set @IsDMS_On = 1 Else Set @IsDMS_On = 0
		If Charindex('|A|', @SystemTypes) > 0 Set @IsAMS_On = 1 Else Set @IsAMS_On = 0
	End
	
	Declare @AttorneyFilter1 bit
	Declare @AttorneyFilter2 bit
	Declare @AttorneyFilter3 bit 
	Declare @AttorneyFilter4 bit 
	Declare @AttorneyFilter5 bit 
	Declare @AttorneyFilterR bit 
	Declare @AttorneyFilterD bit 
    Declare @RespOfficePat2Filter varchar(max)

	Set @FilterAtty = ',' + @FilterAtty + ','
	Set @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%|A1|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%|A2|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%|A3|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%|A4|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%|A5|%' THEN 1 ELSE 0 END
	Set @AttorneyFilterR = CASE WHEN @FilterAtty LIKE '%|AR|%' THEN 1 ELSE 0 END
	Set @AttorneyFilterD = CASE WHEN @FilterAtty LIKE '%|AD|%' THEN 1 ELSE 0 END

	Declare @PatTitleOnCtryApp bit=0
    If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsPatCtryAppTitle_ON' And OptionValue='yes') 
       Set @PatTitleOnCtryApp=1

    Declare @IsDeDocketOn bit=0
    If Exists(Select 1 From tblPubOptions Where  OptionKey = 'General' And OptionSubKey = 'IsDeDocketOn' And OptionValue='yes') 
       Set @IsDeDocketOn=1

	Set @StatusOp = IsNull(@StatusOp, '=')
	Set @CountryOp = IsNull(@CountryOp, '=')
	Set @IndicatorOp = IsNull(@IndicatorOp, '=')
	Set @SortCol = IsNull(@SortCol, '')
	If @SortCol = '' Set @SortCol = 'DueDate'

	If IsNull(@RespOffice,'') > '' Set @RespOffice = '|' + @RespOffice + '|'	
	
	If Not (@FromInstrxDate Is Null And @ToInstrxDate Is Null) Set @IsSearch_DueDateLog = 1
	if @ToInstrxDate Is Not Null Set @ToInstrxDate = DateAdd(s, 86399, @ToInstrxDate)

	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 

	If Not (@ResponsibleID Is Null) 
		SELECT @ResponsibleID = AttorneyID From tblAttorney Where Attorney = @Responsible

	If Not (@Client Is Null) 
	    Select @ClientIDs = '|' + String_Agg(ClientId,'|') + '|' from tblClient where @Client Like '%|' + Client + '|%' 

	If Not (@Owner Is Null) 
		SELECT @OwnerID = OwnerID From tblOwner Where Owner = @Owner

	If Not (@Agent Is Null) 
		SELECT @AgentID = AgentID From tblAgent Where Agent = @Agent

	Set NoCount ON
	
	Create Table #tmpQD (RowID int IDENTITY, [System] nvarchar(1), DDId int, SortColumnDate datetime, SortColumnText nvarchar(50))
	
	-- scheduled run using a common user
	If @InBehalfOf is not null and @InBehalfOf <> ''
	Begin
	    Declare @HasRespOfficeOn bit
		Declare @HasEntityFilterOn bit

	   if exists(Select 1 From tblCPiUsers Where UserName=@InBehalfOf and EntityFilterType <> 0)  
	      Set @HasEntityFilterOn=1
       if exists(Select 1 From tblCPiSystems Where IsRespOfficeOn=1)
	      Set @HasRespOfficeOn=1

       if @HasEntityFilterOn=1 or @HasRespOfficeOn=1
	      exec procSysSetSession @UserName = @InBehalfOf, @HasRespOfficeOn=@HasRespOfficeOn,@HasEntityFilterOn=@HasEntityFilterOn
	End

    Declare @EntityFilterType char(1)
	Declare @EntityFilter varchar(max)

	Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)
	Set @EntityFilter = cast(SESSION_CONTEXT(N'EntityFilter') as varchar(max))

	If @IsPatent_On <> 0  
	Begin
	    Declare @RespOfficePatFilter varchar(max)
		Set @RespOfficePatFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
		if (@RespOfficePatFilter='')
		   Set @RespOfficePatFilter =  null


		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
		Select Distinct 'P', dd.DDId,
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'FilDate' Then ca.FilDate 
				When 'IssRegDate' Then ca.IssDate		
				When 'FilIssDate' Then case when ca.IssDate is not null then ca.IssDate else ca.FilDate end
				When 'FinalDate' Then dbo.fnSysGetFinalDate([ad].[ActId], 'P')
			End,
			Case @SortCol 
					When 'CaseNumber' Then i.CaseNumber 
					When 'Country' Then ca.Country 
					When 'Client' Then c.Client 
					When 'Status' Then ca.ApplicationStatus 
					When 'Attorney1' Then a1.Attorney
					When 'Attorney2' Then a2.Attorney 
					When 'Attorney3' Then a3.Attorney
					When 'Attorney4' Then a4.Attorney
					When 'Attorney5' Then a5.Attorney
					When 'Responsible' Then ra.Attorney
					When 'DueDateAtty' Then dda.Attorney
					When 'AppNumber' Then ca.AppNumber
					When 'System' Then 'P'
					When 'Indicator' Then dd.Indicator
					When 'ActionDue' Then dd.ActionDue
					When 'Owner' Then ow.Owner
					When 'CaseType' Then ca.CaseType
					When 'ClientRef' Then ca.AppClientRef
					When 'PatRegNumber' Then ca.PatNumber
					When 'RespOffice' Then ca.RespOffice
					When 'AppPatNo' Then case when ca.PatNumber > '' then ca.PatNumber else ca.AppNumber end
					Else Null					
			End

			From tblPatDueDate dd  
						Inner Join tblPatActionDue ad  ON dd.ActId = ad.ActId
						Left Join tblAttorney ra  ON ad.ResponsibleID = ra.AttorneyID
						Inner Join tblPatCountryApplication ca  ON ad.AppId = ca.AppId
						Left Join tblAgent ag  ON ca.AgentID = ag.AgentID
						Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON ca.AppId = ow.AppId
						Inner Join tblPatInvention i  ON ca.InvId = i.InvId
						Left Join tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
						Left Join tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
						Left Join tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
						Left Join tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
						Left Join tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID
						Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
						Left Join tblClient c  ON i.ClientID = c.ClientID
						Inner Join tblPatApplicationStatus s  ON ca.ApplicationStatus = s.ApplicationStatus
						Left Join ( Select DDId, DateCreated From tblPatDueDate_Log Where @IsSearch_DueDateLog = 1 ) tmpLog On dd.DDId = tmpLog.DDId
						Outer apply (
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate,DDId
							From tblPatDueDateDeDocket Where DDId = dd.DDId Order by InstructionDate Desc
						   ) ddk
			            Left Join (Select Distinct DdId from tblPatDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId
			Where 
				(dd.DateTaken IS NULL)					  
				And (@RespOffice Is Null or @RespOffice Like '%|' + ca.RespOffice + '|%') 			
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
				And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				
				And (@FromBaseDate Is Null Or ad.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or ad.BaseDate <= @ToBaseDate)
				And (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
						Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 
					 )
				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
				OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
				OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
				OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
				OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
				OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%')
	            OR (@AttorneyFilterD <> 0 AND @AttorneyIDs Like '%|' + cast([dda].[AttorneyID] as varchar) + '|%'))

				And (@CaseNumber Is Null Or ad.CaseNumber Like @CaseNumber)
				And (@Country Is Null 
						Or (@CountryOp = '='  And ad.Country Like @Country)
						Or (@CountryOp = '<>' And ad.Country NOT Like @Country) 
					  )
				And (@CaseType Is Null Or ca.CaseType Like @CaseType)

				And (@ClientRef Is Null Or ca.AppClientRef Like @ClientRef)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast([i].[ClientID] as varchar) + '|%')
				And (@OwnerID = 0 Or Exists(Select 1 From tblPatOwnerInv oi Where oi.OwnerId=@OwnerId and oi.InvId=ca.InvId) Or (Exists(Select 1 From tblPatOwnerApp oa Where oa.OwnerId=@OwnerId and oa.AppId=ca.AppId)))
				And (@AgentID = 0 Or ca.AgentID = @AgentID)
				And (@Title Is Null 
						Or (@PatTitleOnCtryApp = 1 And ca.AppTitle Like @Title)
						Or (@PatTitleOnCtryApp = 0 And i.InvTitle Like @Title)
					 )					
                And (@Status Is Null 
						Or (@StatusOp = '='  And ca.ApplicationStatus Like @Status)
						Or (@StatusOp = '<>' And ca.ApplicationStatus NOT Like @Status) 
					  )					 
				And (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId)))
				)
			 	And (@FromInstrxDate Is Null Or tmpLog.DateCreated >= @FromInstrxDate)
			    And (@ToInstrxDate Is Null Or tmpLog.DateCreated <= @ToInstrxDate)	
				And (@FromInstructionDate Is Null Or ddk.InstructionDate >= @FromInstructionDate)
			    And (@ToInstructionDate Is Null Or ddk.InstructionDate <= @ToInstructionDate)	
				And (@DeDocketInstruction Is Null Or ddk.Instruction like @DeDocketInstruction)
				And (@DeDocketInstructedBy Is Null Or ddk.InstructedBy like @DeDocketInstructedBy)
				And (
				      (@DeDocketInstructionOnly = 1 AND [ddk].[Instruction] IS NOT NULL And (@DeDocketInstrCompleted is null OR (@DeDocketInstrCompleted=1 And ddk.InstructionCompleted=1) OR  
					  (@DeDocketInstrCompleted=0 And (ddk.InstructionCompleted=0 OR ddk.InstructionCompleted is null)))) 
					  OR (@DeDocketInstructionOnly = 0) OR (@DeDocketInstructionOnly is null)
				)

				And ((@DeDocketUninstructedOnly = 1
					AND ([ddk].[Instruction] IS  NULL AND (@DeDocketUninstructedSwitch Is Null Or @DeDocketUninstructedSwitch = '' Or @DeDocketUninstructedSwitch = '0')
					Or (@DeDocketUninstructedSwitch = '1' And (@DeDocketInstructionOnly = 0 or @DeDocketInstructionOnly is null) And
		              (ddk.Ddid not in (select ddid from tblPatDueDateDeDocket group by ddid having count(distinct InstructionCompleted) = 2))
					And ([ddk].InstructionCompleted =  1) or [ddk].[Instruction] IS  NULL))

				)OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
				And (@Delegated IS NULL OR (@Delegated = 1 AND dg.DdId IS  NOT NULL) OR (@Delegated = 0 AND dg.DdId IS NULL))
				And (@TrackOne IS NULL OR (@TrackOne = 1 AND ca.TrackOne=1) OR (@TrackOne = 0 AND ca.TrackOne=0))
                And (@PODocketed IS NULL OR (@PODocketed = 1 AND ad.CreatedBy='PO' and ad.UpdatedBy='PO' and ad.IsElectronic=1) OR 
				    (@PODocketed = 0 AND not (ad.CreatedBy='PO' and ad.UpdatedBy='PO' and ad.IsElectronic=1)) OR 
					(@PODocketed = 0 AND (ad.CreatedBy is null or ad.UpdatedBy is null or ad.IsElectronic is null)))						
			
	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null


		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText  )
		Select Distinct 'T', dd.DDId,
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'FilDate' Then t.FilDate 
				When 'IssRegDate' Then t.RegDate
				When 'FilIssDate' Then case when t.RegDate is not null then t.RegDate else t.FilDate end
				When 'FinalDate' Then dbo.fnSysGetFinalDate([ad].[ActId], 'T')
				Else Null
			End,
			Case @SortCol 
				When 'CaseNumber' Then t.CaseNumber
				When 'Country' Then t.Country
				When 'Client' Then c.Client
				When 'Status' Then t.TrademarkStatus
				When 'Attorney1' Then a1.Attorney
				When 'Attorney2' Then a2.Attorney
				When 'Attorney3' Then a3.Attorney
				When 'Attorney4' Then a4.Attorney
				When 'Attorney5' Then a5.Attorney
				When 'Responsible' Then ra.Attorney
				When 'DueDateAtty' Then dda.Attorney
				When 'AppNumber' Then t.AppNumber
				When 'System' Then 'T'
				When 'Indicator' Then dd.Indicator
				When 'ActionDue' Then dd.ActionDue
				When 'Owner' Then ow.Owner
				When 'CaseType' Then t.CaseType
				When 'ClientRef' Then t.ClientRef
				When 'PatRegNumber' Then t.RegNumber
				When 'RespOffice' Then t.RespOffice
				When 'AppPatNo' Then case when t.RegNumber > '' then t.RegNumber else t.AppNumber end
				Else Null
			End				
			From tblTmkDueDate dd  
					Inner Join tblTmkActionDue ad  ON dd.ActId = ad.ActId
					Left Join tblAttorney ra  ON ad.ResponsibleID = ra.AttorneyID
					Inner Join tblTmkTrademark t  ON ad.TmkId = t.TmkId
					Left Join tblAttorney a1  ON t.Attorney1ID = a1.AttorneyID
					Left Join tblAttorney a2  ON t.Attorney2ID = a2.AttorneyID
					Left Join tblAttorney a3  ON t.Attorney3ID = a3.AttorneyID
					Left Join tblAttorney a4  ON t.Attorney4ID = a4.AttorneyID
					Left Join tblAttorney a5  ON t.Attorney5ID = a5.AttorneyID
					Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
					Left Join tblAgent ag  ON t.AgentID = ag.AgentID
					Left Join (Select TmkId, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o Inner Join 
					          tblTmkOwner oa on oa.OwnerId=o.OwnerId Group By TmkId) ow 
						    ON t.TmkId = ow.TmkId
					Left Join tblClient c  ON t.ClientID = c.ClientID
					Inner Join tblTmkTrademarkStatus s  ON t.TrademarkStatus = s.TrademarkStatus
					Left Join ( Select DDId, DateCreated From tblTmkDueDate_Log Where @IsSearch_DueDateLog = 1 ) tmpLog On dd.DDId = tmpLog.DDId
					Outer apply (
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate,DDId
							From tblTmkDueDateDeDocket Where DDId = dd.DDId Order by InstructionDate Desc
						   ) ddk
			        Left Join (Select Distinct DdId from tblTmkDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId

			Where 
				(dd.DateTaken IS NULL)	and			
				(@RespOffice Is Null or @RespOffice Like '%|' + t.RespOffice + '|%')  		
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
				And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				
				And (@FromBaseDate Is Null Or ad.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or ad.BaseDate <= @ToBaseDate)
				--And (@ActionType Is Null Or ad.ActionType Like @ActionType)
				And (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
						Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 
					 )

				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney1ID] as varchar) + '|%')
				OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney2ID] as varchar) + '|%')
				OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney3ID] as varchar) + '|%')
				OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney4ID] as varchar) + '|%')
				OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney5ID] as varchar) + '|%')
				OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%')
	            OR (@AttorneyFilterD <> 0 AND @AttorneyIDs Like '%|' + cast([dda].[AttorneyID] as varchar) + '|%'))

				And (@CaseNumber Is Null Or ad.CaseNumber Like @CaseNumber)
				And (@Country Is Null 
						Or (@CountryOp = '='  And ad.Country Like @Country)
						Or (@CountryOp = '<>' And ad.Country NOT Like @Country) 
					  )
				And (@CaseType Is Null Or t.CaseType Like @CaseType)
				And (@ClientRef Is Null Or t.ClientRef Like @ClientRef)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast(t.[ClientID] as varchar) + '|%')
				And (@OwnerID = 0 Or Exists(Select 1 From tblTmkOwner oi Where oi.OwnerId=@OwnerId and oi.TmkID=t.TmkId))
				And (@AgentID = 0Or t.AgentID = @AgentID)

				And (@Title Is Null Or t.TrademarkName Like @Title)
                And (@Status Is Null 
						Or (@StatusOp = '='  And t.TrademarkStatus Like @Status)
						Or (@StatusOp = '<>' And t.TrademarkStatus NOT Like @Status) 
					  )					 
				And (@RespOffice Is Null or @RespOffice Like '%|' + t.RespOffice + '|%') 	
				And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + t.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(t.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(t.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=t.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(t.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(t.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(t.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(t.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(t.Attorney5Id as varchar) + '|%'))) 
							   
				)
				And (@FromInstrxDate Is Null Or tmpLog.DateCreated >= @FromInstrxDate)
			    And (@ToInstrxDate Is Null Or tmpLog.DateCreated <= @ToInstrxDate)	
				And (@FromInstructionDate Is Null or ddk.InstructionDate >= @FromInstructionDate)
			    And (@ToInstructionDate Is Null Or ddk.InstructionDate <= @ToInstructionDate)	
				And (@DeDocketInstruction Is Null Or ddk.Instruction like @DeDocketInstruction)
				And (@DeDocketInstructedBy Is Null Or ddk.InstructedBy like @DeDocketInstructedBy)
				And (
				      (@DeDocketInstructionOnly = 1 AND [ddk].[Instruction] IS NOT NULL And (@DeDocketInstrCompleted is null OR (@DeDocketInstrCompleted=1 And ddk.InstructionCompleted=1) OR  
					  (@DeDocketInstrCompleted=0 And (ddk.InstructionCompleted=0 OR ddk.InstructionCompleted is null)))) 
					  OR (@DeDocketInstructionOnly = 0) OR (@DeDocketInstructionOnly is null)
				)

				And ((@DeDocketUninstructedOnly = 1 
					AND ([ddk].[Instruction] IS  NULL AND (@DeDocketUninstructedSwitch Is Null Or @DeDocketUninstructedSwitch = '' Or @DeDocketUninstructedSwitch = '0')
					Or (@DeDocketUninstructedSwitch = '1' And (@DeDocketInstructionOnly = 0 or @DeDocketInstructionOnly is null) And 
						(ddk.Ddid not in (select ddid from tblTmkDueDateDeDocket group by ddid having count(distinct InstructionCompleted) = 2)) 
						And ([ddk].InstructionCompleted =  1) or [ddk].[Instruction] IS  NULL)) 
				) OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
				And (@Delegated IS NULL OR (@Delegated = 1 AND dg.DdId IS  NOT NULL) OR (@Delegated = 0 AND dg.DdId IS NULL))
                And (@PODocketed IS NULL OR (@PODocketed = 1 AND ad.CreatedBy='PO' and ad.UpdatedBy='PO' and ad.IsElectronic=1) OR 
				    (@PODocketed = 0 AND not (ad.CreatedBy='PO' and ad.UpdatedBy='PO' and ad.IsElectronic=1)) OR 
					(@PODocketed = 0 AND (ad.CreatedBy is null or ad.UpdatedBy is null or ad.IsElectronic is null)))				
				
	End

	If (@IsGenMatter_On <> 0) Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null

		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
		Select Distinct 'G', dd.DDId,
				Case @SortCol 
					When 'DueDate' Then dd.DueDate 
					When 'FilDate' Then g.EffectiveOpenDate 
					When 'IssRegDate' Then g.TerminationEndDate
					When 'FilIssDate' Then case when g.TerminationEndDate is not null then g.TerminationEndDate else g.EffectiveOpenDate  end
					When 'FinalDate' Then dbo.fnSysGetFinalDate([ad].[ActId], 'G')
					Else Null
				End,
				Case @SortCol 
					When 'CaseNumber' Then g.CaseNumber
					When 'Country' Then ''
					When 'Client' Then c.Client
					When 'Status' Then g.MatterStatus
					When 'Attorney1' Then a1.Attorney
					When 'Attorney2' Then a2.Attorney
					When 'Attorney3' Then a3.Attorney 
					When 'Attorney4' Then a4.Attorney 
					When 'Attorney5' Then a5.Attorney 
					When 'Responsible' Then ra.Attorney
					When 'DueDateAtty' Then dda.Attorney
					When 'AppNumber' Then ''
					When 'System' Then 'G'
					When 'Indicator' Then dd.Indicator
					When 'ActionDue' Then dd.ActionDue
					When 'Owner' Then ''
					When 'CaseType' Then g.MatterType
					When 'ClientRef' Then g.ClientRef
					When 'PatRegNumber' Then ''
					When 'RespOffice' Then g.RespOffice
					When 'AppPatNo' Then ''
					Else Null
				End
			From tblGMDueDate dd  
						Inner Join tblGMActionDue ad  ON dd.ActId = ad.ActId
						Left Join tblAttorney ra  ON ad.ResponsibleID = ra.AttorneyID
						Inner Join tblGMMatter g  ON ad.MatId = g.MatId
						Inner Join tblGMMatterStatus s  ON g.MatterStatus = s.MatterStatus
						Left Join tblClient c  ON g.ClientID = c.ClientID
						Left Join tblAgent ag  ON g.AgentID = ag.AgentID
						Left Join ( Select DDId, DateCreated From tblGMDueDate_Log Where @IsSearch_DueDateLog = 1 ) tmpLog On dd.DDId = tmpLog.DDId
						Outer apply (
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate,DDId
							From tblGMDueDateDeDocket Where DDId = dd.DDId Order by InstructionDate Desc
						   ) ddk
						Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
										(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
										Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
							on matatty.MatId=g.MatId
				        Left Join tblAttorney a1  ON matatty.Attorney1ID = a1.AttorneyID
					    Left Join tblAttorney a2  ON matatty.Attorney2ID = a2.AttorneyID
					    Left Join tblAttorney a3  ON matatty.Attorney3ID = a3.AttorneyID
						Left Join tblAttorney a4  ON matatty.Attorney4ID = a4.AttorneyID
						Left Join tblAttorney a5  ON matatty.Attorney5ID = a5.AttorneyID
						Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
						Left Join (Select Distinct DdId from tblGMDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId

			Where  
				(dd.DateTaken IS NULL)				
				And (@RespOffice Is Null or @RespOffice Like '%|' + g.RespOffice + '|%') 	
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				
				And (@FromBaseDate Is Null Or ad.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or ad.BaseDate <= @ToBaseDate)

				And (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
				Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 

					 )
				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
				OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
				OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
				OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
				OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
				OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%')
				OR (@AttorneyFilterD <> 0 AND @AttorneyIDs Like '%|' + cast([dda].[AttorneyID] as varchar) + '|%'))

				And (@CaseNumber Is Null Or ad.CaseNumber Like @CaseNumber)
				And (@Country Is Null 
						Or (@CountryOp = '='  And Exists(Select 1 From tblGMMatterCountry gmc Where gmc.MatId=g.MatId and gmc.Country Like @Country) )
						Or (@CountryOp = '<>' And Exists(Select 1 From tblGMMatterCountry gmc Where gmc.MatId=g.MatId and gmc.Country Not Like @Country) )
					  )

				And (@CaseType Is Null Or g.MatterType Like @CaseType)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast(g.[ClientID] as varchar) + '|%')
				And (@AgentID = 0Or g.AgentID = @AgentID)
				And (@ClientRef Is Null Or g.ClientRef Like @ClientRef)
				And (@Title Is Null Or g.MatterTitle Like @Title)
				And (@Status Is Null 
						Or (@StatusOp = '='  And g.MatterStatus Like @Status)
						Or (@StatusOp = '<>' And g.MatterStatus NOT Like @Status) 
					  )					 
				And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
			         

			  	And (@FromInstrxDate Is Null Or tmpLog.DateCreated >= @FromInstrxDate)
			    And (@ToInstrxDate Is Null Or tmpLog.DateCreated <= @ToInstrxDate)	
				And (@FromInstructionDate Is Null Or ddk.InstructionDate >= @FromInstructionDate)
			    And (@ToInstructionDate Is Null Or ddk.InstructionDate <= @ToInstructionDate)	
				And (@DeDocketInstruction Is Null Or ddk.Instruction like @DeDocketInstruction)
				And (@DeDocketInstructedBy Is Null Or ddk.InstructedBy like @DeDocketInstructedBy)
				And (
				      (@DeDocketInstructionOnly = 1 AND [ddk].[Instruction] IS NOT NULL And (@DeDocketInstrCompleted is null OR (@DeDocketInstrCompleted=1 And ddk.InstructionCompleted=1) OR  
					  (@DeDocketInstrCompleted=0 And (ddk.InstructionCompleted=0 OR ddk.InstructionCompleted is null)))) 
					  OR (@DeDocketInstructionOnly = 0) OR (@DeDocketInstructionOnly is null)
				)

				And ((@DeDocketUninstructedOnly = 1 
					AND ([ddk].[Instruction] IS  NULL AND (@DeDocketUninstructedSwitch Is Null Or @DeDocketUninstructedSwitch = '' Or @DeDocketUninstructedSwitch = '0')
					Or (@DeDocketUninstructedSwitch = '1' And (@DeDocketInstructionOnly = 0 or @DeDocketInstructionOnly is null) And 
						(ddk.Ddid not in (select ddid from tblGMDueDateDeDocket group by ddid having count(distinct InstructionCompleted) = 2)) 
						And ([ddk].InstructionCompleted =  1) or [ddk].[Instruction] IS  NULL)) 
				
				) OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
				And (@Delegated IS NULL OR (@Delegated = 1 AND dg.DdId IS  NOT NULL) OR (@Delegated = 0 AND dg.DdId IS NULL))
				
				--And ((@DeDocketUninstructedOnly = 1 AND [ddk].[Instruction] IS  NULL) OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
				--And (@Delegated IS NULL OR (@Delegated = 1 AND dg.DdId IS  NOT NULL) OR (@Delegated = 0 AND dg.DdId IS NULL))
				
	End

	If (@IsRTS_On <> 0) Begin
	    Declare @RespOfficePLFilter varchar(max)
		Set @RespOfficePLFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
		if (@RespOfficePLFilter='')
		   Set @RespOfficePLFilter =  null

		
		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
		Select Distinct 'L', dd.DDId,
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'FilDate' Then ca.FilDate 
				When 'IssRegDate' Then ca.IssDate		
				When 'FilIssDate' Then case when ca.IssDate is not null then ca.IssDate else ca.FilDate end
			End,
			Case @SortCol 
					When 'CaseNumber' Then i.CaseNumber 
					When 'Country' Then ca.Country 
					When 'Client' Then c.Client 
					When 'Status' Then ca.ApplicationStatus 
					When 'Attorney1' Then a1.Attorney
					When 'Attorney2' Then a2.Attorney 
					When 'Attorney3' Then a3.Attorney
					When 'Attorney4' Then a4.Attorney
					When 'Attorney5' Then a5.Attorney
					When 'Responsible' Then ''
					When 'DueDateAtty' Then ''
					When 'AppNumber' Then ca.AppNumber
					When 'System' Then 'P'
					When 'Indicator' Then dd.Indicator
					When 'ActionDue' Then dd.ActionDue
					When 'Owner' Then ow.Owner
					When 'CaseType' Then ca.CaseType
					When 'ClientRef' Then ca.AppClientRef
					When 'PatRegNumber' Then ca.PatNumber
					When 'RespOffice' Then ca.RespOffice
					When 'AppPatNo' Then case when ca.PatNumber > '' then ca.PatNumber else ca.AppNumber end
					Else Null					
			End

			From (
			  Select t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
					SearchAction AS ActionType, SearchAction AS ActionDue, 
					BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
					From tblPLSearchAction t1 Inner Join tblPLSearch t3 on t3.PLAppId=t1.PLAppId
					Where Not Exists(Select 1 From tblPLMapActionDue t2 Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
					Union
					Select  pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
								PLActId as DDID,PLActId as ActId,	pto.ActionType,	pto.ActionDue,	pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,'' as DateTaken
					From vwPLActionPTO_duedate pto
								Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
									AND (pto.ActionType = PMS.ActionType) 
									AND (pto.ActionDue = PMS.ActionDue)
									AND (pto.BaseDate = PMS.BaseDate)
					Where PMS.AppId Is Null	and pto.IncludeUpdate = 1 
			) dd
						Inner Join tblPatCountryApplication ca  ON dd.AppId = ca.AppId
						Left Join tblAgent ag  ON ca.AgentID = ag.AgentID
						Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON ca.AppId = ow.AppId
						Inner Join tblPatInvention i  ON ca.InvId = i.InvId
						Left Join tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
						Left Join tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
						Left Join tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
						Left Join tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
						Left Join tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID

						Left Join tblClient c  ON i.ClientID = c.ClientID
						Inner Join tblPatApplicationStatus s  ON ca.ApplicationStatus = s.ApplicationStatus
			Where 
				(dd.DateTaken IS NULL)					  
				And (@RespOffice Is Null or @RespOffice Like '%|' + ca.RespOffice + '|%') 			
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
						
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				And (@FromBaseDate Is Null Or dd.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or dd.BaseDate <= @ToBaseDate)
				And (@ActionType Is Null Or  @ActionType Like '%|' + dd.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
						Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 
					 )
				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
				OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
				OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
				OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
				OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
				)
				And (@CaseNumber Is Null Or dd.CaseNumber Like @CaseNumber)
				And (@Country Is Null 
						Or (@CountryOp = '='  And dd.Country Like @Country)
						Or (@CountryOp = '<>' And dd.Country NOT Like @Country) 
					  )
				And (@CaseType Is Null Or ca.CaseType Like @CaseType)

				And (@ClientRef Is Null Or ca.AppClientRef Like @ClientRef)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast([i].[ClientID] as varchar) + '|%')
				And (@OwnerID = 0 Or Exists(Select 1 From tblPatOwnerInv oi Where oi.OwnerId=@OwnerId and oi.InvId=ca.InvId) Or (Exists(Select 1 From tblPatOwnerApp oa Where oa.OwnerId=@OwnerId and oa.AppId=ca.AppId)))
				And (@AgentID = 0 Or ca.AgentID = @AgentID)
				And (@Title Is Null 
						Or (@PatTitleOnCtryApp = 1 And ca.AppTitle Like @Title)
						Or (@PatTitleOnCtryApp = 0 And i.InvTitle Like @Title)
					 )					
                And (@Status Is Null 
						Or (@StatusOp = '='  And ca.ApplicationStatus Like @Status)
						Or (@StatusOp = '<>' And ca.ApplicationStatus NOT Like @Status) 
					  )					 
				And (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId)))
				)
				And (@TrackOne IS NULL OR (@TrackOne = 1 AND ca.TrackOne=1) OR (@TrackOne = 0 AND ca.TrackOne=0))
	End
	
	If (@IsTL_On <> 0) Begin
	    Declare @RespOfficeTLFilter varchar(max)
	    Set @RespOfficeTLFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTLFilter='')
		   Set @RespOfficeTLFilter =  null

		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
		Select 'M', dd.ActId,				-- dd.DDId = 0 always
				Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'FilDate' Then t.FilDate 
				When 'IssRegDate' Then t.RegDate
				When 'FilIssDate' Then case when t.RegDate is not null then t.RegDate else t.FilDate end
				Else Null
			End,
			Case @SortCol 
				When 'CaseNumber' Then dd.CaseNumber
				When 'Country' Then dd.Country
				When 'Client' Then c.Client
				When 'Status' Then t.TrademarkStatus
				When 'Attorney1' Then a1.Attorney
				When 'Attorney2' Then a2.Attorney
				When 'Attorney3' Then a3.Attorney
				When 'Attorney4' Then a4.Attorney
				When 'Attorney5' Then a5.Attorney
				When 'Responsible' Then ''
				When 'DueDateAtty' Then ''
				When 'AppNumber' Then t.AppNumber
				When 'System' Then 'T'
				When 'Indicator' Then dd.Indicator
				When 'ActionDue' Then dd.ActionDue
				When 'Owner' Then ow.Owner
				When 'CaseType' Then t.CaseType
				When 'ClientRef' Then t.ClientRef
				When 'PatRegNumber' Then t.RegNumber
				When 'RespOffice' Then t.RespOffice
				When 'AppPatNo' Then case when t.RegNumber > '' then t.RegNumber else t.AppNumber end
				Else Null
			End			
			From (Select t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
					SearchAction AS ActionType, SearchAction AS ActionDue, 
					BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
					From tblTLSearchAction t1 Inner Join tblTLSearch t3 on t3.TLTmkId=t1.TLTmkId
					Where Not Exists(Select 1 From tblTLMapActionDue t2 Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
					Union
					Select  pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
								TLActID as DDID,TLActID as ActId,	pto.ActionType,	pto.ActionDue,	pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
					From vwTLActionPTO_duedate pto
								Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
									AND (pto.ActionType = TMS.ActionType) 
									AND (pto.ActionDue = TMS.ActionDue)
									AND (pto.BaseDate = TMS.BaseDate)
					Where TMS.TMSTmkId Is Null	and pto.IncludeUpdate = 1 ) dd
										Inner Join tblTmkTrademark t  ON dd.TmkId = t.TmkId
										Inner Join tblTmkTrademarkStatus s  ON t.TrademarkStatus = s.TrademarkStatus 
										Left Join tblAttorney a1  ON t.Attorney1ID = a1.AttorneyID
										Left Join tblAttorney a2  ON t.Attorney2ID = a2.AttorneyID
										Left Join tblAttorney a3  ON t.Attorney3ID = a3.AttorneyID
										Left Join tblAttorney a4  ON t.Attorney4ID = a4.AttorneyID
										Left Join tblAttorney a5  ON t.Attorney5ID = a5.AttorneyID
										Left Join tblAgent ag  ON t.AgentID = ag.AgentID
										Left Join (Select TmkId, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o Inner Join 
											  tblTmkOwner oa on oa.OwnerId=o.OwnerId Group By TmkId) ow 
											ON t.TmkId = ow.TmkId
										Left Join tblClient c  ON t.ClientID = c.ClientID

                 Where 
				(dd.DateTaken IS NULL)	and			
				(@RespOffice Is Null or @RespOffice Like '%|' + t.RespOffice + '|%')  		
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				
				And (@FromBaseDate Is Null Or dd.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or dd.BaseDate <= @ToBaseDate)
				And (@ActionType Is Null Or  @ActionType Like '%|' + dd.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
						Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 
					 )

				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney1ID] as varchar) + '|%')
				OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney2ID] as varchar) + '|%')
				OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney3ID] as varchar) + '|%')
				OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney4ID] as varchar) + '|%')
				OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([t].[Attorney5ID] as varchar) + '|%')
				)
				And (@CaseNumber Is Null Or dd.CaseNumber Like @CaseNumber)
				And (@Country Is Null 
						Or (@CountryOp = '='  And dd.Country Like @Country)
						Or (@CountryOp = '<>' And dd.Country NOT Like @Country) 
					  )
				And (@CaseType Is Null Or t.CaseType Like @CaseType)
				And (@ClientRef Is Null Or t.ClientRef Like @ClientRef)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast(t.[ClientID] as varchar) + '|%')
				And (@OwnerID = 0 Or Exists(Select 1 From tblTmkOwner oi Where oi.OwnerId=@OwnerId and oi.TmkID=t.TmkId))
				And (@AgentID = 0Or t.AgentID = @AgentID)

				And (@Title Is Null Or t.TrademarkName Like @Title)
                And (@Status Is Null 
						Or (@StatusOp = '='  And t.TrademarkStatus Like @Status)
						Or (@StatusOp = '<>' And t.TrademarkStatus NOT Like @Status) 
					  )					 
				And (@RespOffice Is Null or @RespOffice Like '%|' + t.RespOffice + '|%') 	
				And (@RespOfficePLFilter Is Null or @RespOfficePLFilter Like '%|' + t.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(t.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(t.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=t.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(t.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(t.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(t.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(t.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(t.Attorney5Id as varchar) + '|%'))) 
				)
										
	End				 


	If @IsDMS_On <> 0  
	Begin
		Set @RespOfficePat2Filter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
		if (@RespOfficePat2Filter='')
		   Set @RespOfficePat2Filter =  null

		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
		Select Distinct 'D', dd.DDId,
			Case @SortCol 
				When 'DueDate' Then dd.DueDate
				When 'FilDate' Then d.DisclosureDate
				When 'IssRegDate' Then ''
				When 'FilIssDate' Then d.DisclosureDate
			End,
			Case @SortCol 
					When 'CaseNumber' Then d.DisclosureNumber 
					When 'Country' Then ''
					When 'Client' Then c.Client 
					When 'Status' Then d.DisclosureStatus
					When 'Attorney1' Then a1.Attorney
					When 'Attorney2' Then ''
					When 'Attorney3' Then ''
					When 'Attorney4' Then ''
					When 'Attorney5' Then ''
					When 'Responsible' Then ra.Attorney
					When 'DueDateAtty' Then dda.Attorney
					When 'AppNumber' Then ''
					When 'System' Then 'D'
					When 'Indicator' Then dd.Indicator
					When 'ActionDue' Then dd.ActionDue
					When 'Owner' Then ow.Owner
					When 'CaseType' Then ''
					When 'ClientRef' Then ''
					When 'PatRegNumber' Then ''
					When 'RespOffice' Then d.RespOffice
					Else Null					
			End

			From tblDMSDueDate dd  
						Inner Join tblDMSActionDue ad  ON dd.ActId = ad.ActId
						Left Join tblAttorney ra  ON ad.ResponsibleID = ra.AttorneyID
						Inner Join tblDMSDisclosure d  ON ad.DMSId = d.DMSId
                        Left Join tblOwner ow  ON d.OwnerID = ow.OwnerId
						Left Join tblAttorney a1  ON d.AttorneyID = a1.AttorneyID
						Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
						Left Join tblClient c  ON d.ClientID = c.ClientID
						Left Join ( Select DDId, DateCreated From tblDMSDueDate_Log Where @IsSearch_DueDateLog = 1 ) tmpLog On dd.DDId = tmpLog.DDId
						Left Join (Select Distinct DdId from tblDMSDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId

			Where 
				(dd.DateTaken IS NULL)					  
				And (@RespOffice Is Null or @RespOffice Like '%|' + d.RespOffice + '|%') 			
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				
				And (@FromBaseDate Is Null Or ad.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or ad.BaseDate <= @ToBaseDate)
				
				And (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
						Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 
					 )
				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([d].[AttorneyID] as varchar) + '|%')
				OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%')
	            OR (@AttorneyFilterD <> 0 AND @AttorneyIDs Like '%|' + cast([dda].[AttorneyID] as varchar) + '|%'))

				And (@CaseNumber Is Null Or ad.DisclosureNumber Like @CaseNumber)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast(d.[ClientID] as varchar) + '|%')
				And (@OwnerID = 0  Or d.OwnerID = @OwnerID)				
				And (@Title Is Null Or (d.DisclosureTitle Like @Title) )											
                And (@Status Is Null 
						Or (@StatusOp = '='  And d.DisclosureStatus Like @Status)
						Or (@StatusOp = '<>' And d.DisclosureStatus NOT Like @Status) 
					  )					 
				And (@RespOfficePat2Filter Is Null or @RespOfficePat2Filter Like '%|' + d.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(d.ClientId as varchar) + '|%'))
						  or  (@EntityFilterType = '3' and (@EntityFilter Like '%|' + cast(d.OwnerId as varchar) + '|%'))
						  or  (@EntityFilterType = '4' and (@EntityFilter Like '%|' + cast(d.AttorneyId as varchar) + '|%'))
				)
			 	And (@FromInstrxDate Is Null Or tmpLog.DateCreated >= @FromInstrxDate)
			    And (@ToInstrxDate Is Null Or tmpLog.DateCreated <= @ToInstrxDate)	
				And (@Delegated IS NULL OR (@Delegated = 1 AND dg.DdId IS  NOT NULL) OR (@Delegated = 0 AND dg.DdId IS NULL))

	End

	If @IsAMS_On <> 0  
	Begin
		Declare @GraceEndDate as date = dbo.fnAddWorkingDays(NULL, 2)	
		Set @RespOfficePat2Filter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
		if (@RespOfficePat2Filter='')
		   Set @RespOfficePat2Filter =  null
		
		Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
		Select Distinct 'A', dd.DDId,
			Case @SortCol 
				When 'DueDate' Then dd.DueDate
				When 'FilDate' Then dd.FilDate
				When 'IssRegDate' Then dd.IssDate
				When 'FilIssDate' Then case when dd.IssDate is not null then dd.IssDate else dd.FilDate end
			End,
			Case @SortCol 
					When 'CaseNumber' Then dd.CaseNumber
					When 'Country' Then dd.Country
					When 'Client' Then c.Client 
	                When 'Status' Then dd.ApplicationStatus 
					When 'Attorney1' Then a1.Attorney
					When 'Attorney2' Then a2.Attorney 
					When 'Attorney3' Then a3.Attorney
					When 'Attorney4' Then a4.Attorney
					When 'Attorney5' Then a5.Attorney
					When 'Responsible' Then ''
					When 'DueDateAtty' Then ''
					When 'AppNumber' Then dd.AppNumber
					When 'System' Then 'A'
					When 'Indicator' Then dd.Indicator
					When 'ActionDue' Then dd.ActionDue
					When 'Owner' Then ow.Owner
					When 'CaseType' Then dd.CaseType
					When 'ClientRef' Then dd.AppClientRef
					When 'PatRegNumber' Then dd.PatNumber
					When 'RespOffice' Then dd.RespOffice
					When 'AppPatNo' Then case when dd.PatNumber > '' then dd.PatNumber else dd.AppNumber end
					Else Null					
			End

			From (
					Select amsd.DueId as  DdId, 'Maintenance Fee Due' as ActionDue, amsd.AnnuityDueDate as DueDate,  'Due Date' as Indicator,'Maintenance Fee Due' as ActionType,
					 amsd.AnnuityDueDate as BaseDate, ca.AppId, ca.InvId, ca.FilDate, ca.IssDate, ca.ApplicationStatus, ca.CaseNumber,ca.Country, ca.AgentID, ca.RespOffice,
					 ca.AppNumber, ca.CaseType, ca.AppClientRef, ca.PatNumber, ca.AppTitle
					From tblAMSDue amsd Inner Join tblAMSMain amsm on amsd.AnnId=amsm.AnnId 
					Inner Join tblPatCountryApplication ca on ca.CaseNumber=amsm.CaseNumber and ca.Country=amsm.Country and ca.SubCase=amsm.SubCase
					Where    (amsd.PaymentType like 'ANN%' Or amsd.PaymentType='WORKING') And 
					          IsNull(amsd.IgnoreRecord, 0) = 0 And IsNull(amsd.CPIDeleteFlag, 0) = 0 
						  And (IsNull(amsm.EndClientHandles, 0) = 0 Or amsm.SendReminder = 1)
				 And dbo.fnAMSIsInstructable(amsm.Country, amsm.CPICaseType, amsm.CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1
			
			) dd  
						
						Left Join tblAgent ag  ON dd.AgentID = ag.AgentID
						Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON dd.AppId = ow.AppId
						Inner Join tblPatInvention i  ON dd.InvId = i.InvId
						Left Join tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
						Left Join tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
						Left Join tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
						Left Join tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
						Left Join tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID
						Left Join tblClient c  ON i.ClientID = c.ClientID
						Inner Join tblPatApplicationStatus s  ON dd.ApplicationStatus = s.ApplicationStatus
						Left Join ( Select DDId, DateCreated From tblPatDueDate_Log Where @IsSearch_DueDateLog = 1 ) tmpLog On dd.DDId = tmpLog.DDId
						Outer apply (
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate
							From tblPatDueDateDeDocket Where DDId = dd.DDId Order by InstructionDate Desc
						   ) ddk


			Where 
				(@RespOffice Is Null or @RespOffice Like '%|' + dd.RespOffice + '|%') 			
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
						
				And (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				And (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
				
				And (@FromBaseDate Is Null Or dd.BaseDate >= @FromBaseDate)
				And (@ToBaseDate Is Null Or dd.BaseDate <= @ToBaseDate)
				And (@ActionType Is Null Or  @ActionType Like '%|' + dd.ActionType + '|%')
				And (@ActionDue Is Null Or dd.ActionDue Like @ActionDue)
				And (@Indicator Is Null 
						Or (@IndicatorOp = '='  And @Indicator Like '%|' + dd.Indicator + '|%' )
						Or (@IndicatorOp = '<>' And @Indicator Not Like '%|' + dd.Indicator + '|%') 
					 )
				AND (@AttorneyIDs is null
				OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
				OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
				OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
				OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
				OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%'))
				And (@CaseNumber Is Null Or dd.CaseNumber Like @CaseNumber)
				And (@Country Is Null 
						Or (@CountryOp = '='  And dd.Country Like @Country)
						Or (@CountryOp = '<>' And dd.Country NOT Like @Country) 
					  )
				And (@CaseType Is Null Or dd.CaseType Like @CaseType)
				And (@ClientRef Is Null Or dd.AppClientRef Like @ClientRef)
				And (@ClientIDs is null or @ClientIDs Like '%|' + cast([i].[ClientID] as varchar) + '|%')
				And (@OwnerID = 0 Or Exists(Select 1 From tblPatOwnerInv oi Where oi.OwnerId=@OwnerId and oi.InvId=dd.InvId) Or (Exists(Select 1 From tblPatOwnerApp oa Where oa.OwnerId=@OwnerId and oa.AppId=dd.AppId)))
				And (@AgentID = 0 Or dd.AgentID = @AgentID)
				And (@Title Is Null or dd.AppTitle Like @Title)
                And (@Status Is Null 
						Or (@StatusOp = '='  And dd.ApplicationStatus Like @Status)
						Or (@StatusOp = '<>' And dd.ApplicationStatus NOT Like @Status) 
					  )					 
				And (@RespOfficePat2Filter Is Null or @RespOfficePat2Filter Like '%|' + dd.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(dd.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=dd.AppId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=dd.AppId)))
				)
			 	And (@FromInstrxDate Is Null Or tmpLog.DateCreated >= @FromInstrxDate)
			    And (@ToInstrxDate Is Null Or tmpLog.DateCreated <= @ToInstrxDate)	

	End

    If @TargetData In ('lst', 'prt') Begin
	   exec procSysQuickDocketListView @SortCol=@SortCol,@SortOrder=@SortOrder
   End

   Else If @TargetData = 'cal' Begin
     exec procSysQuickDocketCalView
   End
go

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='IsSharePointLoggingOn'))
  BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('General', 'IsSharePointLoggingOn', 'yes', 'yes/no? If using SharePoint, save QE logs, Letter logs, IP Forms log in sharepoint, otherwise, use the existing document storage option')
  END
  GO

  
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

ALTER view [dbo].[vwPatIDSManage]
As
Select ca.AppId, ca.Casenumber,ca.Country,ca.SubCase,ca.CaseType, ca.AppNumber,ca.FilDate,IsNull(citedStat.CitedCount,0) as CitedCount,IsNull(byStat.ByCount,0) as ByCount,IsNull(nonPatStat.NonPatCount,0) as NonPatCount, 
ca.InvId,ca.PubNumber,ca.PatNumber, ca.AgentID, ca.RespOffice, inv.FamilyNumber, ca.ExportControl, ca.ApplicationStatus,ca.ApplicationStatusDate,ca.AppTitle  from tblpatcountryapplication ca 
Inner Join tblPatInvention inv on inv.InvId=ca.InvId
Left join 
(Select AppIdConnect,Count(*) as CitedCount From vwPatIDSRelatedCasesUnion where MatchTypeUsed='Cited' group by AppIdConnect) citedStat on ca.appid=citedStat.AppIdConnect
Left join 
(Select AppIdConnect,Count(*) as ByCount From vwPatIDSRelatedCasesUnion where MatchTypeUsed='By' group by AppIdConnect) byStat on ca.appid=byStat.AppIdConnect
Left join 
(Select AppId,Count(*) as NonPatCount From tblPatAppNonPatLiterature group by AppId) nonPatStat on ca.appid=nonPatStat.AppId
GO

/* ronald 20240118 end*/

/* Yi 20240119 */
IF NOT EXISTS(SELECT * FROM SYS.columns WHERE name='TLNextRenewalDate' AND  
          OBJECT_ID = OBJECT_ID('[dbo].[tblTLSearch]'))
ALTER TABLE [dbo].[tblTLSearch] ADD [TLNextRenewalDate] datetime2(7) DEFAULT NULL
GO

IF NOT EXISTS(SELECT * FROM SYS.columns WHERE name='TMSNextRenewalDate' AND  
          OBJECT_ID = OBJECT_ID('[dbo].[tblTLSearch]'))
BEGIN
	ALTER TABLE [dbo].[tblTLSearch] ADD [TMSNextRenewalDate] datetime2(7) DEFAULT NULL
END
GO
	UPDATE tl
	SET tl.TMSNextRenewalDate = tmk.NextRenewalDate
	FROM tblTmkTrademark tmk 
	INNER JOIN tblTLSearch tl ON tl.TMSTmkID = tmk.TmkId
	GO

IF NOT EXISTS(SELECT * FROM SYS.columns WHERE name='UpdateNextRenewalDate' AND  
          OBJECT_ID = OBJECT_ID('[dbo].[tblTLSearch]'))
ALTER TABLE [dbo].[tblTLSearch] ADD [UpdateNextRenewalDate] bit DEFAULT NULL
GO

IF NOT EXISTS(SELECT * FROM SYS.columns WHERE name='MarkNextRenewalDate' AND  
          OBJECT_ID = OBJECT_ID('[dbo].[tblTLSearch]'))
ALTER TABLE [dbo].[tblTLSearch] ADD [MarkNextRenewalDate] nvarchar(1) DEFAULT NULL
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER TRIGGER [dbo].[tblTmkTrademark_IU_TLTrig]
ON [dbo].[tblTmkTrademark]
FOR Insert, UPDATE AS
Begin	

   Set Nocount On;	

   Delete s From tblTLSearch s  Inner Join inserted new on new.TmkId=s.TMSTmkId
         Inner Join deleted old on new.TmkId=old.TmkId Where  new.Country <> old.Country

  UPDATE s
			   SET s.TMSCaseNumber = t.[CaseNumber], 
				   s.TMSCountry = t.[Country],
				   s.TMSSubCase = t.[SubCase],
				   s.TMSCaseType = t.[CaseType],
				   s.TMSUpdNo = case when isnull(t.[AppNumber],'') <> isnull(s.[TMSAppNo],'') or 
				                          isnull(t.[PubNumber],'') <> isnull(s.[TMSPubNo],'') or
										  isnull(t.[RegNumber],'') <> isnull(s.[TMSRegNo],'') then 1 else s.TMSUpdNo end,
				   s.TMSAppNo = t.[AppNumber],
				   s.TMSPubNo = t.[PubNumber],
				   s.TMSRegNo = t.[RegNumber],
				   s.TMSUpdDate = case when isnull(t.[FilDate],'') <> isnull(s.[TMSFilDate],'') or 
				                          isnull(t.[PubDate],'') <> isnull(s.[TMSPubDate],'') or
										  isnull(t.[RegDate],'') <> isnull(s.[TMSRegDate],'') then 1 else s.TMSUpdDate end,
				   s.TMSFilDate = t.[FilDate],
				   TMSPubDate = t.[PubDate],
				   TMSRegDate = t.[RegDate],
				   TMSAllowanceDate = t.[AllowanceDate],
				   TMSNextRenewalDate = t.NextRenewalDate
			  FROM inserted t  INNER JOIN tblTLSearch s ON t.TmkId = s.TMSTmkID
  
  INSERT INTO tblTLSearch (TMSTmkID, TMSCaseNumber, TMSCountry, TMSSubCase, TMSCaseType, TMSAppNo, TMSPubNo, TMSRegNo,  TMSFilDate, TMSPubDate, 
                           TMSRegDate, TMSAllowanceDate, TMSNextRenewalDate, DateCreated, CreatedBy)  
            SELECT t1.TmkID, t1.CaseNumber, t1.Country, t1.SubCase, t1.CaseType, t1.AppNumber, t1.PubNumber, 
            t1.RegNumber, t1.FilDate, t1.PubDate, t1.RegDate, t1.AllowanceDate, t1.NextRenewalDate, getDate(),t1.UpdatedBy FROM inserted t1  
              INNER JOIN vwTLDLoadCountry ON t1.Country = vwTLDLoadCountry.Country
                 LEFT JOIN tblTLSearch ON t1.TmkID = tblTLSearch.TMSTmkID 
              WHERE tblTLSearch.TMSTmkID Is Null 

  INSERT INTO tblTLSearchBiblio ( TLTmkID )  
          SELECT tblTLSearch.TLTmkID FROM tblTLSearch LEFT JOIN tblTLSearchBiblio ON tblTLSearch.TLTmkID = tblTLSearchBiblio.TLTmkID WHERE (((tblTLSearchBiblio.TLTmkID) Is Null)) 
	

End
GO

ALTER PROCEDURE [dbo].[procTLPTO_CaseInfo]
	@TLTmkId int
AS
SET NOCOUNT ON
	SELECT top 1 t1.TLTmkId, t1.TLAppNo as AppNo, t1.TLPubNo as PubNo,
		t1.TLRegNo as RegNo, t1.TLFilDate as FilDate, t1.TLPubDate as PubDate, t1.TLRegDate as RegDate, t1.TLAllowanceDate as AllowanceDate, t1.TLNextRenewalDate AS NextRenewalDate,
		t3.Applicant As [Owner], t3.ApplicantAddress As OwnerAddress,t4.TrademarkName,
		case when t5.tltmkid is null then '' else cast(t5.fileid as varchar) + right(t5.origfilename,4) end as ImageFileName
	FROM tblTLSearch t1
		LEFT OUTER JOIN (Select Top 1 TLTmkID,Applicant,ApplicantAddress from tblTLSearchAppLicant Where TLTmkID=@TLTmkId) t3 on t1.TLTmkId = t3.TLTmkId
		LEFT OUTER JOIN tblTLSearchTrademarkName t4 on t1.TLTmkId = t4.TLTmkId
		left join tbltlsearchimage t5 on t5.tltmkid=t1.tltmkid
	WHERE t1.TLTmkID = @TLTmkID
GO

ALTER view [dbo].[vwTLBiblioUpdate]
as
Select 
 s.TLTmkId, 
 s.TMSTmkId, 
 s.TMSCaseNumber, 
 s.TMSCountry, 
 s.TMSSubCase, 
 s.TMSCaseType, 
 s.TMSAppNo, 
 s.TMSPubNo, 
 s.TMSRegNo, 
 s.TMSFilDate, 
 s.TMSPubDate, 
 s.TMSRegDate, 
 s.TMSAllowanceDate, 
 s.TMSNextRenewalDate, 
 s.TLAppNo, 
 s.TLPubNo, 
 s.TLRegNo, 
 s.TLFilDate, 
 s.TLPubDate, 
 s.TLRegDate, 
 s.TLAllowanceDate, 
 s.TLNextRenewalDate, 
 s.UpdateAppNo, 
 s.UpdatePubNo, 
 s.UpdateRegNo, 
 s.UpdateFilDate, 
 s.UpdatePubDate, 
 s.UpdateRegDate, 
 s.UpdateAllowanceDate, 
 s.UpdateNextRenewalDate, 
 s.UpdateGoods, 
 s.MarkAppNo,
 s.MarkPubNo,
 s.MarkRegNo,
 s.MarkFilDate,
 s.MarkPubDate,
 s.MarkRegDate,
 s.MarkAllowanceDate,
 s.MarkNextRenewalDate,
 s.UpdateGoodsCount,
 isnull(s.Exclude,0) as Exclude, 
  cast(s.LastWebUpdate as datetime2) as LastWebUpdate,
 t.RespOffice,
 t.ClientId,
 t.AgentId,
 t.Attorney1Id,
 t.Attorney2Id,
 t.Attorney3Id,
 ts.ActiveSwitch,
 t.TrademarkName,
 s.tStamp
 From tblTLSearch s
 Inner join tblTmkTrademark t on s.TMSTmkId=t.TmkId
 INNER JOIN tblTmkTrademarkStatus ts ON t.TrademarkStatus = ts.TrademarkStatus
 Where s.MarkAppNo > '' or  s.MarkPubNo > '' or s.MarkRegNo > '' or s.MarkFilDate > '' or 
 s.MarkPubDate > '' or s.MarkRegDate > '' or s.MarkAllowanceDate > '' or s.MarkNextRenewalDate > '' or s.UpdateGoodsCount > 0 
GO

ALTER PROCEDURE [dbo].[procTLMarkBiblio]
  @Action int=0,
  @TLTmkIds as TVP_RecId readonly,
  @MarkUpdateFlags bit=0,
  @TLSearch as TVP_TLSearch readonly
as
Begin
   Set NoCount On
   

   Declare @EntityFilterType char(1)
   Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)

   -- mark fields with discrepancy (from screen)
   If @Action=0
   Begin
        Declare @Ids as TVP_RecId
        Insert into @Ids(Id) Select TmkId from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType)
		Exec procTLMarkBiblio @Action=3,@TLTmkIds=@Ids

		If (@MarkUpdateFlags=1)
		Begin
			Update s Set
			s.UpdateAppNo = case when MarkAppNo > '' then 1 else 0 end, 
			 s.UpdatePubNo= case when MarkPubNo > '' then 1 else 0 end,  
			 s.UpdateRegNo= case when MarkRegNo > '' then 1 else 0 end,  
			 s.UpdateFilDate= case when MarkFilDate > '' then 1 else 0 end,  
			 s.UpdatePubDate= case when MarkPubDate > '' then 1 else 0 end,  
			 s.UpdateRegDate= case when MarkRegDate > '' then 1 else 0 end,  
			 s.UpdateAllowanceDate= case when MarkAllowanceDate > '' then 1 else 0 end,  
			 s.UpdateNextRenewalDate= case when MarkNextRenewalDate > '' then 1 else 0 end,  
			 s.UpdateGoods= case when UpdateGoodsCount > 0 then 1 else 0 end,  
			 s.UpdateTrademarkName= case when t4.TrademarkName > '' and  t4.TrademarkName <> t3.TrademarkName then 1 else 0 end,  
			 s.RefreshUpdateFlag=0
			From tbltlSearch s Inner Join @Ids t2 on t2.Id=s.TMSTmkId 
			Inner Join tblTmkTrademark t3 With (Nolock) on t3.TmkId=s.TMSTmkId
			Left Join tblTLSearchTrademarkName t4 With (Nolock) on t4.TLTmkId=s.TLTmkId
			Where s.RefreshUpdateFlag=1 or s.TMSUpdNo=1 or s.TMSUpdDate=1
		End	
     End

	 --for number standardization (TMSUpdNo means with TMS number updates)
	 Else If @Action=1
	 Begin
	    Select s.TLTmkId, s.TMSCaseNumber,s.TMSCountry,s.TMSSubcase,s.TMSCaseType,
          isnull(s.TMSAppNo,'') as TMSAppNo, isnull(s.TMSPubNo,'') as TMSPubNo,isnull(s.TMSRegNo,'') as TMSRegNo,
		  s.TMSFilDate,s.TMSPubDate,s.TMSRegDate,s.TMSStdAppNo,s.TMSStdPubNo,s.TMSStdRegNo
		  from tbltlSearch s With (Nolock)  Inner Join fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) filter on filter.TmkId=s.TMSTmkId
		  Where --(s.TMSUpdNo=1 or s.RefreshUpdateFlag=1) and 
          ((s.TLAppNo > '' and s.TMSAppNo > '') or
           (s.TLPubNo > '' and s.TMSPubNo > '') or
           (s.TLRegNo > '' and s.TMSRegNo > '' ))  
		   Order By TMSCountry,TMSCaseType --important
     End

     -- save standardized numbers
     Else If @Action=2
	    Update s set s.TMSStdAppNo=t2.TMSStdAppNo, s.TMSStdPubNo=t2.TMSStdPubNo, s.TMSStdRegNo=t2.TMSStdRegNo,s.TMSUpdNo=0,s.RefreshUpdateFlag=1 from tblTLSearch s inner join @TLSearch t2 on s.TLTmkId=t2.TLTmkId 
		 
     -- mark fields with discrepancy (from update proc)
     Else If @Action=3
	 Begin
       
	    Select case when isnumeric(s.class)=1 and s.Class not like '%.%' then cast(s.class as int) else -99 end as class, s.classid,tmkid Into #tmpTmkStandardGoods from tblTmkStandardGood s inner join tblTmkTrademarkClass t on s.ClassId = t.ClassId 
		Inner Join tbltlSearch t2 on t2.TMSTmkId=t.TmkId Inner Join @TLTmkIds t3 on t3.Id=t2.TMSTmkId --we are passing the TmkId (@TLTmkIds)
		--Where isnumeric(s.class)=1  
		
	    Update s Set
		 s.MarkAppNo = case when (case when s.TMSStdAppNo is null or s.TMSStdAppNo='' then 0 else cast(s.TMSStdAppNo as bigint) end <>  cast(s.TLStdAppNo as bigint)) and s.TLStdAppNo > '' then '*' else '' end,
		 s.MarkPubNo = case when (s.TMSStdPubNo <>  s.TLStdPubNo or s.TMSStdPubNo is null) and s.TLStdPubNo > '' then '*' else '' end,
		 s.MarkRegNo = case when (case when s.TMSStdRegNo is null or s.TMSStdRegNo='' then 0 else cast(s.TMSStdRegNo as bigint) end <>  cast(s.TLStdRegNo as bigint)) and s.TLStdRegNo > '' then '*' else '' end,
		 s.MarkFilDate = case when (s.TMSFilDate <>  s.TLFilDate or s.TMSFilDate is null) and s.TLFilDate is not null then '*' else '' end,
		 s.MarkPubDate = case when (s.TMSPubDate <>  s.TLPubDate or s.TMSPubDate is null) and s.TLPubDate is not null then '*' else '' end,
		 s.MarkRegDate = case when (s.TMSRegDate <>  s.TLRegDate or s.TMSRegDate is null) and s.TLRegDate is not null then '*' else '' end,
		 s.MarkAllowanceDate = case when (s.TMSAllowanceDate <>  s.TLAllowanceDate  or s.TMSAllowanceDate is null) and s.TLAllowanceDate is not null then '*' else '' end,
		 s.MarkNextRenewalDate = case when (s.TMSNextRenewalDate <>  s.TLNextRenewalDate  or s.TMSNextRenewalDate is null) and s.TLNextRenewalDate is not null then '*' else '' end,
		 s.UpdateGoodsCount = (select Count(*) from tblTLSearchGoods g1 
									 Left Join #tmpTmkStandardGoods g2 on g2.TmkId = t.TmkId 
										   --and cast(g1.class as int) = cast(g2.class as int)
										   and cast(g1.class as int) = g2.class
									 Where g1.TLTmkID = s.TLTmkID 
										  and IsNumeric(g1.Class) = 1 
										  and g2.TmkId is null),
		 s.RefreshUpdateFlag = case when s.TMSUpdNo=1 or s.TMSUpdDate=1 then 1 else s.RefreshUpdateFlag end,
		 s.TMSUpdDate=0
		From tbltlSearch s Inner Join tblTmkTrademark t With (Nolock) on s.TMSTmkId=t.TmkId 
		Inner Join @TLTmkIds t2 on t2.Id=s.TMSTmkId Where s.TLAppNo > '' --we are passing the TmkId (@TLTmkIds)


     End
		

End
GO

ALTER PROCEDURE [dbo].[procTLPTO_RecordClear]
	@TLTmkId int
AS

set nocount on

/* Main TL table */
UPDATE tblTLSearch 
	SET TLAppNo = '', TLPubNo = '', TLRegNo = '', TLFilDate = Null, TLPubDate = Null, TLRegDate = Null, TLAllowanceDate=null,  TLNextRenewalDate=null,
	TLStdAppNo = '', TLStdPubNo = '', TLStdRegNo = '', 
	TLTempAppNo = '', TLTempPubNo = '', TLTempRegNo = '', TLYearAppNo = '',TLYearPubNo = '', TLYearRegNo = '',
	TLCityAppNo = '', TLCityPubNo = '', TLCityRegNo = '', MarkAppNo = '', MarkPubNo = '', MarkRegNo = '', MarkFilDate = '', MarkPubDate = '', MarkRegDate = '', 
	ExcludeCompare = 0, LastWebCheckStart = Null, LastWebCheckDate = NULL, LastWebUpdate = Null, LastNumFmtDate = Null  
WHERE TLTmkId = @TLTmkId


/* Biblio */
UPDATE tblTLSearchBiblio 
SET AppNo = '', PubNo = '', RegNo = '', FilDate = Null, 
	PubDate = Null, RegDate = Null, FilingLanguage = '', AllowanceDate=null, NextRenewalDate=null, 
	FilingLanguageDesc = '', LastWebUpdate = Null ,LastRenewalDesc='',CurrentStatus='',StatusDate=null
WHERE TLTmkId = @TLTmkId
 
/* Search Tables */
delete from tblTLSearchAction where TLTmkId = @TLTmkId

delete from tblTLSearchAssignment where TLTmkId = @TLTmkId
delete from tblTLSearchAssignor where TLTmkId = @TLTmkId
delete from tblTLSearchBiblio_US where TLTmkID = @TLTmkId
delete from tblTLSearchGoods where TLTmkID = @TLTmkId
delete from tblTLSearchTrademarkName where TLTmkId = @TLTmkId
--delete from tblTLSearchValidRenActions where TLTmkId = @TLTmkId
delete from tblTLSearchApplicant where TLTmkID = @TLTmkId
delete from tblTLSearchImage where TLTmkID = @TLTmkId
delete from tblTLSearchTrademarkName where TLTmkID = @TLTmkId
delete from tblTLSearchTTAB where TLTmkID = @TLTmkId
delete from tblTLSearchDocuments where TLTmkID = @TLTmkId

/*Update Log Tables*/
delete from tblTLUpdLogAction where TLTmkId = @TLTmkId
delete from tblTLUpdLogBiblio where TLTmkId = @TLTmkId
delete from tblTLUpdLogTrademarkName where TLTmkId = @TLTmkId
delete from tblTLUpdLogGoods where TLTmkID = @TLTmkId
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[procTLUpdateBiblio]
	@TLTmkId int=0,
	@UpdatedBy varchar(25),
	@Result int Output,
	@LastWebUpdateFrom datetime = null,
	@LastWebUpdateTo datetime = null,
	@TMSCaseNumber varchar(25) = null,
	@Client varchar(max) = null,
	@ActiveSwitch bit = 0,
	@TMSCountry varchar(max) = null
AS
	
Declare @TLTmkIds as TVP_RecId
Set NoCount on


If @TLTmkId > 0
  Insert Into @TLTmkIds(Id) Values(@TLTmkId)

Else Begin
  Declare @EntityFilterType char(1)
  Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)

  Declare @RespOfficeTmkModify varchar(max)
  Set @RespOfficeTmkModify = cast(SESSION_CONTEXT(N'RespOfficeTmkModify') as varchar)

  Declare @RespOffice varchar(max)
  Set @RespOffice = cast(SESSION_CONTEXT(N'RespOffice') as varchar)
  
  Insert Into @TLTmkIds(Id)
  Select s.TLTmkId from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk
	 Inner Join tblTLSearch s on s.TMSTmkId=tmk.TmkId
	 Where @RespOffice is null or 
	      (@RespOffice is not null and  @RespOfficeTmkModify  like '%|'+ tmk.RespOffice + '|%') 
End


/* get old and new values, get update flags for each field */
Select 
		t1.TLTmkId, t2.TmkId, t2.TrademarkStatus as NewTrademarkStatus,t2.TrademarkStatus as OldTrademarkStatus,
		t2.AppNumber as OldAppNo, t2.PubNumber as OldPubNo, t2.RegNumber as OldRegNo,
		t1.TLAppNo as NewAppNo, t1.TLPubNo as NewPubNo, t1.TLRegNo as NewRegNo,
		t2.FilDate as OldFilDate, t2.PubDate as OldPubDate, t2.RegDate as OldRegDate, t2.AllowanceDate as OldAllowanceDate, --t2.NextRenewalDate as OldNextRenewalDate,
		t1.TLFildate as NewFilDate, t1.TLPubDate as NewPubDate, t1.TLRegDate as NewRegDate, t1.TLAllowanceDate as NewAllowanceDate, t1.TLNextRenewalDate as NewNextRenewalDate,
		t2.PriDate as OldPriDate, t2.LastRenewalDate as OldLastRenewalDate, t2.NextRenewalDate as OldNextRenewalDate,
		t1.UpdateAppNo, t1.UpdatePubNo,	t1.UpdateRegNo,	t1.UpdateFildate,  t1.UpdatePubDate,
		UpdateRegDate, UpdateAllowanceDate, UpdateNextRenewalDate, UpdateGoods Into #tmpTLUpdTmkBiblio
from tblTLSearch t1 With (Nolock)
	inner join tblTmkTrademark t2 With (Nolock) on t1.TMSTmkID = t2.TmkId
    left join tblClient t3 With (Nolock) on t2.ClientId = t3.ClientId
	inner join @TLTmkIds t4 on t4.Id=t1.TLTmkId
	INNER JOIN tblTmkTrademarkStatus t5 WITH (NOLOCK) ON t2.TrademarkStatus = t5.TrademarkStatus
	Where (t1.Exclude = 0  or t1.Exclude is null)  and 	(@TMSCaseNumber is null or t2.CaseNumber = @TMSCaseNumber) and
		    (@Client is null or @Client LIKE '%"' + t3.Client + '"%') and
		    (@TMSCountry is null or @TMSCountry LIKE '%"' + t1.TMSCountry + '"%') and
		    (@LastWebUpdateFrom is null or t1.LastWebUpdate >= @LastWebUpdateFrom) and 
		    (@LastWebUpdateTo is null or t1.LastWebUpdate <= @LastWebUpdateTo) AND
			(@ActiveSwitch = 0 or t5.ActiveSwitch = @ActiveSwitch)


Set @Result=1

/* return immediately when nothing to update*/
If not exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateAppno = 1 or  UpdateFilDate = 1 or UpdatePubNo = 1 or UpdatePubDate = 1 
	or UpdateRegNo = 1 or UpdateRegDate = 1 or UpdateAllowanceDate = 1 or UpdateNextRenewalDate = 1 or UpdateGoods = 1) 
Begin
  Set @Result=0
  Return
End
	
 
/*
	FIELD CODES FOR LOGS:
		AN - AppNo
		FD - FilDate
		PN - PubNo
		PD - PubDate
		RD - RegDate
		RN - RegNo
		WD - AllowanceDate
		ND = NextRenewalDate
*/
Declare @ChangeDate datetime = getdate()

/* automatically determine trademark status based on existing and new values*/
Update t set t.NewTrademarkStatus = case when st.CPiTmkStatus = 1 or st.TrademarkStatus='Allowed' then 
	            Case 
					When (t.OldRegDate Is Not Null OR isnull(t.OldRegNo,'') > '' or (t.UpdateRegNo = 1 and t.NewRegNo > '') or (t.UpdateRegDate = 1 and t.NewRegDate is not null)) Then 'Registered'
					When (t.OldAllowanceDate Is Not Null  or (t.UpdateAllowanceDate = 1 and t.NewAllowanceDate is not null)) Then 'Allowed'
					When (t.OldPubDate Is Not Null OR isnull(t.OldPubNo,'') > '' or (t.UpdatePubDate = 1 and t.NewPubDate is not null) or (t.UpdatePubNo = 1 and t.NewPubNo > '')) Then 'Published'
					When (t.OldFilDate Is Not Null OR isnull(t.OldAppNo,'') > '') Then 'Pending'
					Else 'Unfiled'
				End
				else t.OldTrademarkStatus end
	from #tmpTLUpdTmkBiblio t 
	     inner join tblTmkTrademarkStatus st With (Nolock) on st.TrademarkStatus=t.OldTrademarkStatus

Begin Try

	Begin Transaction
	
	/* update trademark record*/
	Update tmk
		set AppNumber = case when t.UpdateAppno = 1 then t.NewAppNo else AppNumber end,
			PubNumber = case when t.UpdatePubNo = 1 then t.NewPubNo else PubNumber end,
			RegNumber = case when t.UpdateRegNo = 1 then t.NewRegNo else RegNumber end,
			FilDate = case when t.UpdateFilDate = 1 then t.NewFilDate else FilDate end,
			PubDate = case when t.UpdatePubDate = 1 then t.NewPubDate else PubDate end,
			RegDate = case when t.UpdateRegDate = 1 then t.NewRegDate else RegDate end,
			AllowanceDate = case when t.UpdateAllowanceDate = 1 then t.NewAllowanceDate else AllowanceDate end,
			NextRenewalDate = case when t.UpdateNextRenewalDate = 1 then t.NewNextRenewalDate else NextRenewalDate end,
			TrademarkStatus = t.NewTrademarkStatus,
			TrademarkStatusDate = case when TrademarkStatus <> t.NewTrademarkStatus then DateAdd(Day, 0, DateDiff(Day, 0, getdate())) else TrademarkStatusDate end,   
			UpdatedBy = @UpdatedBy, 
			LastUpdate = @ChangeDate
    From tblTmkTrademark tmk inner join #tmpTLUpdTmkBiblio t on tmk.TmkId=t.TmkId
	
	Update s
		set TMSAppNo = case when t.UpdateAppno = 1 then t.NewAppNo else TMSAppNo end,
			TMSPubNo = case when t.UpdatePubNo = 1 then t.NewPubNo else TMSPubNo end,
			TMSRegNo = case when t.UpdateRegNo = 1 then t.NewRegNo else TMSRegNo end,
			TMSStdAppNo = case when t.UpdateAppno = 1 then TLStdAppNo else TMSStdAppNo end,
			TMSStdPubNo = case when t.UpdatePubNo = 1 then TLStdPubNo else TMSStdPubNo end,
			TMSStdRegNo = case when t.UpdateRegNo = 1 then TLStdRegNo else TMSStdRegNo end,
			TMSFilDate = case when t.UpdateFilDate = 1 then t.NewFilDate else TMSFilDate end,
			TMSPubDate = case when t.UpdatePubDate = 1 then t.NewPubDate else TMSPubDate end,
			TMSRegDate = case when t.UpdateRegDate = 1 then t.NewRegDate else TMSRegDate end,
			TMSAllowanceDate = case when t.UpdateAllowanceDate = 1 then t.NewAllowanceDate else TMSAllowanceDate end,
			TMSNextRenewalDate = case when t.UpdateNextRenewalDate = 1 then t.NewNextRenewalDate else TMSNextRenewalDate end
	From tblTLSearch s inner join #tmpTLUpdTmkBiblio t on s.TMSTmkId=t.TmkId

	   
    Declare @JobId int
	Declare @UpdateSource char(1)='I'
	Declare @RecCount int
	Select @RecCount = Count(*) from @TLTmkIds

	if (@RecCount > 1) 
	   Set @UpdateSource='M'

    Insert Into tblTLJob(SchedId,JobDesc,JobUser,JobSource,JobType,CurrTaskStatus) Values(0,'Biblio Update',@UpdatedBy,@UpdateSource,5,'')
    Set @JobId =  scope_identity()
	Set @Result=@JobId
	
	
	/* create logs for each field on biblio	*/			
	Insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
		Select TmkId, @ChangeDate, 'AN', TLTmkId, OldAppNo, NewAppNo, @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdateAppNo = 1

	Insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'FD', TLTmkId, dbo.fnFormatDateToDisplay(OldFilDate), dbo.fnFormatDateToDisplay(NewFilDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdateFilDate = 1

	Insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
		Select TmkId, @ChangeDate, 'PN', TLTmkId, OldPubNo, NewPubNo, @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdatePubNo = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'PD', TLTmkId, dbo.fnFormatDateToDisplay(OldPubDate), dbo.fnFormatDateToDisplay(NewPubDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdatePubDate = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'RN', TLTmkId, OldRegNo, NewRegNo, @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdateRegNo = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus,OldNextRenewalDate)
			Select TmkId, @ChangeDate, 'RD', TLTmkId, dbo.fnFormatDateToDisplay(OldRegDate), dbo.fnFormatDateToDisplay(NewRegDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus,OldNextRenewalDate
    From #tmpTLUpdTmkBiblio Where UpdateRegDate = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'WD', TLTmkId, dbo.fnFormatDateToDisplay(OldAllowanceDate), dbo.fnFormatDateToDisplay(NewAllowanceDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
	From #tmpTLUpdTmkBiblio Where UpdateAllowanceDate = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'ND', TLTmkId, dbo.fnFormatDateToDisplay(OldNextRenewalDate), dbo.fnFormatDateToDisplay(NewNextRenewalDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
	From #tmpTLUpdTmkBiblio Where UpdateNextRenewalDate = 1


	/* update goods, log changes to log table */
	if Exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateGoods=1)  
	begin
		declare @GoodsTempTable table (TmkId int, ClassId varchar(5), Goods nvarchar(max))

        insert into @GoodsTempTable (TmkId, ClassId, Goods)
		select s.TMSTmkID, t2.ClassId, t1.Goods
        from tblTLSearchGoods t1 With (Nolock)
					inner join (select sg.*,cast(sg.class as int) as intclass  from tblTmkStandardGood sg where ISNUMERIC(class)=1 and Class not like '%.%') t2
					 on t2.intclass=cast(t1.class as int)
					 inner join tblTLSearch s With (Nolock) on s.TLTmkId=t1.TLTmkId
					left outer join tblTmkTrademarkClass t3 With (Nolock) on  t2.ClassId = t3.ClassId and t3.TmkId=s.TMSTmkId
					inner join #tmpTLUpdTmkBiblio t4 on t4.TmkId=s.TMSTmkId
		where t2.classtype = 'Int.'
					and IsNumeric(t1.Class) = 1
					and t3.TmkId is null       
			
		insert into tblTmkTrademarkClass (TmkId, ClassId, Goods)
		select t1.TmkId, ClassId, Goods
		from @GoodsTempTable t1 inner join #tmpTLUpdTmkBiblio t2 on t1.TmkId=t2.TmkId
		
		insert into tblTLUpdLogGoods (TMSTmkID, ChangeDate, Class, TMSClassID, TLTmkID, Goods, UpdateSource, ChangedBy, JobId)
		select t1.TmkId, @ChangeDate, t1.ClassId, t1.ClassId , t2.TLTmkId, Goods, @UpdateSource, @UpdatedBy, @JobId
		from @GoodsTempTable t1 inner join #tmpTLUpdTmkBiblio t2 on t1.TmkId=t2.TmkId
	end

	/* Generate Law Actions when date fields are changed*/
	if Exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateFilDate = 1 or UpdatePubDate = 1 or UpdateRegDate = 1 or UpdateAllowanceDate = 1 or UpdateNextRenewalDate = 1)  
	begin


        Declare  @TmkId int, @IsChgFilDate as bit, @IsChgPubDate as bit, @IsChgRegDate as bit
		Declare @IsChgAllowanceDate as bit, @IsChgLastRenewalDate as bit, @IsChgNextRenewalDate as bit
		Declare @OldLastRenewalDate date


		declare rst cursor for select t.TmkId,t.UpdateFilDate,t.UpdatePubDate,t.UpdateRegDate,t.UpdateAllowanceDate,t.UpdateNextRenewalDate,
		                              --Case When tmk.NextRenewalDate Is Null then 1 else 0 end,
									  tmk.LastRenewalDate From #tmpTLUpdTmkBiblio t Inner Join tblTmkTrademark tmk 
		                              on tmk.TmkId=t.TmkId Where t.UpdateFilDate = 1 or t.UpdatePubDate = 1 or t.UpdateRegDate = 1 or t.UpdateAllowanceDate = 1 or t.UpdateNextRenewalDate = 1
		Open rst 
        Fetch Next From rst Into @TmkId,@IsChgFilDate,@IsChgPubDate,@IsChgRegDate,@IsChgAllowanceDate,@IsChgNextRenewalDate,@OldLastRenewalDate

		While @@FETCH_STATUS = 0
        Begin

		    -- if old lastrenewaldate is not null then don't update the next renewal date because this was already updated based on -- last renewal date 
		    Select @IsChgNextRenewalDate=CASE When @IsChgRegDate=1 and @OldLastRenewalDate is null THEN 1 ELSE 0 END

			Declare @TmkIds as TVP_TmkActGen;
			Insert Into @TmkIds(TmkId,IsChgCtryCaseType,IsChgFilDate,IsChgPubDate,IsChgRegDate,IsChgPriDate,IsChgAllowDate,IsChgLastRenDate,IsChgNextRenDate) 
			Values(@TmkId,0,@IsChgFilDate,@IsChgPubDate,@IsChgRegDate,0,@IsChgAllowanceDate,@IsChgLastRenewalDate,@IsChgNextRenewalDate) 

			Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'ScrUpd', @CreatedBy = @UpdatedBy,@JobId_TL=@JobId

			If @IsChgNextRenewalDate=1
			Begin
				Update tmk Set tmk.NextRenewalDate=d1.DueDate From tblTmkTrademark tmk Inner Join tblTmkActionDue a1 on a1.TmkId=tmk.TmkID
					 Inner Join tblTmkDueDate d1 On d1.ActID=a1.ActId 
				  Where Tmk.TmkId=@TmkId And d1.ActionDue='First Renewal' and a1.ActionType='Renewal' and d1.JobId_TL=@JobId

                Update biblioLog Set biblioLog.NewNextRenewalDate = tmk.NextRenewalDate From tblTLUpdLogBiblio biblioLog Inner Join tblTmkTrademark tmk 
				       on biblioLog.TMSTmkID=tmk.TmkId Where biblioLog.ChangeField='RD'
			End
        
           Fetch Next From rst Into @TmkId,@IsChgFilDate,@IsChgPubDate,@IsChgRegDate,@IsChgAllowanceDate,@IsChgNextRenewalDate,@OldLastRenewalDate
	    End
        Close rst
        DeAllocate rst

	end

	
	-- refresh discrepancy markers
	exec procTLMarkBiblio @Action=3,@TLTmkIds=@TLTmkIds

	-- clear update flags
	Update t1 Set
	    UpdateAppno = 0,
		UpdatePubNo	= 0,
		UpdateRegNo = 0,
		UpdateFilDate = 0,
		UpdatePubDate = 0,
		UpdateRegDate = 0,
		UpdateAllowanceDate = 0,
		UpdateNextRenewalDate = 0,
		UpdateGoods = 0
    from tblTLSearch t1 Inner Join #tmpTLUpdTmkBiblio t2 on t1.TLTmkId=t2.TLTmkId
	
	Commit Transaction
End Try
Begin Catch
	
	RollBack Transaction
	declare @errorMessage varchar(max) = ERROR_MESSAGE()
	RAISERROR (@errorMessage, 12, 1)
	
End Catch
GO

ALTER PROCEDURE [dbo].[procTLSaveParsedData_EM_Main]
  @JobId int
AS

Set NoCount On


/*
  A. Dump to temp tables
*/

--1. biblio
Declare @tmpSearchBiblio Table(
	TLTmkId int,
	AppNo nvarchar(20),
	RegNo nvarchar(20),
	FilDate date,
	RegDate date,
	FilingLanguageDesc nvarchar(10),
	CurrentStatus nvarchar(max)
	)

Insert Into @tmpSearchBiblio (TLTmkId,AppNo,RegNo,FilDate,RegDate,CurrentStatus,FilingLanguageDesc)
Select RecId, replace(IsNull(number,''),'W',''),replace(IsNull(number,''),'W',''),filingdate,RegDate,status,firstlang
From (Select RecId, FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchBiblio' and JobId=@JobId ) tmp
Pivot(Max(FieldValue) For FieldName In (number,filingdate,RegDate,status,firstlang)) As tmpPvt

--exclude those with no match in trademark data,  possible download bad match 
Delete t From @tmpSearchBiblio t Inner Join tblTLSearch s on s.TLTmkId=t.TLTmkId
 Where (t.FilDate <> s.TMSFilDate And s.TMSFilDate is not null)
       
Delete l From tblTLParsedDataLog l Where JobId=@JobId and l.RecId Not in (Select TLTmkId From @tmpSearchBiblio)


-- 2. TrademarkName
Declare @tmpSearchTrademarkName Table(
	TLTmkId int,
	TrademarkName varchar(1000)
	) 
Insert Into @tmpSearchTrademarkName(TLTmkId,TrademarkName)
Select RecId,IsNull(name,'')
From (Select RecId, FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchTrademarkName' and JobId=@JobId ) tmp
Pivot(Max(FieldValue) For FieldName In (name)) As tmpPvt


 --3. Applicant
Declare @tmpSearchApplicant Table(
	TLTmkId int,
	OrderofEntry smallint,
	Applicant nvarchar(100),
	ApplicantAddress nvarchar(1000))


Insert Into @tmpSearchApplicant(TLTmkId,OrderOfEntry,Applicant,ApplicantAddress)
Select RecId,OrderOfEntry,IsNull(name,''),postaladdress
From (Select RecId,OrderOfEntry,FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchApplicant' and JobId=@JobId ) tmp
Pivot(Max(FieldValue) For FieldName In (name,postaladdress)) As tmpPvt

--4. Goods
Declare @tmpSearchGoods Table(
	TLTmkId int,
	OrderofEntry smallint,
	Class varchar(50),
	Goods varchar(max))

	
Insert Into @tmpSearchGoods(TLTmkId,OrderOfEntry,Class,Goods)
Select RecId,OrderOfEntry,replicate('0',2-len(number)) + number,value
From (Select RecId, OrderOfEntry, FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchGoods' and JobId=@JobId ) tmp
Pivot(Max(FieldValue) For FieldName In (number,value)) As tmpPvt



--5: Priority
Declare @tmpSearchPriority Table(
	TLTmkId int,
	OrderofEntry smallint,
	CountryName varchar(50),
	AppNo varchar(30),
	FilDate date,
	AppStatus varchar(50))
	
Insert Into @tmpSearchPriority(TLTmkId,OrderOfEntry,CountryName,AppNo,FilDate,AppStatus)
Select RecId,OrderOfEntry,Country,ApplicationNumber,FilingDate,[Status]
From (Select RecId, OrderOfEntry, FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchPriority' and JobId=@JobId ) tmp
Pivot(Max(FieldValue) For FieldName In (Country,ApplicationNumber,FilingDate,[Status])) As tmpPvt


--6. Image
Declare @tmpSearchImage Table(
	TLTmkId int,
	OrderOfEntry smallint,
	OrigFileName nvarchar(200),
    NewFileName nvarchar(200),
	OrigFullPath nvarchar(255),
    NewFullPath nvarchar(255),
	FileId int)

Insert Into @tmpSearchImage(TLTmkId,OrderOfEntry,OrigFileName,NewFileName,OrigFullPath,NewFullPath,FileId)
Select RecId,OrderOfEntry,OrigFileName,NewFileName,OrigFullPath,NewFullPath,FileId
From (Select RecId, OrderOfEntry,FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchImage' and JobId=@JobId And OrderOfEntry > 0) tmp
Pivot(Max(FieldValue) For FieldName In (OrigFileName,NewFileName,OrigFullPath,NewFullPath,FileId)) As tmpPvt


--7. Correspondence
Declare @tmpSearchCorrespondence Table(
	TLTmkId int,
	OrderOfEntry smallint,
	[Subject] nvarchar(1000),
    FilingNumber nvarchar(20),
	MailDate date)
	
Insert Into @tmpSearchCorrespondence(TLTmkId,OrderOfEntry,FilingNumber,[Subject],MailDate)
Select RecId,OrderOfEntry,[2] as FilingNumber,[3] as [Subject],[4] as MailDate
From (Select RecId, OrderOfEntry,FieldName, FieldValue From tblTLParsedDataLog
                    Where TableName='tmpTLSearchCorrespondence' and JobId=@JobId) tmp
Pivot(Max(FieldValue) For FieldName In ([2],[3],[4])) As tmpPvt


/*
  B. Insert/Update data to real tables
*/

   Declare @LastWebUpdate datetime
   Set @LastWebUpdate = getdate()
   
   -- Bibliographic Data  
   Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate,CurrentStatus,FilingLanguageDesc,LastWebUpdate) 
           Select t1.TLTmkID,t1.AppNo, t1.RegNo, t1.FilDate,t1.RegDate, t1.CurrentStatus,t1.FilingLanguageDesc, @LastWebUpdate 
        From @tmpSearchBiblio t1 Left Join tblTLSearchBiblio t2 ON t1.TLTmkID = t2.TLTmkID Where t2.TLTmkID IS NULL 


   Update t1 Set  t1.AppNo = t2.AppNo, t1.RegNo = t2.RegNo,t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
             t1.CurrentStatus=t2.CurrentStatus,t1.FilingLanguageDesc=t2.FilingLanguageDesc,
             t1.LastWebUpdate = @LastWebUpdate
      From tblTLSearchBiblio t1 Inner Join @tmpSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where  (t1.AppNo <> t2.AppNo Or t1.RegNo <> t2.RegNo Or 
               (t1.CurrentStatus <> t2.CurrentStatus  Or t1.FilingLanguageDesc <> t2.FilingLanguageDesc Or 
               (t1.FilDate <> t2.FilDate Or (t1.FilDate Is Null and t2.FilDate Is not Null) Or (t1.FilDate Is Not Null and t2.FilDate Is Null)) Or
               (t1.RegDate <> t2.RegDate Or (t1.RegDate Is Null and t2.RegDate Is not Null) Or (t1.RegDate Is Not Null and t2.RegDate Is Null))))
                
   -- TrademarkName
   Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,LastWebUpdate) 
          Select t1.TLTmkID,t1.TrademarkName,@LastWebUpdate 
        From (@tmpSearchTrademarkName t1 Left Join tblTLSearchTrademarkName t2 ON t1.TLTmkID = t2.TLTmkID)
          Where t2.TLTmkID IS NULL

   Update t1 Set t1.TrademarkName = t2.TrademarkName,t1.LastWebUpdate =@LastWebUpdate
        From tblTLSearchTrademarkName t1 Inner Join @tmpSearchTrademarkName t2  ON t1.TLTmkID = t2.TLTmkID 
        Where t1.LastWebUpdate < @LastWebUpdate And (t1.TrademarkName <> t2.TrademarkName)

      
  -- Applicant/Owner
  Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress,LastWebUpdate)
          Select t1.TLTmkID, t1.OrderOfEntry, Left(t1.Applicant,100), Left(t1.ApplicantAddress,100),@LastWebUpdate 
        From @tmpSearchApplicant t1 Left Join tblTLSearchApplicant t2 ON t1.TLTmkID = t2.TLTmkID
             And t1.OrderOfEntry = t2.OrderOfEntry  Where t2.TLTmkID IS NULL 
  
  Update t1 Set t1.Applicant = Left(t2.Applicant,100),t1.ApplicantAddress = Left(t2.ApplicantAddress,100), t1.LastWebUpdate = @LastWebUpdate 
       From tblTLSearchApplicant t1 INNER JOIN @tmpSearchApplicant t2 ON t2.TLTmkID = t1.TLTmkID 
          And t1.OrderOfEntry = t2.OrderOfEntry Where t1.LastWebUpdate < @LastWebUpdate And t1.Applicant <> t2.Applicant 

  Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 
          Left Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
          Left Join tblTLSearchTrademarkName t3 On t1.TLTmkId=t3.TLTmkId
          Left Join tblTLSearchApplicant t4 On t1.TLTmkId=t4.TLTmkId
          Where t2.LastWebUpdate=@LastWebUpdate Or t3.LastWebUpdate=@LastWebUpdate Or t4.LastWebUpdate=@LastWebUpdate
          
   --Goods
   Delete From tblTLSearchGoods Where TLTmkId in (Select Distinct TlTmkId from @tmpSearchGoods)

   Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods, LastWebUpdate ) 
      Select t1.TLTmkID, t1.OrderofEntry, t1.Class, t1.Goods, @LastWebUpdate 
             From @tmpSearchGoods t1 Left Join tblTLSearchGoods t2 ON t2.TLTmkID=t1.TLTmkID AND t2.Class=t1.Class
             Where t2.TLTmkID IS NULL
   
   --Update t1 Set t1.Class = t2.[Class], t1.Goods = t2.[Goods],t1.LastWebUpdate= @LastWebUpdate 
   --       From tblTLSearchGoods t1 INNER JOIN @tmpSearchGoods t2 On t1.OrderofEntry = t2.OrderofEntry AND t1.TLTmkID = t2.TLTmkID
   --             Where t1.LastWebUpdate < @LastWebUpdate 

   -- Priority
   Insert Into tblTLSearchPriority(TLTmkId,OrderOfEntry,CountryName,AppNo,FilDate,[Status])
       Select t1.TLTmkId,t1.OrderOfEntry,t1.CountryName,t1.AppNo,t1.FilDate,t1.AppStatus
   From @tmpSearchPriority t1 Left Join tblTLSearchPriority t2 On t1.TLTmkId=t2.TLTmkId
        And t1.OrderOfEntry=t2.OrderOfEntry Where t2.TLTmkId Is Null

   Update t1 Set t1.CountryName = t2.CountryName, t1.AppNo = t2.AppNo,
		  t1.FilDate = t2.FilDate, t1.[Status]=t2.AppStatus,t1.LastWebUpdate= @LastWebUpdate 
          From tblTLSearchPriority t1 INNER JOIN @tmpSearchPriority t2 On t1.OrderofEntry = t2.OrderofEntry AND t1.TLTmkID = t2.TLTmkID
                Where t1.LastWebUpdate < @LastWebUpdate 

   --Image
   Insert Into tblTLSearchImage(TLTmkId,OrderOfEntry,OrigFileName,ImageDocPath,FileId,LastWebUpdate)
      Select t1.TLTmkID, t1.OrderofEntry, t1.OrigFileName, t1.NewFullPath, t1.FileId,@LastWebUpdate 
             From @tmpSearchImage t1 Left Join tblTLSearchImage t2 ON t2.TLTmkID=t1.TLTmkID AND t2.OrderOfEntry=t1.OrderOfEntry
             Where t2.TLTmkID IS NULL
   Update t1 Set t1.OrigFileName = t2.OrigFileName, t1.ImageDocPath = t2.NewFullPath, t1.FileId = t2.FileId,
                t1.LastWebUpdate= @LastWebUpdate 
          From tblTLSearchImage t1 INNER JOIN @tmpSearchImage t2 On t1.OrderofEntry = t2.OrderofEntry AND t1.TLTmkID = t2.TLTmkID
                Where t1.LastWebUpdate < @LastWebUpdate     

   Declare @UserId varchar(20)
   --get user id
   exec procTLJobUserGet @JobId = @JobId, @UserId = @UserId output
   
   -- auto add image to trademark image table
   if exists(Select 1 From tblPubOptions Where OptionKey='TL' and OptionSubKey='AutoCreateImageLink' And OptionValue in('yes','true','1'))   
   Begin
      
      Insert into tblTmkImage (ParentId, ImageTitle, ImageFile,ThumbnailFile,ImageTypeId,ImageDate,OrderOfEntry, FileId, Remarks,IsDefault,CreatedBy, UpdatedBy, DateCreated, LastUpdate)
  	  select distinct t2.TMSTmkId, 
			'Image from PTO', t1.NewFileName,cast(t1.FileId as varchar) + '_thumb' + right(t1.NewFileName,4),
			2,getdate(),IsNull(t4.LastOrderOfEntry,0) + 1, t1.FileId,
			'Uploaded by Trademark Links System on ' + convert(varchar(25), getdate(), 106)   as Remarks, Case When t5.ParentId is null then 1 else 0 end,
			@UserId as CreatedBy,
			@UserId as UserId,
			getdate(),
			getdate()
	  from @tmpSearchImage t1
	  	  inner join tblTLSearch t2 on t1.TLTmkId = t2.TLTmkId
		  Left Join tblTmkImage t3 On t3.ParentId=t2.TMSTmkId And t3.ImageTitle='Image from PTO'
		  Left Join (Select ParentId,Max(OrderOfEntry) As LastOrderOfEntry from tblTmkImage Group By ParentId) t4 On t4.ParentId=t2.TMSTmkId
		  Left Join (Select Distinct ParentId from tblTmkImage Where IsDefault=1) t5 On t5.ParentId=t2.TMSTmkId
          inner join @tmpSearchBiblio t6 on t1.TLTmkId = t6.TLTmkId -- needed so badly matched record image are not saved also		  
	  where t3.ParentId Is Null

		
   End

-- Correspondence   
Insert Into tblTLSearchCorrespondence(TLTmkId,OrderOfEntry,FilingNumber,[Subject],MailDate,LastWebUpdate)
      Select t1.TLTmkID, t1.OrderofEntry, t1.FilingNumber, t1.[Subject], t1.MailDate,@LastWebUpdate 
             From @tmpSearchCorrespondence t1 Left Join tblTLSearchCorrespondence t2 ON t2.TLTmkID=t1.TLTmkID AND t2.OrderOfEntry=t1.OrderOfEntry
             Where t2.TLTmkID IS NULL
             
   Update t1 Set t1.FilingNumber = t2.FilingNumber, t1.[Subject] = t2.[Subject], t1.MailDate = t2.MailDate,
                t1.LastWebUpdate= @LastWebUpdate 
          From tblTLSearchCorrespondence t1 INNER JOIN @tmpSearchCorrespondence t2 On t1.OrderofEntry = t2.OrderofEntry AND t1.TLTmkID = t2.TLTmkID
                Where t1.LastWebUpdate < @LastWebUpdate     


--Action Cut Off date (exclude all actions with base date earlier than the cut off)
if not exists(Select * From tblPubOptions Where OptionKey = 'TL' and OptionSubKey='ActionCutOffDate')
Insert Into tblPubOptions(OptionKey, OptionSubKey, OptionValue, OptionRemarks)
values('TL', 'ActionCutOffDate', '6', 'Actions below this date will not be included in updates')

declare @dteActionCutOff varchar(10)
Select @dteActionCutOff = OptionValue From tblPubOptions Where OptionKey = 'TL' and OptionSubKey = 'ActionCutOffDate'

declare @cutOffDate smalldatetime
if isnumeric(@dteActionCutOff)=1 and isdate(@dteActionCutOff)=0
begin
	--if numeric value, compose a cutoff date by using the puboptions' value as month 
	--and deduct it to the current date
	set @cutOffDate = dateadd(month, -convert(int, @dteActionCutOff), getdate())
end
else
	set @cutOffDate = convert(smalldatetime, @dteActionCutOff)

--Apply cut-off dates
Delete From @tmpSearchCorrespondence  Where  MailDate < @cutOffDate

-- add correspondence as action
Insert Into tblTLSearchAction(TLTmkId,SearchAction,BaseDate,OrderOfEntry,LastWebUpdate)
      Select TLTmkID, [Subject], MailDate, row_number() over (order by MailDate desc),@LastWebUpdate 
from (Select Distinct t1.TLTmkID, t1.[Subject], t1.MailDate
             From @tmpSearchCorrespondence t1 Left Join tblTLSearchAction t2 ON t2.TLTmkID=t1.TLTmkID AND t2.SearchAction=t1.[Subject]
             AND t2.BaseDate=t1.MailDate  Where t2.TLTmkID IS NULL) as rec              

Insert Into tblTLMapActionDueSource ( MapSearchAction, MapCountry)  
     Select Distinct t1.[Subject], 'EM'
          From @tmpSearchCorrespondence t1 Left Join tblTLMapActionDueSource t2 On t1.[Subject] = t2.MapSearchAction
      Where (t2.MapSearchAction) Is Null And t1.[Subject] > '' 
               


 -- auto add actions
   if exists(Select 1 From tblPubOptions Where OptionKey='TL' and OptionSubKey='HasAutoUpdateAction' And OptionValue in('yes','true','1'))   
   begin
       Declare @Result int
       Exec procTLUpdateAction	@UpdatedBy=@UserId,	@Result=@Result Output,	@DownloadJobId =@JobId
   end   

   --Update Lastwebupdate from tblTLSearch
   Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 
          Left Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
          Left Join tblTLSearchTrademarkName t3 On t1.TLTmkId=t3.TLTmkId
          Left Join tblTLSearchApplicant t4 On t1.TLTmkId=t4.TLTmkId
          Left Join tblTLSearchBiblio_US t5 On t1.TLTmkId=t5.TLTmkId
          Left Join tblTLSearchAction t6 On t1.TLTmkId=t6.TLTmkId
          Left Join tblTLSearchGoods t7 On t1.TLTmkId=t7.TLTmkId
          Where t2.LastWebUpdate=@LastWebUpdate Or t3.LastWebUpdate=@LastWebUpdate Or t4.LastWebUpdate=@LastWebUpdate Or
                t5.LastWebUpdate=@LastWebUpdate Or t6.LastWebUpdate=@LastWebUpdate Or t7.LastWebUpdate=@LastWebUpdate

  -- synchronize tblTLSearch TL Numbers and dates
  Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLPubNo=t2.PubNo,t1.TLRegNo=t2.RegNo,
         t1.TLFilDate=t2.FilDate,t1.TLPubDate=t2.PubDate,t1.TLRegDate=t2.RegDate,
         t1.TLAllowanceDate=t2.AllowanceDate, t1.TLNextRenewalDate=t2.NextRenewalDate,
         t1.TLStdAppNo=t2.AppNo, t1.TLStdPubNo=t2.PubNo, t1.TLStdRegNo=t2.RegNo  
         From tblTLSearch t1 
         inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
         inner join @tmpSearchBiblio t3 on t3.TLTmkId=t2.TLTmkId
	 	 
   
/*
  C. Cleanup those that are non-existing in the new download
*/

   
---- Goods
Delete t1 From tblTLSearchGoods t1
    Left Join @tmpSearchGoods t2 ON (t1.TLTmkID = t2.TLTmkID) AND (t1.Class = t2.Class) 
    Inner Join (Select RecId as TLTmkId From tblTLParsedDataLog Where JobId=@JobId and TableName='tmpTLSearchGoods') t3
   On t1.TLTmkId=t3.TLTmkId Where t2.TLTmkID Is Null 
GO

ALTER     PROCEDURE [dbo].[procTLUpdateBiblioPrint]
	@LastWebUpdateFrom datetime = null,
	@LastWebUpdateTo datetime = null,
	@TMSCaseNumber varchar(max) = null,
	@TMSCountry varchar(max) = null,
	@Client varchar(max) = null,
	@ActionType varchar(max) = null,
	@Exclude bit = null,
	@ActiveSwitch bit = 0
AS
	
Declare @TLTmkIds as TVP_RecId
Set NoCount on

  Declare @EntityFilterType char(1)
  Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)

  Declare @RespOfficeTmkModify varchar(max)
  Set @RespOfficeTmkModify = cast(SESSION_CONTEXT(N'RespOfficeTmkModify') as varchar)

  Declare @RespOffice varchar(max)
  Set @RespOffice = cast(SESSION_CONTEXT(N'RespOffice') as varchar)
  
  Insert Into @TLTmkIds(Id)
  Select s.TLTmkId from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk
	 Inner Join tblTLSearch s on s.TMSTmkId=tmk.TmkId
	 Where @RespOffice is null or 
	      (@RespOffice is not null and  @RespOfficeTmkModify  like '%|'+ tmk.RespOffice + '|%') 

/* get old and new values, get update flags for each field */
Select 
		t1.TLTmkId, t2.TmkId, t2.CaseNumber, t2.Country, t5.CountryName, t2.SubCase,
		t2.TrademarkName, t2.CaseType, t2.TrademarkStatus,
		t2.AppNumber as OldAppNo, t2.PubNumber as OldPubNo, t2.RegNumber as OldRegNo,
		t1.TLAppNo as NewAppNo, t1.TLPubNo as NewPubNo, t1.TLRegNo as NewRegNo,
		t2.FilDate as OldFilDate, t2.PubDate as OldPubDate, t2.RegDate as OldRegDate, t2.AllowanceDate as OldAllowanceDate, t2.NextRenewalDate as OldNextRenewalDate,
		t1.TLFildate as NewFilDate, t1.TLPubDate as NewPubDate, t1.TLRegDate as NewRegDate, t1.TLAllowanceDate as NewAllowanceDate, t1.TLNextRenewalDate as NewNextRenewalDate,
		t1.UpdateAppNo, t1.UpdatePubNo,	t1.UpdateRegNo,	t1.UpdateFildate,  t1.UpdatePubDate,
		UpdateRegDate, UpdateAllowanceDate, UpdateNextRenewalDate, UpdateGoods Into #MainTable
from tblTLSearch t1 With (Nolock)
	inner join tblTmkTrademark t2 With (Nolock) on t1.TMSTmkID = t2.TmkId
    left join tblClient t3 With (Nolock) on t2.ClientId = t3.ClientId
	left join tblPatCountry t5 With (Nolock) on t5.Country = t2.Country
	inner join @TLTmkIds t4 on t4.Id=t1.TLTmkId
	INNER JOIN tblTmkTrademarkStatus t6 WITH (NOLOCK) ON t2.TrademarkStatus = t6.TrademarkStatus
	Where (t1.Exclude = 0  or t1.Exclude is null)  and 	(@TMSCaseNumber is null or t2.CaseNumber like @TMSCaseNumber) and
		    (@TMSCountry is null or t2.Country like @TMSCountry) and (@Client is null or t3.Client like @Client) and
		    (@LastWebUpdateFrom is null or t1.LastWebUpdate >= @LastWebUpdateFrom) and 
		    (@LastWebUpdateTo is null or t1.LastWebUpdate <= @LastWebUpdateTo) 
			and (t1.UpdateAppNo = 1 or t1.UpdatePubNo = 1 or t1.UpdateRegNo = 1 or t1.UpdateFildate = 1 or t1.UpdatePubDate = 1 or 
		UpdateRegDate = 1 or UpdateAllowanceDate = 1 or UpdateNextRenewalDate = 1 or UpdateGoods = 1)
			AND (@ActiveSwitch = 0 OR t6.ActiveSwitch = @ActiveSwitch)

		select s.TMSTmkID as Goods_TmkID, t2.ClassId as Goods_ClassId, t1.Goods as Goods_Goods
		, ROW_NUMBER() OVER(PARTITION BY s.TMSTmkID ORDER BY t2.ClassId, t1.Goods) AS Goods_OrderOfEntry
		Into #SubTable
        from tblTLSearchGoods t1 With (Nolock)
					inner join (select sg.*,cast(sg.class as int) as intclass  from tblTmkStandardGood sg where ISNUMERIC(class)=1 and Class not like '%.%') t2
					 on t2.intclass=cast(t1.class as int)
					 inner join tblTLSearch s With (Nolock) on s.TLTmkId=t1.TLTmkId
					left outer join tblTmkTrademarkClass t3 With (Nolock) on  t2.ClassId = t3.ClassId and t3.TmkId=s.TMSTmkId
					inner join #MainTable t4 on t4.TmkId=s.TMSTmkId
		where t2.classtype = 'Int.'
					and IsNumeric(t1.Class) = 1
					and t3.TmkId is null  
					and t4.UpdateGoods = 1
			
Select COUNT(TmkId) OVER (PARTITION BY TmkID) AS DATA_MaxOrderOfEntry,
	ROW_NUMBER() OVER(PARTITION BY TmkID ORDER BY Goods_OrderOfEntry
				) AS DATA_OrderOfEntry, * 
from #MainTable MainTable
left join #SubTable SubTable on MainTable.TmkId = SubTable.Goods_TmkID
order by MainTable.CaseNumber, MainTable.CountryName, MainTable.SubCase
				, Goods_OrderOfEntry
GO

ALTER PROCEDURE [dbo].[procTL_SyncTMS_Update] @TmkID int AS

   IF EXISTS(SELECT TMSTmkID from tblTLSearch WHERE TMSTmkID=@TmkID)                   
   Begin
		UPDATE s
			   SET s.TMSCaseNumber = t.[CaseNumber], 
				   s.TMSCountry = t.[Country],
				   s.TMSSubCase = t.[SubCase],
				   s.TMSCaseType = t.[CaseType],
				   s.TMSUpdNo = case when isnull(t.[AppNumber],'') <> isnull(s.[TMSAppNo],'') or 
				                          isnull(t.[PubNumber],'') <> isnull(s.[TMSPubNo],'') or
										  isnull(t.[RegNumber],'') <> isnull(s.[TMSRegNo],'') then 1 else s.TMSUpdNo end,
				   s.TMSAppNo = t.[AppNumber],
				   s.TMSPubNo = t.[PubNumber],
				   s.TMSRegNo = t.[RegNumber],
				   s.TMSUpdDate = case when isnull(t.[FilDate],'') <> isnull(s.[TMSFilDate],'') or 
				                          isnull(t.[PubDate],'') <> isnull(s.[TMSPubDate],'') or
										  isnull(t.[RegDate],'') <> isnull(s.[TMSRegDate],'') then 1 else s.TMSUpdDate end,
				   s.TMSFilDate = t.[FilDate],
				   TMSPubDate = t.[PubDate],
				   TMSRegDate = t.[RegDate],
				   TMSAllowanceDate = t.[AllowanceDate],
				   TMSNextRenewalDate = t.[NextRenewalDate]
			  FROM tblTmkTradeMark t  INNER JOIN tblTLSearch s ON t.TmkId = s.TMSTmkID
			 
   End
   Else
    Begin
     EXEC procTL_SyncTMS_Insert @TmkID
   End
GO

ALTER PROCEDURE [dbo].[procTL_SyncTMS_Insert] @TmkID int = 0 AS

   
   IF @TmkID = 0 
     BEGIN
       INSERT INTO tblTLSearch (TMSTmkID, TMSCaseNumber, TMSCountry, TMSSubCase, TMSCaseType, TMSAppNo, TMSPubNo, TMSRegNo,  TMSFilDate, TMSPubDate, TMSRegDate, TMSAllowanceDate, TMSNextRenewalDate, DateCreated, CreatedBy)  
              SELECT tblTmkTradeMark.TmkID, tblTmkTradeMark.CaseNumber, tblTmkTradeMark.Country, tblTmkTradeMark.SubCase, tblTmkTradeMark.CaseType, tblTmkTradeMark.AppNumber, tblTmkTradeMark.PubNumber, 
            tblTmkTradeMark.RegNumber, tblTmkTradeMark.FilDate, tblTmkTradeMark.PubDate, tblTmkTradeMark.RegDate, tblTmkTradeMark.AllowanceDate, tblTmkTradeMark.NextRenewalDate, getDate(),dbo.fnGetUser() FROM tblTmkTradeMark  
              INNER JOIN vwTLDLoadCountry ON tblTmkTrademark.Country = vwTLDLoadCountry.Country
                 LEFT JOIN tblTLSearch ON tblTmkTradeMark.TmkID = tblTLSearch.TMSTmkID 
              WHERE tblTLSearch.TMSTmkID Is Null 

       INSERT INTO tblTLSearchBiblio ( TLTmkID )  
           SELECT tblTLSearch.TLTmkID FROM tblTLSearch LEFT JOIN tblTLSearchBiblio ON tblTLSearch.TLTmkID = tblTLSearchBiblio.TLTmkID WHERE (((tblTLSearchBiblio.TLTmkID) Is Null)) 
     END
   
   ELSE
     BEGIN
       INSERT INTO tblTLSearch (TMSTmkID, TMSCaseNumber, TMSCountry, TMSSubCase, TMSCaseType, TMSAppNo, TMSPubNo, TMSRegNo,  TMSFilDate, TMSPubDate, TMSRegDate, TMSAllowanceDate, TMSNextRenewalDate, DateCreated, CreatedBy)  
              SELECT tblTmkTradeMark.TmkID, tblTmkTradeMark.CaseNumber, tblTmkTradeMark.Country, tblTmkTradeMark.SubCase, tblTmkTradeMark.CaseType, tblTmkTradeMark.AppNumber, tblTmkTradeMark.PubNumber, 
            tblTmkTradeMark.RegNumber, tblTmkTradeMark.FilDate, tblTmkTradeMark.PubDate, tblTmkTradeMark.RegDate, tblTmkTradeMark.AllowanceDate, tblTmkTradeMark.NextRenewalDate, getDate(),dbo.fnGetUser() FROM tblTmkTradeMark  
              INNER JOIN vwTLDLoadCountry ON tblTmkTrademark.Country = vwTLDLoadCountry.Country
                  LEFT JOIN tblTLSearch ON tblTmkTradeMark.TmkID = tblTLSearch.TMSTmkID 
                WHERE tblTLSearch.TMSTmkID Is Null AND tblTmkTradeMark.TmkID=@TmkID

       INSERT INTO tblTLSearchBiblio ( TLTmkID )  
           SELECT tblTLSearch.TLTmkID FROM tblTLSearch LEFT JOIN tblTLSearchBiblio ON tblTLSearch.TLTmkID = tblTLSearchBiblio.TLTmkID WHERE (((tblTLSearchBiblio.TLTmkID) Is Null)) AND tblTLSearch.TMSTmkID=@TmkID

     END
GO

ALTER VIEW [dbo].[vwTLUpdLogBiblio]
AS
SELECT
	t2.BiblioLogId as LogId,
	t2.JobId,
	t1.TLTmkID,
	t2.TMSTmkID,
	t3.CaseNumber,
	t3.Country,
	t3.SubCase,
	t3.AppNumber AS TMSAppNo,
	t3.PubNumber AS TMSPubNo,
	t3.RegNumber AS TMSRegNo,
	t3.FilDate AS TMSFilDate,
	t3.PubDate AS TMSPubDate,
	t3.RegDate AS TMSRegDate,
	t3.AllowanceDate as TMSAllowanceDate,
	t3.NextRenewalDate as TMSNextRenewalDate,
	t3.UpdatedBy,
	t3.LastUpdate,
	t2.ChangeDate,
	t2.ChangeField,
	dbo.fnGetChangeFieldName(ChangeField) AS ChangeFieldName,
	dbo.fnGetChangeFieldDesc(ChangeField) AS ChangeFieldDesc,
	t2.OldValue,
	t2.NewValue,
	t2.ChangedBy,
	t2.UndoDate,
	isnull(t2.UndoBy,'') as UndoBy,
    case when t2.UpdateSource='I' then 'Indiv' else 'Batch' end as UpdateSource,
	case when t2.UndoDate is null then 0 else 1 end as Reverted,
	t2.OldNextRenewalDate,
	t2.NewNextRenewalDate
FROM tblTLSearch t1 
	INNER JOIN tblTLUpdLogBiblio t2 ON t1.TLTmkID = t2.TLTmkID
	INNER JOIN tblTmkTrademark t3 ON t2.TMSTmkID = t3.TmkId 


GO

ALTER FUNCTION [dbo].[fnGetChangeFieldDesc]
(
	@ChangeField char(2)
) returns varchar(50)
as
BEGIN

declare @FieldDesc varchar(20)
	
set @FieldDesc = 
	case @ChangeField 
		  when 'AN' then 'Application No'
			  when 'PN' then 'Publication No'
			  when 'RN' then 'Registration No'
			  when 'FD' then 'Filing Date'
			  when 'PD' then 'Publication Date'
			  when 'RD' then 'Registration Date'
			  WHEN 'WD' then 'Allowance Date'
			  WHEN 'ND' then 'Next Renewal Date'
			  else '' 
			 end
return @FieldDesc
END
GO

ALTER FUNCTION [dbo].[fnGetChangeFieldName]
(
	@ChangeField char(2)
) returns varchar(20)
as
BEGIN

declare @FieldName varchar(20)
	
set @FieldName = 
	case @ChangeField 
		when 'AN' then 'AppNo'
		when 'PN' then 'PubNo'
		when 'RN' then 'RegNo'
		when 'FD' then 'FilDate'
		when 'PD' then 'PubDate'
		when 'RD' then 'RegDate'
		when 'WD' then 'AllowanceDate'
		WHEN 'ND' then 'Next Renewal Date'
		else '' 
	end

return @FieldName

END
GO

ALTER PROCEDURE [dbo].[procTLPTO_UpdLogBiblioUndo]
(   @JobId int = 0,
	@TmkId int = 0,
	@LogId int = 0,
	@UpdatedBy varchar(20)
)
as
Declare @UndoDate datetime
Set @UndoDate = getdate()


Set NoCount off
	

/* create temporary table */
Declare @tmpUndo table(
	LogId int,
	TMSTmkID int, 
	ChangeDate datetime,
	ChangeField char(2),
	OldValue varchar(50),
	NewValue varchar(50),
	TMSValue varchar(50),
	FieldIsDate bit,
	FieldUndoOK bit,
	RecordUndoOK bit,
	OldNextRenewalDate datetime2(7),
	NewNextRenewalDate datetime2(7),
	JobId int
)
	
/* populate temporary table */
If @JobId > 0 or @TmkId > 0
	Insert into @tmpUndo (LogId, TMSTmkID, ChangeDate, ChangeField, OldValue, NewValue, TMSValue, RecordUndoOK,OldNextRenewalDate,NewNextRenewalDate,JobId)
	select LogId, TMSTmkID, ChangeDate, ChangeField, OldValue, NewValue,
		case ChangeField 
			when 'AN' then TMSAppNo
			when 'PN' then TMSPubNo
			when 'RN' then TMSRegNo
			when 'FD' then dbo.fnFormatDateToDisplay(TMSFilDate)
			when 'PD' then dbo.fnFormatDateToDisplay(TMSPubDate)
			when 'RD' then dbo.fnFormatDateToDisplay(TMSRegDate)
			when 'WD' then dbo.fnFormatDateToDisplay(TMSallowanceDate)
			when 'ND' then dbo.fnFormatDateToDisplay(TMSNextRenewalDate)
		end as TMSValue,
		0 as RecordUndoOK,
		OldNextRenewalDate,
		NewNextRenewalDate,
		JobId
	FROM vwTLUpdLogBiblio
	Where JobId = @JobId or TMSTmkId = @TmkId
		and UndoDate is null

Else If @LogId > 0
	Insert into @tmpUndo (LogId, TMSTmkID, ChangeDate, ChangeField, OldValue, NewValue, TMSValue, RecordUndoOK,OldNextRenewalDate,NewNextRenewalDate,JobId)
	select LogId, t1.TMSTmkID, ChangeDate, ChangeField, OldValue, NewValue,
		case ChangeField 
			when 'AN' then TMSAppNo
			when 'PN' then TMSPubNo
			when 'RN' then TMSRegNo
			when 'FD' then dbo.fnFormatDateToDisplay(TMSFilDate)
			when 'PD' then dbo.fnFormatDateToDisplay(TMSPubDate)
			when 'RD' then dbo.fnFormatDateToDisplay(TMSRegDate)
			when 'WD' then dbo.fnFormatDateToDisplay(TMSallowanceDate)
			when 'ND' then dbo.fnFormatDateToDisplay(TMSNextRenewalDate)
		end as TMSValue,
		0 as RecordUndoOK,
		t1.OldNextRenewalDate,
		t1.NewNextRenewalDate,
		t1.JobId
	FROM vwTLUpdLogBiblio t1
		Inner Join (select TMSTmkID, JobId
					from vwTLUpdLogBiblio 
					WHERE LogId = @LogId) t2 on t1.TMSTmkID = t2.TMSTmkID and t1.JobId = t2.JobId
	where UndoDate is null

Else
  Return 0

--Mark all 
Update @tmpUndo 
		Set FieldUndoOK = case when IsNull(TMSValue, '') = IsNull(NewValue, '') then 1 else 0 end

/* If any of the field in a single ctry app record is not valid for Update, 
	mark all records as not valid for Undo*/
If exists(select 1 from @tmpUndo where FieldUndoOK = 0)
	Update t1
		Set FieldUndoOK = 0, 
		RecordUndoOK = 0
	from @tmpUndo t1
		Inner Join @tmpUndo t2 on t1.TMSTmkID = t2.TMSTmkID 
	where t2.FieldUndoOK = 0

		
Update @tmpUndo Set RecordUndoOK = 1 Where FieldUndoOK = 1
	
If @@rowcount = 0
return 0


Begin Transaction
		
--AppNo
If exists(select 1 from @tmpUndo where ChangeField = 'AN' and RecordUndoOK = 1)
Begin
	Update t1 Set AppNumber = t3.OldValue	from tblTmkTrademark t1	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID where t3.ChangeField = 'AN' and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

--PubNo
If exists(select 1 from @tmpUndo where ChangeField = 'PN' and RecordUndoOK = 1)
Begin
	Update t1 Set PubNumber = t3.OldValue from tblTmkTrademark t1	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID where t3.ChangeField = 'PN'
		and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

--RegNo
If exists(select 1 from @tmpUndo where ChangeField = 'RN' and RecordUndoOK = 1)
Begin
	Update t1 Set RegNumber = t3.OldValue from tblTmkTrademark t1	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID where t3.ChangeField = 'RN' and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

	
--Filing Date
If exists(select 1 from @tmpUndo where ChangeField = 'FD' and RecordUndoOK = 1)
Begin
	Update t1
		Set FilDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end	from tblTmkTrademark t1	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID 
		where t3.ChangeField = 'FD'		and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

--Pub Date
If exists(select 1 from @tmpUndo where ChangeField = 'PD' and RecordUndoOK = 1)
Begin
	Update t1
		Set PubDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end	from tblTmkTrademark t1 	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID
	    where t3.ChangeField = 'PD'		and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

--Reg Date
If exists(select 1 from @tmpUndo where ChangeField = 'RD' and RecordUndoOK = 1)
Begin
	Update t1
		Set RegDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end,
		    NextRenewalDate = case when t3.NewNextRenewalDate = t1.NextRenewalDate then t3.OldNextRenewalDate else t1.NextRenewalDate end
		from tblTmkTrademark t1	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID
	    where t3.ChangeField = 'RD'		and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

--Allowance Date
If exists(select 1 from @tmpUndo where ChangeField = 'WD' and RecordUndoOK = 1)
Begin
	Update t1
		Set AllowanceDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end from tblTmkTrademark t1
		Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID where t3.ChangeField = 'WD'and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

--Next Renewal Date
If exists(select 1 from @tmpUndo where ChangeField = 'ND' and RecordUndoOK = 1)
Begin
	Update t1
		Set NextRenewalDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end from tblTmkTrademark t1
		Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID where t3.ChangeField = 'ND'and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

-- Trademark Status
If exists(select 1 from @tmpUndo where ChangeField IN ('AN','PN','RN','FD','PD','RD') and RecordUndoOK = 1)
Begin
	Update t1
		Set TrademarkStatus = dbo.fnTmkGetStatus(t1.TrademarkStatus, t1.FilDate, t1.PubDate, t1.AllowanceDate, t1.RegDate, 1,1, 1, 1)
	from tblTmkTrademark t1	Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkId where ChangeField IN ('AN','PN','RN','FD','PD','RD','WD')
		and RecordUndoOK = 1
	If @@error <> 0 goto Error
end


/* Set Last Update and User who Updated the country application*/
Update t1
	Set LastUpdate = @UndoDate,
		UpdatedBy = @UpdatedBy
from tblTmkTrademark t1
		Inner Join @tmpUndo t3 ON t1.TmkId = t3.TMSTmkID
where RecordUndoOK = 1
If @@error <> 0 goto Error

/* delete ctry law generated actions */
Delete d From tblTmkDueDate d Inner Join tblTmkActionDue a on a.ActId=d.ActId Inner Join @tmpUndo tmp on tmp.TMSTmkID=a.TmkId and d.JobId_TL=tmp.JobId Where d.JobId_TL > 0 
Delete a From tblTmkActionDue a Inner Join @tmpUndo tmp on tmp.TMSTmkID=a.TmkId Where Not Exists(Select 1 From tblTmkDueDate d Where d.actId=a.ActId)

Logs:

	/* mark undone records. UndoDate is null when record is to be undone but conditions to undo it were not met*/
	Update t1
		Set UndoBy = case when RecordUndoOK = 1 then @UpdatedBy else null end,
			UndoDate = case when RecordUndoOK = 1 then @UndoDate else null end
	from tblTLUpdLogBiblio t1
		Inner Join @tmpUndo t2 on t1.BiblioLogId = t2.LogId
	
	If @@error <> 0 goto Error

	If @@trancount > 0 begin
	  Commit Transaction
	   return 1
    End


Error:
	If @@trancount > 0 rollback tran
	return -1
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procTL_SaveBR_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_BR_Main readonly,
   @Goods as TVP_TL_BR_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, NextRenewalDate, CurrentStatus, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, t1.NextRenewalDate, left(t1.CurrentStatus,255), @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2 Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID, TrademarkName, [Language], LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100), 'EN', @LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), NULL, ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods, LastWebUpdate) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1 Where t1.class > '' -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%' and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1 and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER PROCEDURE [dbo].[procTL_SaveCA_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_CA_Main readonly,
   @Goods as TVP_TL_CA_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate,t1.RegDate, left(t1.CurrentStatus,255), t1.StatusDate, NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2 Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


-- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry,LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry,@LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods, LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1 Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%' and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1 and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveCN_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_CN_Main readonly,
   @Goods as TVP_TL_CN_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.StatusDate, NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2 Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


-- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'CN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods, LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1 Where t1.class > '' -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%' and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1 and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveDE_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_DE_Main readonly,
   @Goods as TVP_TL_DE_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.StatusDate, NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2 Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'DE',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry,LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), '',@LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1 Where t1.class > '' -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%' and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1 and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER PROCEDURE [dbo].[procTL_SaveGB_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_GB_Main readonly,
   @Goods as TVP_TL_GB_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2 Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1 Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%' and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1 and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER PROCEDURE [dbo].[procTL_SaveIL_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_IL_Main readonly,
   @Goods as TVP_TL_IL_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2 Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), NULL, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1 Where t1.class > '' -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId  

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%' and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1 and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7), t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveIN_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_IN_Main readonly,
   @Goods as TVP_TL_IN_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveJP_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_JP_Main readonly,
   @Goods as TVP_TL_JP_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.StatusDate, NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'JP',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), '', @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate  
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveKR_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_KR_Main readonly,
   @Goods as TVP_TL_KR_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate, CurrentStatus, StatusDate, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate,t1.RegDate, left(t1.CurrentStatus,255), t1.StatusDate, t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'KR',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate  
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveMX_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_MX_Main readonly,
   @Goods as TVP_TL_MX_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate,t1.RegDate, left(t1.CurrentStatus,255), t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate  
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SavePH_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_PH_Main readonly,
   @Goods as TVP_TL_PH_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveSG_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_SG_Main readonly,
   @Goods as TVP_TL_SG_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), NULL, ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate  
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveVN_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_VN_Main readonly,
   @Goods as TVP_TL_VN_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), NULL, ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate  
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

ALTER   PROCEDURE [dbo].[procTL_SaveWO_MainData]
   @TLTmkId int,
   @Biblio as TVP_TL_WO_Main readonly,
   @Goods as TVP_TL_WO_Goods readonly
  
AS
    
 Set NoCount On
 
 
/*
  Insert/Update data to real tables
*/

Declare @LastWebUpdate datetime
Set @LastWebUpdate = getdate()

--auto delete existing image
Delete img From tblTLSearchImage img Where TLTmkId=@TLTmkId and Exists(Select 1 From tblTLSearchBiblio t1 Inner Join @Biblio t2 On t1.TLTmkId=@TLTmkId 
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo, FilDate, RegDate, CurrentStatus, NextRenewalDate, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''), t1.FilDate, t1.RegDate, left(t1.CurrentStatus,255), t1.NextRenewalDate, @LastWebUpdate 
    From @Biblio t1 Where not exists(Select 1 From tblTLSearchBiblio t2 where t2.TLTmkID=@TLTmkID)


Update t1 Set  t1.AppNo = IsNull(t2.AppNo,''), 
            t1.RegNo = IsNull(t2.RegNo,''),
            t1.FilDate = t2.FilDate,t1.RegDate = t2.RegDate,
            t1.CurrentStatus=left(t2.CurrentStatus,255),
			--t1.StatusDate=t2.StatusDate,
            t1.LastWebUpdate = @LastWebUpdate
    From tblTLSearchBiblio t1 Cross Apply (Select * From @Biblio) t2  Where t1.TLTmkId=@TLTmkId 

--Update tblTLSearchBiblio Set RegNo=case when RegDate is not null then RegNo else '' end Where TLTmkId=@TLTmkId 


---- TrademarkName
Delete From tblTLSearchTrademarkName Where TLTmkId=@TLTmkId
Insert Into tblTLSearchTrademarkName(TLTmkID,TrademarkName,[Language],LastWebUpdate) 
Select @TLTmkID,left(t1.TrademarkName,100),'EN',@LastWebUpdate From @Biblio t1 
      
-- Applicant/Owner
Delete From tblTLSearchApplicant Where TLTmkId=@TLTmkId
Insert Into tblTLSearchApplicant(TLTmkID, OrderOfEntry, Applicant, ApplicantAddress, ApplicantCountry, LastWebUpdate)
        Select @TLTmkID, 1, Left(t1.Applicant,100), Left(replace(t1.ApplicantAddress,'\n',''),100), ApplicantCountry, @LastWebUpdate 
    From @Biblio t1 Where t1.Applicant is not null
   
--Goods (goods in bracket are cancelled goods)
Delete From tblTLSearchGoods where TLTmkID=@TLTmkId
Insert Into tblTLSearchGoods ( TLTmkID, OrderofEntry, Class, Goods,LastWebUpdate ) 
Select Distinct @TLTmkID, t1.OrderofEntry, Left(t1.Class,3), Goods, @LastWebUpdate 
    From (Select @TLTmkID as TLTmkId, * From @Goods) t1  Where t1.class > ''  -- and SUBSTRING(t1.Goods,1,1) <> '['           

Update tblTLSearchGoods Set Class='0'+[Class] From  tblTLSearchGoods Where Len(Class)=1 and TLTmkID=@TLTmkId   

---- Update Goods Mapping
Update t1 Set t1.MapTMSClassID = t2.ClassID
    From tblTLSearchGoods t1 Inner Join tblTmkStandardGood t2 On
        cast(t1.Class as decimal) = cast(t2.Class as decimal)
Where  t2.ClassType='Int.' AND IsNull(t1.MapTMSClassID,0)=0 AND TLTmkID=@TLTmkId and t2.class not like '%[^0-9]%'  and isnumeric(t1.Class)=1 
and isnumeric(t2.Class)=1   and t1.class not like '%.'

--Update Lastwebupdate from tblTLSearch
Update t1 Set t1.LastWebUpdate=@LastWebUpdate From tblTLSearch t1 Where TLTmkID=@TLTmkId
   
Update t1 Set t1.RefreshUpdateFlag=1
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId And 
		(
		isnull(t1.TLAppNo,'') <> isnull(t2.AppNo,'') or isnull(t1.TLRegNo,'')<>isnull(t2.RegNo,'') or
        isnull(t1.TLFilDate,'1/1/1990')<>isnull(t2.FilDate,'1/1/1990') or isnull(t1.TLRegDate,'1/1/1990')<>isnull(t2.RegDate,'1/1/1990')
		)

-- synchronize tblTLSearch
Update t1 Set t1.TLAppNo=t2.AppNo,t1.TLRegNo=t2.RegNo,
        t1.TLFilDate=t2.FilDate,t1.TLRegDate=t2.RegDate,
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7),
		t1.TLNextRenewalDate = t2.NextRenewalDate 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO
/* Yi 20240119 end */


/* ronald 01192024*/
DECLARE @lastUpdate datetime = GETDATE()
DECLARE @userName varchar(20) = 'admin'
DECLARE @parentId varchar(450)
DECLARE @sortOrder int
DECLARE @name varchar(450) = 'eSignature Review'
DECLARE @policy varchar(450) = 'CanAccessShared'
DECLARE @controller varchar(450) = 'Signature' 
DECLARE @action varchar(450) = 'Trademark' 
DECLARE @area varchar(450) = 'Shared'
DECLARE @pageId int
DECLARE @IsEnabled bit = 1


if not exists(SELECT 1 FROM tblCPiMenuPages WHERE name=@name and action=@action)
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, @action, '{"area":"' + @area + '"}', @policy)
	Select @pageId=@@identity

    SELECT @parentId = Id FROM tblCPiMenuItems WHERE title = 'utility' and parentid='Trademark'
    SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId

     IF @sortOrder IS NULL
	 SELECT @sortOrder = 0
	
	INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
	VALUES (@parentId, @name, @pageId, Null, @sortOrder, @IsEnabled, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

Set @action = 'GeneralMatter' 
if not exists(SELECT 1 FROM tblCPiMenuPages WHERE name=@name and action=@action)
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, @action, '{"area":"' + @area + '"}', @policy)
	Select @pageId=@@identity

    SELECT @parentId = Id FROM tblCPiMenuItems WHERE title = 'utility' and parentid='GeneralMatter'
    SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId

     IF @sortOrder IS NULL
	 SELECT @sortOrder = 0
	
	INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
	VALUES (@parentId, @name, @pageId, Null, @sortOrder, @IsEnabled, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
GO
/* ronald 01192024 end */


/* ty 20240119 */
UPDATE tblPubOptions 
SET OptionValue = 'no'
WHERE OptionKey = 'DMS' AND OptionSubKey = 'IsESignatureOn'
GO
/* ty 20240119 the end*/


/* jay 01/19/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-01-19'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 01/19/2024 end */
