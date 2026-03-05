/* ty 20240625 */
/****** Object:  StoredProcedure [dbo].[procSysDocumentVerification]    Script Date: 6/25/2024 3:55:51 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER     PROCEDURE [dbo].[procSysDocumentVerification]
	(
		 @SystemTypes varchar(50) = null
		, @DocName nvarchar(max) = null
		, @DocCreatedBy nvarchar(max) = null
		, @FromUploadedDate datetime = null, @ToUploadedDate datetime = null
		, @ActionType nvarchar(max) = null		
		, @Responsible nvarchar(max) = null
		, @HasResponsible bit = 0
		, @CheckAct bit = 0

		, @IsVerified bit = null
		, @ActCreatedBy nvarchar(max) = null
		, @FromActDateCreated datetime = null, @ToActDateCreated datetime = null	
		, @FromDueDate datetime = null, @ToDueDate datetime = null	
		, @Attorney nvarchar(max) = null		
		, @FilterAtty nvarchar(50) = null	
		
		, @SortCol varchar(100) = null, @SortOrder varchar(5) = ''
		, @MaximumRows int = 10, @StartRowIndex int = 0
		, @TargetData varchar(7)  = 'docList'	
		, @UserName varchar(256)=null
		, @RowCount int = 0 Output
)
AS
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0	
	
	-- main tables filters - separate filtering to help performance
	Declare @IsGMFilter_On bit = 0, @IsPatFilter_On bit = 0, @IsTmkFilter_On bit = 0	

	If @TargetData = 'docList' begin
		Select @ActCreatedBy = null, @FromActDateCreated = null, @ToActDateCreated = null, @FromDueDate = null, @ToDueDate = null, @Attorney = null, @FilterAtty = null
	End

	Declare @AttorneyIDs varchar(max)		
	Declare @AttorneyFilter1 bit
	Declare @AttorneyFilter2 bit
	Declare @AttorneyFilter3 bit 
	Declare @AttorneyFilter4 bit 
	Declare @AttorneyFilter5 bit 
	Declare @AttorneyFilterR bit 	

	Set @FilterAtty = ',' + @FilterAtty + ','
	Set @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%|A1|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%|A2|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%|A3|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%|A4|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%|A5|%' THEN 1 ELSE 0 END
	Set @AttorneyFilterR = CASE WHEN @FilterAtty LIKE '%|AR|%' THEN 1 ELSE 0 END			
	
	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 
		
	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		--patent
		If Charindex('|P|', @SystemTypes) > 0 Begin
			Set @IsPatent_On = 1 
			If (ISNULL(@AttorneyIDs, '') > '') Set @IsPatFilter_On = 1
		End
		Else Begin
			Set @IsPatent_On = 0
		End

		--trademark
		If Charindex('|T|', @SystemTypes) > 0 Begin
			Set @IsTrademark_On = 1 
			If (ISNULL(@AttorneyIDs, '') > '') Set @IsTmkFilter_On = 1
		End
		Else Begin 
			Set @IsTrademark_On = 0
		End

		--generalmatter
		If Charindex('|G|', @SystemTypes) > 0 Begin
			Set @IsGenMatter_On = 1 
			If (ISNULL(@AttorneyIDs, '') > '') Set @IsGMFilter_On = 1
		End
		Else Begin
			Set @IsGenMatter_On = 0		
		End
	End

	Set NoCount ON
	
	Set @SortCol = IsNull(@SortCol, '')
	--If @SortCol = '' Set @SortCol = 'DocName'
	
	Create Table #tmpDV (RowID int IDENTITY, DocId int, VerifyId int, [System] nvarchar(1), SortColumnDate datetime, SortColumnText nvarchar(100))
	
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

		IF OBJECT_ID('tempdb..#tempPat') IS NOT NULL DROP TABLE #tempPat
		Create Table #tempPat (AppId int)		

		If (@IsPatFilter_On = 1 OR ISNULL(@EntityFilterType,'')>'' OR ISNULL(@RespOfficePatFilter,'')>'')
		Begin
			Insert Into #tempPat (AppId)
			Select Distinct ca.AppId
			From tblPatCountryApplication as ca
			Inner Join tblPatInvention i on ca.InvId = i.InvId
			Where
				(@AttorneyIDs is null
					or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
					or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
					or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
					or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
					or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%'))	
				AND (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				And (@EntityFilterType is null
						or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
						or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
						or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
						or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') 
							or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
							or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') 
							or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%')))
		 				or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId))
					)
		End

		Insert Into #tmpDV ([DocId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT doc.DocId, vef.VerifyId, 'P' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then fil.DateCreated
				When 'FilDate' Then ca.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then doc.DocName
				When 'ActionType' Then ad.ActionType
				When 'ActionDue' Then dd.ActionDue
				When 'Indicator' Then dd.Indicator
				When 'CaseNumber' Then ca.CaseNumber
				When 'Country' Then ca.Country
				When 'SubCase' Then ca.SubCase
				When 'CaseType' Then ca.CaseType 
				When 'AppNumber' Then ca.AppNumber				
				When 'Status' Then ca.ApplicationStatus
				When 'System' Then 'P'				
				Else Null
			End

			FROM tblDocDocument doc
			INNER JOIN tblDocFile fil ON doc.FileId = fil.FileId
			LEFT JOIN tblDocVerification vef ON vef.DocId = doc.DocId
			INNER JOIN tblDocFolder folder ON doc.FolderId = folder.FolderId
			INNER JOIN tblPatCountryApplication ca on folder.DataKeyValue = ca.AppId and folder.DataKey = 'AppId' AND folder.ScreenCode = 'CA'
			INNER JOIN tblPatInvention i on ca.InvId = i.InvId	
			LEFT JOIN tblPatActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblPatActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblPatDueDate dd ON act.ActId = dd.ActId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')				
				AND (@Responsible Is Null 
						OR EXISTS (SELECT 1 FROM tblDocResponsible AS rep 
									WHERE rep.DocId = doc.DocId 
									AND ((@Responsible Like '%|' + rep.UserId + '|%') 
										OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%') 
										OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%') 
										OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
								 ))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)) OR (@HasResponsible = 0 AND NOT EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)))

				AND (@CheckAct IS NULL OR doc.CheckAct = @CheckAct)
				
				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							--or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
							--or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
							--or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
							--or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
							--or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))	
					))

				--AND (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				--AND (@EntityFilterType is null 
				--		  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				--          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
				--		  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
				--		  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
				--		       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
				--			   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 	--	          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId)))
				--)
				AND ((@IsPatFilter_On = 0 AND ISNULL(@EntityFilterType,'')='' AND ISNULL(@RespOfficePatFilter,'')='')
						OR ((@IsPatFilter_On = 1 OR ISNULL(@EntityFilterType,'') > '' OR ISNULL(@RespOfficePatFilter,'')>'') AND EXISTS (SELECT 1 FROM #tempPat as tmp WHERE tmp.AppId = ca.AppId))
						)
	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null
		
		IF OBJECT_ID('tempdb..#tempTmk') IS NOT NULL DROP TABLE #tempTmk
		Create Table #tempTmk (TmkId int)

		If (@IsTmkFilter_On = 1 OR ISNULL(@EntityFilterType,'')>'' OR ISNULL(@RespOfficeTmkFilter,'')>'')
		Begin
			Insert Into #tempTmk (TmkId)
			Select Distinct TmkId
			From tblTmkTrademark as tmk
			Where
			(@AttorneyIDs is null
				or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
				or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
				or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
				or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
				or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%'))				
			And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
			And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
					or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
					or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') 
						or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%')
						or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') 
						or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
						or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))))
		End

		Insert Into #tmpDV ([DocId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT doc.DocId, vef.VerifyId, 'T' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then fil.DateCreated
				When 'FilDate' Then tmk.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then doc.DocName
				When 'ActionType' Then ad.ActionType
				When 'ActionDue' Then dd.ActionDue
				When 'Indicator' Then dd.Indicator
				When 'CaseNumber' Then tmk.CaseNumber
				When 'Country' Then tmk.Country
				When 'SubCase' Then tmk.SubCase
				When 'CaseType' Then tmk.CaseType 
				When 'AppNumber' Then tmk.AppNumber				
				When 'Status' Then tmk.TrademarkStatus
				When 'System' Then 'T'				
				Else Null
			End

			FROM tblDocDocument doc
			INNER JOIN tblDocFile fil ON doc.FileId = fil.FileId
			LEFT JOIN tblDocVerification vef ON vef.DocId = doc.DocId
			INNER JOIN tblDocFolder folder ON doc.FolderId = folder.FolderId
			INNER JOIN tblTmkTrademark tmk on folder.DataKeyValue = tmk.TmkId and folder.DataKey = 'TmkId' AND folder.ScreenCode = 'Tmk'
			LEFT JOIN tblTmkActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblTmkActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblTmkDueDate dd ON act.ActId = dd.ActId			
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR EXISTS (SELECT 1 FROM tblDocResponsible AS rep 
									WHERE rep.DocId = doc.DocId 
									AND ((@Responsible Like '%|' + rep.UserId + '|%') 
										OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%') 
										OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%') 
										OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
								 ))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)) OR (@HasResponsible = 0 AND NOT EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)))

				AND (@CheckAct IS NULL OR (@CheckAct = doc.CheckAct))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)					
						and (@AttorneyIDs is null
							--or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
							--or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
							--or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
							--or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
							--or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))

				--AND (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
				--AND (@EntityFilterType is null 
				--		  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				--          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
				--		  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
				--		  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
				--		       or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
				--			   or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))) 							   
				--)
				AND ((@IsTmkFilter_On = 0 AND ISNULL(@EntityFilterType,'')='' AND ISNULL(@RespOfficeTmkFilter,'')='')
						OR ((@IsTmkFilter_On = 1 OR ISNULL(@EntityFilterType,'') > '' OR ISNULL(@RespOfficeTmkFilter,'')>'') AND EXISTS (SELECT 1 FROM #tempTmk as tmp WHERE tmp.TmkId = tmk.TmkId))
						)
				
	End

	If (@IsGenMatter_On <> 0) 
	Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null

		IF OBJECT_ID('tempdb..#tempGM') IS NOT NULL DROP TABLE #tempGM
		Create Table #tempGM (MatId int)

		If (@IsGMFilter_On = 1 OR ISNULL(@EntityFilterType,'')>'' OR ISNULL(@RespOfficeGmFilter,'')>'')
		Begin
			Insert Into #tempGM (MatId)
			Select Distinct g.MatId
			From tblGMMatter As g
			Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id
						From (Select * 
							  From (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  
									From tblgmmatterattorney) as at1 where rowno < 6) as at2 
								Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3
						) as matatty on matatty.MatId=g.MatId
			Where
			(@AttorneyIDs is null
								or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
								or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
								or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
								or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
								or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%'))
			And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
			And (@EntityFilterType is null 
						or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
						or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
		End

		Insert Into #tmpDV ([DocId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT doc.DocId, vef.VerifyId, 'G' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then fil.DateCreated
				When 'FilDate' Then g.EffectiveOpenDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then doc.DocName
				When 'ActionType' Then ad.ActionType
				When 'ActionDue' Then dd.ActionDue
				When 'Indicator' Then dd.Indicator
				When 'CaseNumber' Then g.CaseNumber
				When 'Country' Then ''
				When 'SubCase' Then g.SubCase
				When 'CaseType' Then g.MatterType 
				When 'AppNumber' Then ''				
				When 'Status' Then g.MatterStatus
				When 'System' Then 'G'				
				Else Null
			End

			FROM tblDocDocument doc
			INNER JOIN tblDocFile fil ON doc.FileId = fil.FileId
			LEFT JOIN tblDocVerification vef ON vef.DocId = doc.DocId
			INNER JOIN tblDocFolder folder ON doc.FolderId = folder.FolderId
			INNER JOIN tblGMMatter g on folder.DataKeyValue = g.MatId and folder.DataKey = 'MatId' AND folder.ScreenCode = 'GM'						
			--Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
			--				(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
			--				Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
			--	on matatty.MatId=g.MatId
			LEFT JOIN tblGMActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblGMActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblGMDueDate dd ON act.ActId = dd.ActId			
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')
				AND (@Responsible Is Null 
						OR EXISTS (SELECT 1 FROM tblDocResponsible AS rep 
									WHERE rep.DocId = doc.DocId 
									AND ((@Responsible Like '%|' + rep.UserId + '|%') 
										OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%') 
										OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%') 
										OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
								 ))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)) OR (@HasResponsible = 0 AND NOT EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)))

				AND (@CheckAct IS NULL OR (@CheckAct = doc.CheckAct))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							--or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
							--or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
							--or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
							--or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
							--or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))
						
				--AND (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				--AND (@EntityFilterType is null 
				--		  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				--          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
				--		  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
				AND ((@IsGMFilter_On = 0 AND ISNULL(@EntityFilterType,'')='' AND ISNULL(@RespOfficeGmFilter,'')='')
						OR ((@IsGMFilter_On = 1 OR ISNULL(@EntityFilterType,'') > '' OR ISNULL(@RespOfficeGmFilter,'') > '') AND EXISTS (SELECT 1 FROM #tempGM as tmp WHERE tmp.MatId = g.MatId))
						)
	End
	
	--select * from #tmpDV order by VerifyId, [System]

	If @TargetData In ('docList') Begin
		exec procSysDocumentVerificationDocView @SortCol=@SortCol,@SortOrder=@SortOrder
	End

	Else If @TargetData = 'actList' Begin
		exec procSysDocumentVerificationActView @SortCol=@SortCol,@SortOrder=@SortOrder,@UserName=@UserName,@FromDueDate=@FromDueDate,@ToDueDate=@ToDueDate
	End

END
GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationNewView]    Script Date: 6/25/2024 4:05:57 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER     PROCEDURE [dbo].[procSysDocumentVerificationNewView]
	(
		 @SystemTypes varchar(50) = null
		, @DocName nvarchar(max) = null
		, @DocCreatedBy nvarchar(max) = null
		, @FromUploadedDate datetime = null, @ToUploadedDate datetime = null
		, @ActionType nvarchar(max) = null		
		, @Responsible nvarchar(max) = null
		, @HasResponsible bit = 0
		, @CheckAct bit = 0

		, @IsVerified bit = null
		, @ActCreatedBy nvarchar(max) = null
		, @FromActDateCreated datetime = null, @ToActDateCreated datetime = null	
		, @FromDueDate datetime = null, @ToDueDate datetime = null	
		, @Attorney nvarchar(max) = null		
		, @FilterAtty nvarchar(50) = null	
		
		, @SortCol varchar(100) = null, @SortOrder varchar(5) = ''
		, @MaximumRows int = 10, @StartRowIndex int = 0
		, @TargetData varchar(7)  = 'docList'	
		, @UserName varchar(256)=null
		, @RowCount int = 0 Output
)
AS
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0	
	Declare @IsOrphanage_On bit = 0
	
	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
		If Charindex('|O|', @SystemTypes) > 0 Set @IsOrphanage_On = 1 Else Set @IsOrphanage_On = 0
	End
	
	Set NoCount ON	
	
	Create Table #tmpDV (RowID int IDENTITY, DocId int, [System] nvarchar(1), [DocName] nvarchar(255), [DocFileName] nvarchar(41), [ParentId] int, [CreatedBy] nvarchar(20), [UploadedDate] datetime2, [CaseNumber] nvarchar(25), [Country] nvarchar(5), [SubCase] nvarchar(8), [Responsible] nvarchar(max), [Source] nvarchar(15))
	
    Declare @EntityFilterType char(1)
	Declare @EntityFilter varchar(max)

	Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)
	Set @EntityFilter = cast(SESSION_CONTEXT(N'EntityFilter') as varchar(max))

	Declare @RespOfficePatFilter varchar(max)
	Set @RespOfficePatFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
	if (@RespOfficePatFilter='')
		Set @RespOfficePatFilter =  null

	Declare @RespOfficeTmkFilter varchar(max)
	Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
	if (@RespOfficeTmkFilter='')
		Set @RespOfficeTmkFilter =  null

	Declare @RespOfficeGmFilter varchar(max)
	Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
	if (@RespOfficeGmFilter='')
		Set @RespOfficeGmFilter =  null	  
	
	
	IF OBJECT_ID('tempdb..#tempPat') IS NOT NULL DROP TABLE #tempPat
		Create Table #tempPat (AppId int)		

	If (@IsPatent_On = 1 AND (ISNULL(@EntityFilterType,'')>'' OR ISNULL(@RespOfficePatFilter,'')>''))
	Begin
		Insert Into #tempPat (AppId)
		Select Distinct ca.AppId
		From tblPatCountryApplication as ca
		Inner Join tblPatInvention i on ca.InvId = i.InvId
		Where
			(@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
			And (@EntityFilterType is null
								or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
								or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
								or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
								or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') 
										or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
										or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') 
										or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
										or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%')))
		 						or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId))
					)
	End

	IF OBJECT_ID('tempdb..#tempTmk') IS NOT NULL DROP TABLE #tempTmk
	Create Table #tempTmk (TmkId int)

	If (@IsTrademark_On = 1 OR ISNULL(@EntityFilterType,'')>'' OR ISNULL(@RespOfficeTmkFilter,'')>'')
	Begin
		Insert Into #tempTmk (TmkId)
		Select Distinct TmkId
		From tblTmkTrademark as tmk
		Where
			(@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
			And (@EntityFilterType is null 
						or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
						or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
						or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
						or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') 
							or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%')
							or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') 
							or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
							or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))))

	End

	IF OBJECT_ID('tempdb..#tempGM') IS NOT NULL DROP TABLE #tempGM
	Create Table #tempGM (MatId int)

	If (@IsGenMatter_On = 1 OR ISNULL(@EntityFilterType,'')>'' OR ISNULL(@RespOfficeGmFilter,'')>'')
	Begin
		Insert Into #tempGM (MatId)
		Select Distinct g.MatId
		From tblGMMatter As g
		Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id
					From (Select * 
							From (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  
								From tblgmmatterattorney) as at1 where rowno < 6) as at2 
							Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3
					) as matatty on matatty.MatId=g.MatId
		Where
			(@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
			And (@EntityFilterType is null 
						or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
						or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))

	End

	--ORPHANAGE
	SELECT  
		doc.DocId, 
		fol.[SystemType], 
		doc.DocName,
		fil.DocFileName, 
		0 AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,					
		'' AS CaseNumber, 
		'' AS Country, 
		'' AS SubCase, 					
		'' AS [Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	INNER JOIN tblDocFolder fol WITH (NOLOCK) ON doc.FolderId = fol.FolderId
	WHERE ((fol.SystemType = '' OR fol.SystemType IS NULL) AND (fol.DataKey IS NULL OR fol.DataKey = '') AND (fol.DataKeyValue IS NULL OR fol.DataKeyValue = 0)) AND @IsOrphanage_On <> 0			
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)

	UNION
	--PATENT
	SELECT  
		doc.DocId, 
		folder.[SystemType], 
		doc.DocName,
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,									
		ca.CaseNumber, 
		ca.Country, 
		ca.SubCase, 
		r.[Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	INNER JOIN tblDocFolder folder WITH (NOLOCK) ON doc.FolderId = folder.FolderId
	INNER JOIN (SELECT AppId, InvId, CaseNumber, Country, SubCase, AgentId, RespOffice FROM tblPatCountryApplication WITH (NOLOCK)) AS ca ON folder.DataKeyValue = ca.AppId and folder.DataKey = 'AppId' AND folder.ScreenCode = 'CA'	
	INNER JOIN (SELECT InvId, ClientId, Attorney1Id, Attorney2Id, Attorney3Id, Attorney4Id, Attorney5Id FROM tblPatInvention WITH (NOLOCK)) AS i ON ca.InvId = i.InvId	
	LEFT JOIN [vwWebSysDocResponsible] r WITH (NOLOCK) ON doc.DocId = r.DocId
	WHERE doc.IsVerified = 0 AND @IsPatent_On <> 0		
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			
								
		AND (@Responsible Is Null 
				OR EXISTS (SELECT 1 FROM tblDocResponsible AS rep 
							WHERE rep.DocId = doc.DocId 
							AND ((@Responsible Like '%|' + rep.UserId + '|%') 
								OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%') 
								OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%') 
								OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
							))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)) OR (@HasResponsible = 0 AND NOT EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)))
				
		--And (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
		--And (@EntityFilterType is null 
		--			or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
		--		    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
		--			or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
		--			or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
		--											or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
		--											or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		-- 		    or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId))))
		AND ((ISNULL(@EntityFilterType,'')='' AND ISNULL(@RespOfficePatFilter,'')='')
				OR ((ISNULL(@EntityFilterType,'') > '' OR ISNULL(@RespOfficePatFilter,'')>'') AND EXISTS (SELECT 1 FROM #tempPat as tmp WHERE tmp.AppId = ca.AppId))
			)
	UNION
	--TRADEMARK
	SELECT  
		doc.DocId, 
		folder.[SystemType], 
		doc.DocName, 					
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,									
		tmk.CaseNumber, 
		tmk.Country, 
		tmk.SubCase, 
		r.[Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId			
	INNER JOIN tblDocFolder folder WITH (NOLOCK) ON doc.FolderId = folder.FolderId
	INNER JOIN (SELECT TmkId, CaseNumber, Country, SubCase, ClientId, AgentId, Attorney1Id, Attorney2Id, Attorney3Id, Attorney4Id, Attorney5Id, RespOffice FROM tblTmkTrademark WITH (NOLOCK)) AS tmk on folder.DataKeyValue = tmk.TmkId and folder.DataKey = 'TmkId' AND folder.ScreenCode = 'Tmk'	
	LEFT JOIN [vwWebSysDocResponsible] r WITH (NOLOCK) ON doc.DocId = r.DocId
	WHERE doc.IsVerified = 0 AND @IsTrademark_On <> 0
	
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			
				
		AND (@Responsible Is Null 
				OR EXISTS (SELECT 1 FROM tblDocResponsible AS rep 
							WHERE rep.DocId = doc.DocId 
							AND ((@Responsible Like '%|' + rep.UserId + '|%') 
								OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%') 
								OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%') 
								OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
							))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)) OR (@HasResponsible = 0 AND NOT EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)))
								
		--And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
		--And (@EntityFilterType is null 
		--			or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
		--		    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
		--			or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
		--			or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
		--											or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
		--											or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))))
		AND ((ISNULL(@EntityFilterType,'')='' AND ISNULL(@RespOfficeTmkFilter,'')='')
				OR ((ISNULL(@EntityFilterType,'') > '' OR ISNULL(@RespOfficeTmkFilter,'')>'') AND EXISTS (SELECT 1 FROM #tempTmk as tmp WHERE tmp.TmkId = tmk.TmkId))
			)		
	UNION
	--GENERAL MATTER
	SELECT  
		doc.DocId, 
		folder.[SystemType], 
		doc.DocName, 					
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,								
		g.CaseNumber, 
		'' AS Country, 
		g.SubCase, 
		r.[Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	INNER JOIN tblDocFolder folder WITH (NOLOCK) ON doc.FolderId = folder.FolderId
	INNER JOIN (SELECT MatId, RespOffice, CaseNumber, SubCase, ClientId, AgentId FROM tblGMMatter WITH (NOLOCK)) AS g ON folder.DataKeyValue = g.MatId and folder.DataKey = 'MatId' AND folder.ScreenCode = 'GM'		
	LEFT JOIN [vwWebSysDocResponsible] r WITH (NOLOCK) ON doc.DocId = r.DocId
	WHERE doc.IsVerified = 0 AND @IsGenMatter_On <> 0
				
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			
	
		AND (@Responsible Is Null 
				OR EXISTS (SELECT 1 FROM tblDocResponsible AS rep 
							WHERE rep.DocId = doc.DocId 
							AND ((@Responsible Like '%|' + rep.UserId + '|%') 
								OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%') 
								OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%') 
								OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
							))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)) OR (@HasResponsible = 0 AND NOT EXISTS(SELECT 1 FROM tblDocResponsible Where DocId = doc.DocId)))

		--And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
		--And (@EntityFilterType is null 
		--			or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
		--		    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
		--			or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
		AND ((ISNULL(@EntityFilterType,'')='' AND ISNULL(@RespOfficeGmFilter,'')='')
				OR ((ISNULL(@EntityFilterType,'') > '' OR ISNULL(@RespOfficeGmFilter,'') > '') AND EXISTS (SELECT 1 FROM #tempGM as tmp WHERE tmp.MatId = g.MatId))
			)
	
END
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'RandomGuid'
          AND Object_ID = Object_ID(N'dbo.tblDocVerification'))
BEGIN
    ALTER TABLE tblDocVerification 
	ADD [RandomGuid] varchar(36) NULL
END
GO
/* ty 20240625 end */

/* ty 20240628 */
IF NOT EXISTS (SELECT 1 FROM tblCPiWidgets WHERE ViewName = '_PatDisclosureYTDCount' AND RepositoryMethodName = 'DisclosureYTDCount' AND RepositoryClassName = 'IPatentWidgetDataService')
BEGIN
	INSERT INTO tblCPiWidgets (Title, ViewName, RepositoryMethodName, SeriesColors, IsEnabled, Icon, CanExpand, Template, RepositoryClassName, RepositoryReturnType, [Policy], [Settings], LabelTemplate, TooltipTemplate, ExportViewModel, SystemType, CanExport, SystemCategory, CanDrillDown, CanExportPpt, CanEmail, CanEditTitle)
	VALUES ('Disclosures Year to Date Count', '_PatDisclosureYTDCount', 'DisclosureYTDCount', '#745888|#8383BF|#71937B|#5F5F91|#C0E8DF|#C1D4DB|#1A6181|#811A1B|#937471|#6A8757|#C66D83|#596394|#969B9F|#BE6B5B|#BC9762|#CAC372|#7E4589|#95B7DD|#B074A8|#625149|#B27477|#2A776D|#9B471B|#596394', 1, null, 1, null, 'IPatentWidgetDataService', null, 'CanAccessPatentDashboard', null, null, null, null, 'CORPORATION;LAWFIRM', 1, 'Patent', 0, 1, 1, 1)
END
GO

UPDATE tblCPiWidgets
SET Settings = '{"Country":"US","ShowCountry":true,"ShowAttyPosition":true,"ShowAttorney":true,"ShowAgent":true,"ShowClient":true}'
WHERE ViewName = '_PatAverageDays' AND RepositoryMethodName IN ('AverageDaysFilingToPublication', 'AverageDaysFilingToIssue')
GO

IF NOT EXISTS (SELECT 1 FROM tblCPiWidgets WHERE ViewName = '_PatAverageDays' AND RepositoryMethodName = 'AverageDaysDisclosureToFiling' AND RepositoryClassName = 'IPatentWidgetDataService')
BEGIN
	INSERT INTO tblCPiWidgets (Title, ViewName, RepositoryMethodName, SeriesColors, IsEnabled, Icon, CanExpand, Template, RepositoryClassName, RepositoryReturnType, [Policy], [Settings], LabelTemplate, TooltipTemplate, ExportViewModel, SystemType, CanExport, SystemCategory, CanDrillDown, CanExportPpt, CanEmail, CanEditTitle)
	VALUES ('Average Number of Days from Disclosure to Filing', '_PatAverageDays', 'AverageDaysDisclosureToFiling', '#745888', 1, 'far fa-chart-line', 1, null, 'IPatentWidgetDataService', null, 'CanAccessPatentDashboard', '{"Country":"US","ShowCountry":true,"ShowClient":true,"ShowCaseType":true,"ShowInventor":true}', null, null, null, 'CORPORATION;LAWFIRM', 0, 'Patent', 0, 0, 0, 1)
END
GO
/* ty 20240628 end */

/* jay 06/28/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-06-28'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 06/28/2024 end */