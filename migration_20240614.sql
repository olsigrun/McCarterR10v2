/* ethan 20240607 begin */
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER                                                                                                 PROCEDURE [dbo].[procWebSysDueDateList]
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
	, @OfficeAction varchar(1) = null			-- 1 yes, 0 no, 2 All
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
	SET @OfficeAction = ISNULL(@OfficeAction, '2')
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
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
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

--Append Invention
INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'I', [dd].[DDId]
	FROM [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
	left join (select * from dbo.tblPatDueDateInvDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE ((@PrintPatent <> 0) AND EXISTS (Select 1 from tblPubOptions Where Optionkey='PMS' and OptionSubKey='IsInventionActionOn' And OptionValue in('yes','true','1')))
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL)
		AND (@RespOffice IS NULL OR [i].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [i].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [i].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [i].[CaseNumber] + '|%')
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
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2')
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2'
				OR (@AutoDocketedActions = '0' AND NOT (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1))
				OR (@AutoDocketedActions = '1' AND (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1) ))
		AND (@ApplicationStatuses IS NULL)
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL)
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
		AND (@Agents IS NULL)
		AND (@AgentNames IS NULL)
		AND (@Agent IS NULL)
		AND (@AgentName IS NULL)
		AND (@Countries IS NULL)
		AND (@CountryNames IS NULL)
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
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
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
		AND (@CountryName IS NULL)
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
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeP_IsOn = 0 Or [i].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = i.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And Exists(Select 1 From tblPatInventorInv invtrFilter Where invtrFilter.InvId=i.InvId AND (InventorID in (Select EntityId From @EntityFilter))))))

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
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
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
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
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
		SELECT Distinct t.SysSrc, ad.InvId
		FROM @tempAD t
		INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'I'
		INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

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
				[i].[InvId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], '' AS Country, '' AS SubCase
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'I') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, '' AS [Status]
				, [i].[InvTitle] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, '' AS AppNumber, '' AS FilDate
				, '' AS PatNumber, '' AS IssDate
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, '' AS TrackOne
				, '' AS Agent
				, '' AS AgentName
				, [Inventors] =		LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									FROM [tblPatInventor] [ir] WITH (NOLOCK)
									INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									WHERE [il].[InvId] = [i].[InvId]
									ORDER BY [il].[OrderOfEntry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([i].[Remarks],''), 32767), ISNULL([i].[Remarks],'')) 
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
				, '' AS CaseNumberSubCase
				, [i].[RespOffice]	
				, ClientRef = [i].[ClientRef]
				, '' AS CaseType
				, '' AS CaseNumbercountrySubCase
				, '' AS OldCaseNumber
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=i.InvId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateInvDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM  @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'I'
			LEFT JOIN dbo.tblPatDueDateInvDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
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
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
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
				when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited')  then 1 else 0 end as bit)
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='I' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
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
				[i].[InvId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], '' AS Country, '' AS SubCase
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'I') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, '' AS [Status]
				, [i].[InvTitle] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, '' AS [AppNumber], '' AS [FilDate]
				, '' AS [PatNumber], '' AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, '' AS TrackOne
				, '' AS Agent
				, '' AS AgentName
				, [Inventors] = LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									FROM [tblPatInventor] [ir] WITH (NOLOCK)
									INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									WHERE [il].[InvId] = [i].[InvId]
									ORDER BY [il].[OrderOfEntry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([i].[Remarks],''), 32767),ISNULL([i].[Remarks],'')) 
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
				, '' AS [CaseNumberSubCase]
				, ISNULL([i].[RespOffice],'') AS RespOffice
				, ClientRef = [i].[ClientRef]
				, '' AS CaseType
				, '' AS CaseNumbercountrySubCase
				, '' AS OldCaseNumber
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=i.InvId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateInvDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDateInv] [dd]  WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'I'
			LEFT JOIN dbo.tblPatDueDateInvDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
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
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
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
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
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
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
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
/* ethan 20240607 end */

/* ty 20240610 */

/****** Object:  StoredProcedure [dbo].[procAudGenerateAudTable]    Script Date: 5/23/2024 11:01:41 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
---------------------------------------------------------------
-- AUDIT TRAIL proc to populate record in tblAudTables
-- TableName: ex for Shared -|tblAgent|tblAgentContact|tblAttorney|tblClient|tblClient_ExtDesCtry|tblClientContact|tblContactPerson|tblCurrencyType|tblOwner|tblOwnerContact|tblPrdBrand|tblPrdProduct|tblPrdProductCategory|tblPrdProductGroup|tblPrdRelatedProduct|tblPrdSale|
-- Check tblCPiSystems for SytemType code

---------------------------------------------------------------
CREATE OR ALTER PROC [dbo].[procAudGenerateAudTable] (
		@Schema_Name VARCHAR(50),
		@TableName NVARCHAR(MAX) = NULL,
		@TablePrefix VARCHAR(10) = NULL,
		@LogTable VARCHAR(25),
		@SystemType VARCHAR(1)
)
AS 
BEGIN
	Set NoCount ON   

	INSERT INTO tblAudTables (TableName, DisplayName, SystemType, IsInAudit, IdentityField, ParentIdField, LogTable, PKeyExpr, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT 
			t.TABLE_NAME AS TableName, 
			REPLACE(t.TABLE_NAME, 'tbl', '') AS DisplayName, 
			@SystemType AS SystemType, 
			1 AS IsInAudit,
			c.COLUMN_NAME AS IdentityField,
			NULL AS ParentIdField,
			@LogTable AS LogTable,
			NULL AS PKeyExpr,
			'CPi' AS CreatedBy,
			'CPi' AS UpdatedBy,
			GETDATE() As DateCreated,
			GETDATE() AS LastUpdate
		FROM INFORMATION_SCHEMA.TABLES AS t
		INNER JOIN INFORMATION_SCHEMA.COLUMNS AS c ON c.TABLE_CATALOG = t.TABLE_CATALOG and c.TABLE_SCHEMA = t.TABLE_SCHEMA and c.TABLE_NAME = t.TABLE_NAME
		INNER JOIN INFORMATION_SCHEMA.KEY_COLUMN_USAGE AS kc ON c.TABLE_CATALOG = kc.TABLE_CATALOG and c.TABLE_SCHEMA = kc.TABLE_SCHEMA and c.TABLE_NAME = kc.TABLE_NAME and c.COLUMN_NAME = kc.COLUMN_NAME
		INNER JOIN INFORMATION_SCHEMA.TABLE_CONSTRAINTS AS tc ON tc.TABLE_CATALOG = kc.TABLE_CATALOG and tc.TABLE_SCHEMA = kc.TABLE_SCHEMA and tc.TABLE_NAME = kc.TABLE_NAME and tc.CONSTRAINT_NAME = kc.CONSTRAINT_NAME 
		LEFT JOIN tblAudTables AS auT ON t.TABLE_NAME = auT.TableName
		WHERE t.TABLE_TYPE <> 'VIEW' AND tc.CONSTRAINT_TYPE = 'PRIMARY KEY' AND auT.TableName IS NULL
		AND t.TABLE_SCHEMA = @Schema_Name
		AND  ((ISNULL(@TableName,'') > '' AND @TableName LIKE '%|' + t.TABLE_NAME + '|%')
			OR
			(ISNULL(@TablePrefix,'') > '' AND t.TABLE_NAME LIKE @TablePrefix + '%'))
		AND NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS AS c1 WHERE c1.TABLE_CATALOG = t.TABLE_CATALOG and c1.TABLE_SCHEMA = t.TABLE_SCHEMA and c1.TABLE_NAME = t.TABLE_NAME AND c1.DATA_TYPE IN ('text', 'ntext', 'image'))
END
GO

/****** Object:  StoredProcedure [dbo].[procAudGenerateAudField]    Script Date: 5/23/2024 11:01:41 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
---------------------------------------------------------------
-- AUDIT TRAIL proc to populate record in tblAudFields
-- TableName: ex for Shared -|tblAgent|tblAgentContact|

---------------------------------------------------------------
CREATE OR ALTER PROC [dbo].[procAudGenerateAudField] (
		@Schema_Name VARCHAR(50),
		@TableName NVARCHAR(MAX) = NULL		
)
AS 
BEGIN
	Set NoCount ON   

	INSERT INTO tblAudFields(TableId, FieldName, FieldType, IsInAudit, IsInPKey, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT 
		auT.TableId AS TableId, 
		c.COLUMN_NAME AS FieldName, 
		c.DATA_TYPE AS FieldType, 
		1 AS IsInAudit, 
		0 AS IsInPKey, 
		'CPi' AS CreatedBy, 'CPi' AS UpdatedBy, 
		GETDATE() AS DateCreated, GETDATE() AS LastUpdate
	FROM INFORMATION_SCHEMA.COLUMNS AS c
	INNER JOIN INFORMATION_SCHEMA.TABLES AS t ON c.TABLE_CATALOG = t.TABLE_CATALOG AND c.TABLE_SCHEMA = t.TABLE_SCHEMA AND c.TABLE_NAME = t.TABLE_NAME
	INNER JOIN tblAudTables AS auT ON t.TABLE_NAME = auT.TableName AND t.TABLE_TYPE <> 'VIEW'
	LEFT JOIN tblAudFields AS auF ON auT.TableId = auF.TableId AND auF.FieldName = c.COLUMN_NAME	
	WHERE auF.FieldName IS NULL AND c.DATA_TYPE NOT IN ('text','ntext','image')
	AND t.TABLE_SCHEMA = @Schema_Name
	AND (ISNULL(@TableName,'') = '' OR @TableName LIKE '%|' + auT.TableName + '|%')
	ORDER BY auT.TableId, c.COLUMN_NAME


	UPDATE auF
	SET IsInPKey = 1
	FROM INFORMATION_SCHEMA.COLUMNS AS c
	INNER JOIN INFORMATION_SCHEMA.TABLES AS t ON c.TABLE_CATALOG = t.TABLE_CATALOG AND c.TABLE_SCHEMA = t.TABLE_SCHEMA AND c.TABLE_NAME = t.TABLE_NAME
	INNER JOIN tblAudTables AS auT ON t.TABLE_NAME = auT.TableName AND t.TABLE_TYPE <> 'VIEW'
	INNER JOIN tblAudFields AS auF ON auT.TableId = auF.TableId AND auF.FieldName = c.COLUMN_NAME
	INNER JOIN INFORMATION_SCHEMA.KEY_COLUMN_USAGE AS kc ON c.TABLE_CATALOG = kc.TABLE_CATALOG and c.TABLE_SCHEMA = kc.TABLE_SCHEMA and c.TABLE_NAME = kc.TABLE_NAME and c.COLUMN_NAME = kc.COLUMN_NAME
	INNER JOIN INFORMATION_SCHEMA.TABLE_CONSTRAINTS AS tc ON tc.TABLE_CATALOG = kc.TABLE_CATALOG and tc.TABLE_SCHEMA = kc.TABLE_SCHEMA and tc.TABLE_NAME = kc.TABLE_NAME and tc.CONSTRAINT_NAME = kc.CONSTRAINT_NAME
	WHERE auF.IsInPKey = 0 AND tc.CONSTRAINT_TYPE = 'PRIMARY KEY'

	DELETE auF
	FROM tblAudFields AS auF 
	INNER JOIN tblAudTables AS auT ON auF.TableId = auT.TableId
	INNER JOIN INFORMATION_SCHEMA.TABLES AS t ON t.TABLE_NAME = auT.TableName AND t.TABLE_TYPE <> 'VIEW'
	LEFT JOIN INFORMATION_SCHEMA.COLUMNS AS c ON c.TABLE_CATALOG = t.TABLE_CATALOG AND c.TABLE_SCHEMA = t.TABLE_SCHEMA AND c.TABLE_NAME = t.TABLE_NAME AND c.COLUMN_NAME = auF.FieldName
	WHERE c.COLUMN_NAME IS NULL 
	AND t.TABLE_SCHEMA = @Schema_Name
	AND (ISNULL(@TableName,'') = '' OR @TableName LIKE '%|' + auT.TableName + '|%')
END
GO

/****** Object:  StoredProcedure [dbo].[procAudGenerateAll]    Script Date: 5/23/2024 11:01:41 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
---------------------------------------------------------------
-- AUDIT TRAIL proc to populate record in tblAudTables and tblAudFields
-- Check tblCPiSystems for SytemType code
---------------------------------------------------------------
CREATE OR ALTER PROC [dbo].[procAudGenerateAll]
AS 
BEGIN
	Set NoCount ON  
	--SHARED AUX
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TableName=N'|tblAgent|tblAgentContact|tblAttorney|tblClient|tblClient_ExtDesCtry|tblClientContact|tblContactPerson|tblCurrencyType|tblOwner|tblOwnerContact|tblPrdBrand|tblPrdProduct|tblPrdProductCategory|tblPrdProductGroup|tblPrdRelatedProduct|tblPrdSale|',@LogTable='SharedAuditLog',@SystemType='S'

	--AMS
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblAMS',@LogTable='AmsAuditLog',@SystemType='A'

	--CHECK tblAMSOrphan_Due

	--DMS
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblDMS',@LogTable='DmsAuditLog',@SystemType='D'


	--Foregin Filing
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblFF',@LogTable='FFAuditLog',@SystemType='F'


	--General Matter
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblGM',@LogTable='GnmAuditLog',@SystemType='G'


	--Patent Clearance
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblPac',@LogTable='PacAuditLog',@SystemType='E'


	--Patent
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblPat',@LogTable='PatAuditLog',@SystemType='P'

	--Renewal Management
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblRM',@LogTable='RMAuditLog',@SystemType='R'

	--Search Request / Trademark Clearance
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblTmc',@LogTable='TmcAuditLog',@SystemType='C'

	--Trademark
	EXEC [dbo].[procAudGenerateAudTable] @Schema_Name = 'dbo',@TablePrefix='tblTmk',@LogTable='TmkAuditLog',@SystemType='T'


	--Populate fields for all table in tblAudTables
	EXEC [dbo].[procAudGenerateAudField] @Schema_Name='dbo'

END
GO


--REMOVE OLD TABLES FROM tblAudTables
DELETE FROM audT
FROM tblAudTables AS audT
LEFT JOIN INFORMATION_SCHEMA.TABLES AS t ON audT.TableName = t.TABLE_NAME AND t.TABLE_SCHEMA = 'dbo'
WHERE t.TABLE_NAME IS NULL
GO

--POPUPLATE tblAudTables and tblAudFields
EXEC [dbo].[procAudGenerateAll]
GO

--Turn on all fields except timestamp
UPDATE tblAudFields
SET IsInAudit = CASE WHEN (FieldType = 'timestamp') THEN 0 ELSE 1 END
GO

--Turn off CreatedBy/UpdatedBy/DateCreated/LastUpdate
UPDATE tblAudFields
SET IsInAudit = 0
WHERE FieldName IN ('CreatedBy', 'UpdatedBy', 'DateCreated', 'LastUpdate')
GO

--Turn on all tables
UPDATE tblAudTables
SET IsInAudit = 1
GO

--Build triggers for all tables in tblAudTables
EXEC dbo.procAudBuildTriggerAll @Schema_Name='dbo'
GO

UPDATE tblAudTables
SET LogTable = 'SharedAuditLog'
WHERE SystemType = 'S' AND LogTable IS NULL
GO

UPDATE tblAudFields
SET IsInAudit = 0
WHERE FieldName = 'RespOffice'
GO


--Clean Up
--Remove *CopySetting tables
DELETE FROM tblAudTables WHERE TableName LIKE '%CopySetting'
GO
DELETE FROM tblAudTables WHERE TableName LIKE '%Copy%'
GO

--Remove *Log tables
DELETE FROM tblAudTables WHERE TableName LIKE '%Log%'
GO
DELETE FROM tblAudTables WHERE TableName LIKE '%Update%'
GO

--Remove *Image tables
DELETE FROM tblAudTables WHERE TableName LIKE '%Image%'
GO

--Populate PKeyExpr in tblAudTables

UPDATE tblAudTables SET ParentIdField = 'AgentID', PKeyExpr = 'Select AgentID As tmpId, ''Agent~''+[Agent] As PKeyExpr From tblAgent' WHERE TableName = 'tblAgentContact' AND IdentityField ='AgentContactID'

UPDATE tblAudTables SET ParentIdField = 'AnnID', PKeyExpr = 'Select AnnID As tmpId, ''CPIClientCode~''+[CPIClientCode]+''|CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase]+''|PrevCaseNumber~''+[PrevCaseNumber] As PKeyExpr From tblAMSMain' WHERE TableName = 'tblAMSAbstract' AND IdentityField ='AnnID'

UPDATE tblAudTables SET ParentIdField = 'AnnID', PKeyExpr = 'Select AnnID As tmpId, ''CPIClientCode~''+[CPIClientCode]+''|CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase]+''|PrevCaseNumber~''+[PrevCaseNumber] As PKeyExpr From tblAMSMain' WHERE TableName = 'tblAMSDue' AND IdentityField ='DueID'

UPDATE tblAudTables SET ParentIdField = 'FeeSetupName', PKeyExpr = 'Select FeeSetupName As tmpId, ''FeeSetupName~''+[FeeSetupName] As PKeyExpr From tblAMSFee' WHERE TableName = 'tblAMSFee_Dtl' AND IdentityField ='FeeDetailId'

UPDATE tblAudTables SET ParentIdField = 'AnnID', PKeyExpr = 'Select AnnID As tmpId, ''CPIClientCode~''+[CPIClientCode]+''|CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase]+''|PrevCaseNumber~''+[PrevCaseNumber] As PKeyExpr From tblAMSMain' WHERE TableName = 'tblAMSLicensee' AND IdentityField ='LicenseeId'

UPDATE tblAudTables SET ParentIdField = 'OrphanID', PKeyExpr = 'Select OrphanID As tmpId, ''CPIClientCode~''+[CPIClientCode]+''|CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase]+''|PrevCaseNumber~''+[PrevCaseNumber] As PKeyExpr From tblAMSOrphan_Main' WHERE TableName = 'tblAMSOrphan_Due' AND IdentityField ='OrphanID'

UPDATE tblAudTables SET ParentIdField = 'AnnID', PKeyExpr = 'Select AnnID As tmpId, ''CPIClientCode~''+[CPIClientCode]+''|CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase]+''|PrevCaseNumber~''+[PrevCaseNumber] As PKeyExpr From tblAMSMain' WHERE TableName = 'tblAMSProduct' AND IdentityField ='Id'

UPDATE tblAudTables SET ParentIdField = 'AnnID', PKeyExpr = 'Select AnnID As tmpId, ''CPIClientCode~''+[CPIClientCode]+''|CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase]+''|PrevCaseNumber~''+[PrevCaseNumber] As PKeyExpr From tblAMSMain' WHERE TableName = 'tblAMSProjectionDtl' AND IdentityField ='DueID'

UPDATE tblAudTables SET ParentIdField = 'ClientID', PKeyExpr = 'Select ClientID As tmpId, ''Client~''+[Client] As PKeyExpr From tblClient' WHERE TableName = 'tblClient_ExtDesCtry' AND IdentityField ='EntityDesCtryID'

UPDATE tblAudTables SET ParentIdField = 'ClientID', PKeyExpr = 'Select ClientID As tmpId, ''Client~''+[Client] As PKeyExpr From tblClient' WHERE TableName = 'tblClientContact' AND IdentityField ='ClientContactID'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSActionDue' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'ActionTypeID', PKeyExpr = 'Select ActionTypeID As tmpId, ''ActionType~''+[ActionType] As PKeyExpr From tblDMSActionType' WHERE TableName = 'tblDMSActionParameter' AND IdentityField ='ActParamId'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSDisclosureRelatedDisclosure' AND IdentityField ='RelatedId'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSDisclosureStatusHistory' AND IdentityField ='LogID'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSDiscussion' AND IdentityField ='DiscussId'

UPDATE tblAudTables SET ParentIdField = 'DiscussId', PKeyExpr = 'Select DiscussId As tmpId, ''DiscussId~''+cast([DiscussId] as varchar) As PKeyExpr From tblDMSDiscussion' WHERE TableName = 'tblDMSDiscussionReply' AND IdentityField ='ReplyId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblDMSDueDate' WHERE TableName = 'tblDMSDueDate_Log' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblDMSDueDate' WHERE TableName = 'tblDMSDueDateExtension' AND IdentityField ='ExtensionId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblDMSDueDate' WHERE TableName = 'tblDMSDueDateTakenLog' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSKeyword' AND IdentityField ='KwdId'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSPreview' AND IdentityField ='DMSPreviewId'

UPDATE tblAudTables SET ParentIdField = 'QuestionId', PKeyExpr = 'Select QuestionId As tmpId, ''QuestionId~''+cast([QuestionId] as varchar) As PKeyExpr From tblDMSQuestionGuide' WHERE TableName = 'tblDMSQuestionGuideChild' AND IdentityField ='ChildId'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSRecommendationHistory' AND IdentityField ='LogID'

UPDATE tblAudTables SET ParentIdField = 'DMSId', PKeyExpr = 'Select DMSId As tmpId, ''DisclosureNumber~''+[DisclosureNumber] As PKeyExpr From tblDMSDisclosure' WHERE TableName = 'tblDMSValuation' AND IdentityField ='DMSValId'

UPDATE tblAudTables SET ParentIdField = 'ValId', PKeyExpr = 'Select ValId As tmpId, ''Category~''+[Category] As PKeyExpr From tblDMSValuationMatrix' WHERE TableName = 'tblDMSValuationMatrixRate' AND IdentityField ='RateId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblDMSWorkflow' WHERE TableName = 'tblDMSWorkflowAction' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'MatId', PKeyExpr = 'Select MatId As tmpId, ''CaseNumber~''+[CaseNumber]+''|SubCase~''+[SubCase] As PKeyExpr From tblGMMatter' WHERE TableName = 'tblGMActionDue' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'ActionTypeID', PKeyExpr = 'Select ActionTypeID As tmpId, ''ActionType~''+[ActionType]+''|Country~''+[Country] As PKeyExpr From tblGMActionType' WHERE TableName = 'tblGMActionParameter' AND IdentityField ='ActParamId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country] As PKeyExpr From tblGMCountry' WHERE TableName = 'tblGMAreaCountry' AND IdentityField ='AreaCountryID'

UPDATE tblAudTables SET ParentIdField = 'CostType', PKeyExpr = 'Select CostType As tmpId, ''CostType~''+[CostType] As PKeyExpr From tblGMCostType' WHERE TableName = 'tblGMBudgetManagement' AND IdentityField ='BMId'

UPDATE tblAudTables SET ParentIdField = 'MatId', PKeyExpr = 'Select MatId As tmpId, ''CaseNumber~''+[CaseNumber]+''|SubCase~''+[SubCase] As PKeyExpr From tblGMMatter' WHERE TableName = 'tblGMCostTracking' AND IdentityField ='CostTrackId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblGMDueDate' WHERE TableName = 'tblGMDueDateDeDocket' AND IdentityField ='DeDocketId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblGMDueDate' WHERE TableName = 'tblGMDueDateExtension' AND IdentityField ='ExtensionId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblGMDueDate' WHERE TableName = 'tblGMDueDateTakenLog' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'MatId', PKeyExpr = 'Select MatId As tmpId, ''CaseNumber~''+[CaseNumber]+''|SubCase~''+[SubCase] As PKeyExpr From tblGMMatter' WHERE TableName = 'tblGMMatterKeyword' AND IdentityField ='KwdId'

UPDATE tblAudTables SET ParentIdField = 'MatId', PKeyExpr = 'Select MatId As tmpId, ''CaseNumber~''+[CaseNumber]+''|SubCase~''+[SubCase] As PKeyExpr From tblGMMatter' WHERE TableName = 'tblGMMatterRelatedMatter' AND IdentityField ='GMMId'

UPDATE tblAudTables SET ParentIdField = 'MatId', PKeyExpr = 'Select MatId As tmpId, ''CaseNumber~''+[CaseNumber]+''|SubCase~''+[SubCase] As PKeyExpr From tblGMMatter' WHERE TableName = 'tblGMProduct' AND IdentityField ='Id'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblGMWorkflow' WHERE TableName = 'tblGMWorkflowAction' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblGMWorkflow' WHERE TableName = 'tblGMWorkflowActionParameter' AND IdentityField ='ActParamId'

UPDATE tblAudTables SET ParentIdField = 'OwnerID', PKeyExpr = 'Select OwnerID As tmpId, ''Owner~''+[Owner] As PKeyExpr From tblOwner' WHERE TableName = 'tblOwnerContact' AND IdentityField ='OwnerContactID'

UPDATE tblAudTables SET ParentIdField = 'PacId', PKeyExpr = 'Select PacId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPacClearance' WHERE TableName = 'tblPacClearanceStatusHistory' AND IdentityField ='LogID'

UPDATE tblAudTables SET ParentIdField = 'PacId', PKeyExpr = 'Select PacId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPacClearance' WHERE TableName = 'tblPacDiscussion' AND IdentityField ='DiscussId'

UPDATE tblAudTables SET ParentIdField = 'DiscussId', PKeyExpr = 'Select DiscussId As tmpId, ''DiscussId~''+cast([DiscussId] as varchar) As PKeyExpr From tblPacDiscussion' WHERE TableName = 'tblPacDiscussionReply' AND IdentityField ='ReplyId'

UPDATE tblAudTables SET ParentIdField = 'PacId', PKeyExpr = 'Select PacId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPacClearance' WHERE TableName = 'tblPacInventor' AND IdentityField ='PacInventorID'

UPDATE tblAudTables SET ParentIdField = 'PacId', PKeyExpr = 'Select PacId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPacClearance' WHERE TableName = 'tblPacKeyword' AND IdentityField ='KwdId'

UPDATE tblAudTables SET ParentIdField = 'PacId', PKeyExpr = 'Select PacId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPacClearance' WHERE TableName = 'tblPacQuestion' AND IdentityField ='PacQuestionId'

UPDATE tblAudTables SET ParentIdField = 'GroupId', PKeyExpr = 'Select GroupId As tmpId, ''GroupName~''+[GroupName] As PKeyExpr From tblPacQuestionGroup' WHERE TableName = 'tblPacQuestionGuide' AND IdentityField ='QuestionId'

UPDATE tblAudTables SET ParentIdField = 'QuestionId', PKeyExpr = 'Select QuestionId As tmpId, ''QuestionId~''+cast([QuestionId] as varchar) As PKeyExpr From tblPacQuestionGuide' WHERE TableName = 'tblPacQuestionGuideChild' AND IdentityField ='ChildId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblPacWorkflow' WHERE TableName = 'tblPacWorkflowAction' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'CaseNumber', PKeyExpr = 'Select CaseNumber As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatActionDue' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'InvId', PKeyExpr = 'Select InvId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPatInvention' WHERE TableName = 'tblPatActionDueInv' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'ActionTypeID', PKeyExpr = 'Select ActionTypeID As tmpId, ''ActionType~''+[ActionType]+''|Country~''+[Country]+''|CDueId~''+cast([CDueId] as varchar) As PKeyExpr From tblPatActionType' WHERE TableName = 'tblPatActionParameter' AND IdentityField ='ActParamId'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatAppNonPatLiterature' AND IdentityField ='NonPatLiteratureID'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatAppRelatedCases' AND IdentityField ='RelatedCasesID'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatAppStatusHistory' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country] As PKeyExpr From tblPatCountry' WHERE TableName = 'tblPatAreaCountry' AND IdentityField ='AreaCtryId'

UPDATE tblAudTables SET ParentIdField = 'CostType', PKeyExpr = 'Select CostType As tmpId, ''CostType~''+[CostType] As PKeyExpr From tblPatCostType' WHERE TableName = 'tblPatBudgetManagement' AND IdentityField ='BMId'

UPDATE tblAudTables SET ParentIdField = 'CEAnnuityId', PKeyExpr = 'Select CEAnnuityId As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType]+''|EntityStatus~''+[EntityStatus] As PKeyExpr From tblPatCEAnnuitySetup' WHERE TableName = 'tblPatCEAnnuityCost' AND IdentityField ='CostId'

UPDATE tblAudTables SET ParentIdField = 'CECountryId', PKeyExpr = 'Select CECountryId As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType]+''|EntityStatus~''+[EntityStatus] As PKeyExpr From tblPatCECountrySetup' WHERE TableName = 'tblPatCECountryCost' AND IdentityField ='CostId'

UPDATE tblAudTables SET ParentIdField = 'FeeSetupId', PKeyExpr = 'Select FeeSetupId As tmpId, ''CEFeeSetupName~''+[CEFeeSetupName] As PKeyExpr From tblPatCEFee' WHERE TableName = 'tblPatCEFee_Dtl' AND IdentityField ='FeeDetailId'

UPDATE tblAudTables SET ParentIdField = 'CEGeneralId', PKeyExpr = 'Select CEGeneralId As tmpId, ''CostSetup~''+[CostSetup] As PKeyExpr From tblPatCEGeneralSetup' WHERE TableName = 'tblPatCEGeneralCost' AND IdentityField ='CostId'

UPDATE tblAudTables SET ParentIdField = 'KeyId', PKeyExpr = 'Select KeyId As tmpId, ''Name~''+[Name]+''|UserId~''+[UserId] As PKeyExpr From tblPatCostEstimator' WHERE TableName = 'tblPatCEQuestionCountry' AND IdentityField ='EntityId'

UPDATE tblAudTables SET ParentIdField = 'KeyId', PKeyExpr = 'Select KeyId As tmpId, ''Name~''+[Name]+''|UserId~''+[UserId] As PKeyExpr From tblPatCostEstimator' WHERE TableName = 'tblPatCEQuestionGeneral' AND IdentityField ='EntityId'

UPDATE tblAudTables SET ParentIdField = 'KeyId', PKeyExpr = 'Select KeyId As tmpId, ''Name~''+[Name]+''|UserId~''+[UserId] As PKeyExpr From tblPatCostEstimator' WHERE TableName = 'tblPatCostEstimatorCountry' AND IdentityField ='EntityId'

UPDATE tblAudTables SET ParentIdField = 'CaseNumber', PKeyExpr = 'Select CaseNumber As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatCostTracking' AND IdentityField ='CostTrackId'

UPDATE tblAudTables SET ParentIdField = 'InvId', PKeyExpr = 'Select InvId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPatInvention' WHERE TableName = 'tblPatCostTrackingInv' AND IdentityField ='CostTrackInvId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType] As PKeyExpr From tblPatCountryLaw' WHERE TableName = 'tblPatCountryDue' AND IdentityField ='CDueId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType] As PKeyExpr From tblPatCountryLaw' WHERE TableName = 'tblPatCountryExp' AND IdentityField ='CExpId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType] As PKeyExpr From tblPatCountryLaw' WHERE TableName = 'tblPatDesCaseType' AND IdentityField ='DesCaseTypeID'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatDesignatedCountry' AND IdentityField ='DesId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDate' WHERE TableName = 'tblPatDueDate_Log' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDate' WHERE TableName = 'tblPatDueDateDeDocket' AND IdentityField ='DeDocketId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDate' WHERE TableName = 'tblPatDueDateExtension' AND IdentityField ='ExtensionId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDateInv' WHERE TableName = 'tblPatDueDateInv_Log' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDateInv' WHERE TableName = 'tblPatDueDateInvDeDocket' AND IdentityField ='DeDocketId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDateInv' WHERE TableName = 'tblPatDueDateInvExtension' AND IdentityField ='ExtensionId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDateInv' WHERE TableName = 'tblPatDueDateInvTakenLog' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblPatDueDate' WHERE TableName = 'tblPatDueDateTakenLog' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'MapId', PKeyExpr = 'Select MapId As tmpId, ''MapName~''+[MapName] As PKeyExpr From tblPatEPODocumentMap' WHERE TableName = 'tblPatEPODocumentMapGuide' AND IdentityField ='GuideId'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatIDSRelatedCases' AND IdentityField ='RelatedCasesID'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatIDSRelatedCasesInfo' AND IdentityField ='RelatedCasesID'

UPDATE tblAudTables SET ParentIdField = 'InvId', PKeyExpr = 'Select InvId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPatInvention' WHERE TableName = 'tblPatInventionRelatedDisclosure' AND IdentityField ='KeyId'

UPDATE tblAudTables SET ParentIdField = 'InvId', PKeyExpr = 'Select InvId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPatInvention' WHERE TableName = 'tblPatInventionRelatedInvention' AND IdentityField ='RelatedId'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatOwnerApp' AND IdentityField ='OwnerAppID'
UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatProduct' AND IdentityField ='Id'

UPDATE tblAudTables SET ParentIdField = 'InvId', PKeyExpr = 'Select InvId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblPatInvention' WHERE TableName = 'tblPatProductInv' AND IdentityField ='Id'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatRelatedTrademark' AND IdentityField ='RelatedTmkId'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatScore' AND IdentityField ='ScoreID'

UPDATE tblAudTables SET ParentIdField = 'AppId', PKeyExpr = 'Select AppId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblPatCountryApplication' WHERE TableName = 'tblPatTerminalDisclaimer' AND IdentityField ='TerminalDisclaimerId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblPatWorkflow' WHERE TableName = 'tblPatWorkflowAction' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblPatWorkflow' WHERE TableName = 'tblPatWorkflowActionParameter' AND IdentityField ='ActParamId'

UPDATE tblAudTables SET ParentIdField = 'ProductId', PKeyExpr = 'Select ProductId As tmpId, ''ProductCode~''+[ProductCode] As PKeyExpr From tblPrdProduct' WHERE TableName = 'tblPrdRelatedProduct' AND IdentityField ='RelatedId'

UPDATE tblAudTables SET ParentIdField = 'ProductId', PKeyExpr = 'Select ProductId As tmpId, ''ProductCode~''+[ProductCode] As PKeyExpr From tblPrdProduct' WHERE TableName = 'tblPrdSale' AND IdentityField ='SaleId'

UPDATE tblAudTables SET ParentIdField = 'TmcId', PKeyExpr = 'Select TmcId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblTmcClearance' WHERE TableName = 'tblTmcClearanceStatusHistory' AND IdentityField ='LogID'

UPDATE tblAudTables SET ParentIdField = 'TmcId', PKeyExpr = 'Select TmcId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblTmcClearance' WHERE TableName = 'tblTmcDiscussion' AND IdentityField ='DiscussId'

UPDATE tblAudTables SET ParentIdField = 'DiscussId', PKeyExpr = 'Select DiscussId As tmpId, ''DiscussId~''+cast([DiscussId] as varchar) As PKeyExpr From tblTmcDiscussion' WHERE TableName = 'tblTmcDiscussionReply' AND IdentityField ='ReplyId'

UPDATE tblAudTables SET ParentIdField = 'TmcId', PKeyExpr = 'Select TmcId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblTmcClearance' WHERE TableName = 'tblTmcKeyword' AND IdentityField ='KwdId'

UPDATE tblAudTables SET ParentIdField = 'TmcId', PKeyExpr = 'Select TmcId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblTmcClearance' WHERE TableName = 'tblTmcList' AND IdentityField ='ListId'

UPDATE tblAudTables SET ParentIdField = 'TmcId', PKeyExpr = 'Select TmcId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblTmcClearance' WHERE TableName = 'tblTmcQuestion' AND IdentityField ='TmcQuestionId'

UPDATE tblAudTables SET ParentIdField = 'GroupId', PKeyExpr = 'Select GroupId As tmpId, ''GroupName~''+[GroupName] As PKeyExpr From tblTmcQuestionGroup' WHERE TableName = 'tblTmcQuestionGuide' AND IdentityField ='QuestionId'

UPDATE tblAudTables SET ParentIdField = 'QuestionId', PKeyExpr = 'Select QuestionId As tmpId, ''QuestionId~''+cast([QuestionId] as varchar) As PKeyExpr From tblTmcQuestionGuide' WHERE TableName = 'tblTmcQuestionGuideChild' AND IdentityField ='ChildId'

UPDATE tblAudTables SET ParentIdField = 'TmcId', PKeyExpr = 'Select TmcId As tmpId, ''CaseNumber~''+[CaseNumber] As PKeyExpr From tblTmcClearance' WHERE TableName = 'tblTmcRelatedTrademark' AND IdentityField ='KeyId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''Workflow~''+[Workflow]+''|TriggerTypeId~''+cast([TriggerTypeId] as varchar)+''|TriggerValueId~''+cast([TriggerValueId] as varchar) As PKeyExpr From tblTmcWorkflow' WHERE TableName = 'tblTmcWorkflowAction' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkActionDue' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'ActionTypeID', PKeyExpr = 'Select ActionTypeID As tmpId, ''ActionType~''+[ActionType]+''|Country~''+[Country]+''|CDueId~''+cast([CDueId] as varchar) As PKeyExpr From tblTmkActionType' WHERE TableName = 'tblTmkActionParameter' AND IdentityField ='ActParamId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country] As PKeyExpr From tblTmkCountry' WHERE TableName = 'tblTmkAreaCountry' AND IdentityField ='AreaCtryId'

UPDATE tblAudTables SET ParentIdField = 'CostType', PKeyExpr = 'Select CostType As tmpId, ''CostType~''+[CostType] As PKeyExpr From tblTmkCostType' WHERE TableName = 'tblTmkBudgetManagement' AND IdentityField ='BMId'

UPDATE tblAudTables SET ParentIdField = 'CECountryId', PKeyExpr = 'Select CECountryId As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType] As PKeyExpr From tblTmkCECountrySetup' WHERE TableName = 'tblTmkCECountryCost' AND IdentityField ='CostId'

UPDATE tblAudTables SET ParentIdField = 'CostId', PKeyExpr = 'Select CostId As tmpId, ''CostId~''+cast([CostId] as varchar) As PKeyExpr From tblTmkCECountryCost' WHERE TableName = 'tblTmkCECountryCostChild' AND IdentityField ='CCId'

UPDATE tblAudTables SET ParentIdField = 'FeeSetupId', PKeyExpr = 'Select FeeSetupId As tmpId, ''CEFeeSetupName~''+[CEFeeSetupName] As PKeyExpr From tblTmkCEFee' WHERE TableName = 'tblTmkCEFee_Dtl' AND IdentityField ='FeeDetailId'

UPDATE tblAudTables SET ParentIdField = 'CEGeneralId', PKeyExpr = 'Select CEGeneralId As tmpId, ''CostSetup~''+[CostSetup] As PKeyExpr From tblTmkCEGeneralSetup' WHERE TableName = 'tblTmkCEGeneralCost' AND IdentityField ='CostId'

UPDATE tblAudTables SET ParentIdField = 'KeyId', PKeyExpr = 'Select KeyId As tmpId, ''Name~''+[Name]+''|UserId~''+[UserId] As PKeyExpr From tblTmkCostEstimator' WHERE TableName = 'tblTmkCEQuestionCountry' AND IdentityField ='EntityId'

UPDATE tblAudTables SET ParentIdField = 'KeyId', PKeyExpr = 'Select KeyId As tmpId, ''Name~''+[Name]+''|UserId~''+[UserId] As PKeyExpr From tblTmkCostEstimator' WHERE TableName = 'tblTmkCEQuestionGeneral' AND IdentityField ='EntityId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkConflict' AND IdentityField ='ConflictID'

UPDATE tblAudTables SET ParentIdField = 'KeyId', PKeyExpr = 'Select KeyId As tmpId, ''Name~''+[Name]+''|UserId~''+[UserId] As PKeyExpr From tblTmkCostEstimator' WHERE TableName = 'tblTmkCostEstimatorCountry' AND IdentityField ='EntityId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkCostTracking' AND IdentityField ='CostTrackId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType] As PKeyExpr From tblTmkCountryLaw' WHERE TableName = 'tblTmkCountryDue' AND IdentityField ='CDueId'

UPDATE tblAudTables SET ParentIdField = 'Country', PKeyExpr = 'Select Country As tmpId, ''Country~''+[Country]+''|CaseType~''+[CaseType] As PKeyExpr From tblTmkCountryLaw' WHERE TableName = 'tblTmkDesCaseType' AND IdentityField ='DesCaseTypeID'

UPDATE tblAudTables SET ParentIdField = 'TmkId', PKeyExpr = 'Select TmkId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkDesignatedCountry' AND IdentityField ='DesId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblTmkDueDate' WHERE TableName = 'tblTmkDueDate_Log' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblTmkDueDate' WHERE TableName = 'tblTmkDueDateDeDocket' AND IdentityField ='DeDocketId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblTmkDueDate' WHERE TableName = 'tblTmkDueDateExtension' AND IdentityField ='ExtensionId'

UPDATE tblAudTables SET ParentIdField = 'DDId', PKeyExpr = 'Select DDId As tmpId, ''ActId~''+cast([ActId] as varchar)+''|ActionDue~''+[ActionDue]+''|DueDate~''+cast([DueDate] as varchar) As PKeyExpr From tblTmkDueDate' WHERE TableName = 'tblTmkDueDateTakenLog' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'TmkId', PKeyExpr = 'Select TmkId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkOwner' AND IdentityField ='TmkOwnerID'

UPDATE tblAudTables SET ParentIdField = 'TmkId', PKeyExpr = 'Select TmkId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkProduct' AND IdentityField ='Id'

UPDATE tblAudTables SET ParentIdField = 'TmkId', PKeyExpr = 'Select TmkId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkRelatedTrademark' AND IdentityField ='RelatedId'

UPDATE tblAudTables SET ParentIdField = 'TmkId', PKeyExpr = 'Select TmkId As tmpId, ''CaseNumber~''+[CaseNumber]+''|Country~''+[Country]+''|SubCase~''+[SubCase] As PKeyExpr From tblTmkTrademark' WHERE TableName = 'tblTmkTrademarkStatusHistory' AND IdentityField ='LogId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblTmkWorkflow' WHERE TableName = 'tblTmkWorkflowAction' AND IdentityField ='ActId'

UPDATE tblAudTables SET ParentIdField = 'WrkId', PKeyExpr = 'Select WrkId As tmpId, ''WrkId~''+cast([WrkId] as varchar) As PKeyExpr From tblTmkWorkflow' WHERE TableName = 'tblTmkWorkflowActionParameter' AND IdentityField ='ActParamId'
GO


UPDATE f
SET IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.PKeyExpr IS NULL 
AND f.FieldName IN ('CaseNumber', 'DisclosureNumber', 'Country', 'SubCase') 
AND f.IsInPKey = 0 
AND t.SystemType <> 'S'
AND t.TableName NOT IN ('tblAMSVATRate', 'tblFFDueCountry', 'tblGMActionType', 'tblGMOtherParty', 'tblPatActionType', 'tblPatCEAnnuitySetup', 'tblPatCECountrySetup', 'tblPatCountryLaw', 'tblPatInventor', 'tblPatInventorAwardCriteria','tblPatIRFRProductSale', 'tblPatIRProductSale', 'tblPatTaxBase', 'tblPatUnitaryPatent', 'tblRMSReminderSetup', 'tblTmkActionType', 'tblTmkCECountrySetup', 'tblTmkCountry', 'tblTmkCountryLaw')
GO

UPDATE f
SET f.IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.TableName = 'tblAgent' and f.FieldName = 'Agent'
GO

UPDATE f
SET f.IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.TableName = 'tblAttorney' and f.FieldName = 'Attorney'
GO

UPDATE f
SET f.IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.TableName = 'tblClient' and f.FieldName = 'Client'
GO

UPDATE f
SET f.IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.TableName = 'tblContactPerson' and f.FieldName = 'Contact'
GO

UPDATE f
SET f.IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.TableName = 'tblOwner' and f.FieldName = 'Owner'
GO

UPDATE f
SET f.IsInPKey = 1
FROM tblAudFields AS f
INNER JOIN tblAudTables AS t ON f.TableId = t.TableId
WHERE t.TableName = 'tblPrdProduct' and f.FieldName = 'ProductCode'
GO
/* ty 20240610 */

/* jay 06/14/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-06-14'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 06/14/2024 end */