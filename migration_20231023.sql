/* jack 10162023 start */
CREATE OR ALTER                             PROCEDURE [dbo].[procWebPatIDSCrossCheck] 
	( 
	@AppID int = 0, 
	@BaseCaseNumber nvarchar(25)= Null, 
	@BaseCountry nvarchar(5) = null, 
	@BaseSubCase nvarchar(8) = null, 
	@MatchMethod int = 0, 
	@CaseNumber nvarchar(25) = null, 
	@CaseNumbers nvarchar(max) = null,
	@Country nvarchar(5)=null, 
	@Countries nvarchar(max) = null,
	@CountryName nvarchar(50)=null, 
	@CountryNames nvarchar(max) = null,
	@Client nvarchar(10) = null, 
	@Clients nvarchar(max) = null,
	@ClientName nvarchar(60) = null, 
	@ClientNames nvarchar(max) = null,
	@Attorney nvarchar(5) =  NULL, 
	@Attorneys nvarchar(max) = null,
	@AttorneyName nvarchar(60) =  NULL, 
	@AttorneyNames nvarchar(max) = null,
	@GroupArtUnit nvarchar(10)=null,  
	@Inventor nvarchar(50) = null, 
	@Inventors nvarchar(max) = null,
	@Keyword nvarchar(50) = null, 
	@Keywords nvarchar(max) = null,
	@ShowDiscrepancy bit=0, 
	@CaseTypesOp nvarchar(3) = null,
	@ApplicationStatusesOp nvarchar(3) = null,
	@CaseTypes nvarchar(MAX) = NULL, 
	@ApplicationStatuses nvarchar(MAX) = NULL,	
	@RespOffice nvarchar(10) = null
	, @RespOffices nvarchar(max) = null
	, @IncludeRelatedCases bit = 0
	, @ReportFormat int = 0
	, @UserID nvarchar(max) = null
	)
AS
Set NoCount On
	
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

	SET @CaseTypesOp = ISNULL(@CaseTypesOp, 'eq')
	SET @ApplicationStatusesOp = ISNULL(@ApplicationStatusesOp, 'eq')
	
	-- Build Variables for Temp tables
	DECLARE @tmpIDSCompareCase TABLE
	(	RowID			INT IDENTITY,
		AppID			INT, 
		CaseNumber		VARCHAR(25), 
		Country			VARCHAR(5), 
		SubCase			VARCHAR(8), 
		CaseType		VARCHAR(3)
	)
	
	DECLARE @tmpIDSCompareRef TABLE
	(	RowID			INT IDENTITY,
		AppID			INT, 
		RelatedCasesId	INT,
		CaseNumber		VARCHAR(25), Country			VARCHAR(5), 
		SubCase			VARCHAR(8),  RelCountries		VARCHAR(5), 
		CaseType		VARCHAR(3),
		ActiveSwitch	BIT, 		 RelPubNo			VARCHAR(20), 			
		RelPubDate		DATETIME,    RelPatNo			VARCHAR(20), 
		RelIssDate		DATETIME, 	 RelatedDateFiled	DATETIME
	)

	DECLARE @tmpIDSMasterRef TABLE
	(	RowID			INT IDENTITY,
		AppID			INT, 
		RelatedCasesId	INT,
		CaseType		VARCHAR(3),
		RelCountries	VARCHAR(5),  ActiveSwitch		BIT, 
		RelPubNo		VARCHAR(20) null, RelPubDate			DATETIME, 
		RelPatNo		VARCHAR(20) null, RelIssDate			DATETIME,
		RelatedDateFiled DATETIME
	)
	
	DECLARE @tmpIDSCompareReport Table
	(
		RowID			INT	IDENTITY,	AppID			INT, 
		RelatedCasesId INT,
		CaseNumber		VARCHAR(25),	Country			VARCHAR(5),
		SubCase			VARCHAR(8),		RelCountries	VARCHAR(7),
		CaseType		VARCHAR(3),
		RelPubNo		VARCHAR(20) null,	RelPubDate		DATETIME, 
		RelPatNo		VARCHAR(20) null,	RelIssDate		DATETIME,
		CitedInMaster	BIT,			
		CitedInCompare	BIT, 
		RelatedDateFiledInMaster	DATETIME,
		RelatedDateFiledInCompare	DATETIME, 
		ActiveSwitchInMaster		BIT,
		ActiveSwitchInCompare		BIT

	)
	
	
	DECLARE @BaseCaseType VARCHAR(3)
	
	IF @AppID <> 0 
		SELECT @BaseCaseNumber = CaseNumber
				, @BaseCountry = Country
				, @BaseSubCase = SubCase
				, @BaseCaseType= CaseType 
		FROM tblPatCountryApplication WITH (NOLOCK)
		WHERE AppId = @AppID AND (@ExportControl=0 OR ISNULL(ExportControl,0)=0)
	ELSE
	BEGIN
		If (@BaseSubCase IS NULL)

			SELECT @AppID = AppID, @BaseCaseType= CaseType FROM tblPatCountryApplication  WITH (NOLOCK)
			WHERE CaseNumber LIKE @BaseCaseNumber AND 
				Country LIKE @BaseCountry AND
				(SubCase is null OR SubCase = '') AND (@ExportControl=0 OR ISNULL(ExportControl,0)=0)

		ELSE

			SELECT @AppID = AppID, @BaseCaseType= CaseType FROM tblPatCountryApplication  WITH (NOLOCK)
			WHERE CaseNumber LIKE @BaseCaseNumber AND 
				Country LIKE @BaseCountry AND
				SubCase LIKE @BaseSubCase AND (@ExportControl=0 OR ISNULL(ExportControl,0)=0)
	END

	IF @AppID IS NULL or @AppID = 0 
		SELECT @AppId AS BaseAppId, @BaseCaseNumber As BaseCaseNumber, @BaseCountry As BaseCountry, @BaseSubCase As BaseSubCase, @BaseCaseType AS BaseCaseType, * FROM @tmpIDSCompareReport
	ELSE
	BEGIN
		If (@MatchMethod = 1)    -- Same Case Number
			BEGIN
				-- Get all Cases with the same case number for comparison
				INSERT INTO @tmpIDSCompareCase ( AppID, CaseNumber, Country, SubCase, Casetype )
				SELECT ca.AppId, ca.CaseNumber, ca.Country, ca.SubCase, ca.CaseType 
				FROM   dbo.tblPatApplicationStatus apps WITH (NOLOCK) INNER JOIN
					   dbo.tblPatInvention i WITH (NOLOCK) INNER JOIN
					   dbo.tblPatCountryApplication ca WITH (NOLOCK) ON i.InvId = ca.InvId AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0) ON 
					   apps.ApplicationStatus = ca.ApplicationStatus INNER JOIN
					   dbo.tblPatCountry c WITH (NOLOCK) ON ca.Country = c.Country LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty1 WITH (NOLOCK) ON i.Attorney1ID = Atty1.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty2 WITH (NOLOCK) ON i.Attorney2ID = Atty2.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty3 WITH (NOLOCK) ON i.Attorney3ID = Atty3.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty4 WITH (NOLOCK) ON i.Attorney4ID = Atty4.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty5 WITH (NOLOCK) ON i.Attorney5ID = Atty5.AttorneyID LEFT OUTER JOIN
					   dbo.tblClient cl WITH (NOLOCK) ON i.ClientID = cl.ClientID LEFT OUTER JOIN
					   dbo.tblPatIDSRelatedCasesInfo ids WITH (NOLOCK) ON ca.AppId = ids.AppId
				WHERE (ca.CaseNumber LIKE @BaseCaseNumber  AND ca.AppId <> @AppID ) AND 
					  (@CaseNumber IS NULL OR ca.CaseNumber LIKE @CaseNumber) AND 
					  (@Client IS NULL OR cl.Client LIKE @Client) AND 
					  (@ClientName IS NULL OR cl.ClientName LIKE @ClientName) AND 
					  (@Attorney IS NULL OR Atty1.Attorney LIKE @Attorney OR Atty2.Attorney LIKE @Attorney OR Atty3.Attorney LIKE @Attorney OR Atty4.Attorney LIKE @Attorney OR Atty5.Attorney LIKE @Attorney) AND 
					  (@AttorneyName IS NULL 
							OR Atty1.AttorneyName LIKE @AttorneyName 
							OR Atty2.AttorneyName LIKE @AttorneyName 
							OR Atty3.AttorneyName LIKE @AttorneyName
							OR Atty4.AttorneyName LIKE @AttorneyName
							OR Atty5.AttorneyName LIKE @AttorneyName) AND 
					  (@GroupArtUnit IS NULL OR ids.GroupArtUnit LIKE @GroupArtUnit) AND
					  (@Country IS NULL OR ca.Country LIKE @Country) AND
					  (@CountryName IS NULL OR c.CountryName LIKE @CountryName) AND
					  (@Inventor IS NULL 
							OR EXISTS(SELECT [ia].[AppID] 
										FROM [tblPatInventorApp] [ia] WITH (NOLOCK)
										INNER JOIN [tblPatInventor] [ir] WITH (NOLOCK) ON [ia].[InventorID] = [ir].[InventorID] 
										WHERE [ia].[AppId] = ca.[AppId] AND [ir].[Inventor] LIKE @Inventor )) AND 
					  (@Keyword IS NULL 
							OR EXISTS(SELECT [k].[InvID] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK)
										WHERE [k].[InvId] = i.[InvId] AND [k].[Keyword] LIKE @Keyword ) ) AND 
					(@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + ca.CaseNumber + '|%') AND 
					(@Countries IS NULL OR @Countries LIKE '%|' + ca.Country + '|%') AND
					(@CountryNames IS NULL OR @CountryNames LIKE '%|' + c.CountryName + '|%') AND
					(@Keywords IS NULL 
							OR EXISTS(SELECT [k].[InvID] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK)
										WHERE [k].[InvId] = i.[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') ) AND 
					 (@Attorneys IS NULL OR @Attorneys LIKE '%|' + Atty1.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty2.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty3.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty4.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty5.Attorney + '|%') AND 
					 (@AttorneyNames IS NULL 
							OR @AttorneyNames LIKE '%|' + Atty1.AttorneyName + '|%' 
							OR @AttorneyNames LIKE '%|' + Atty2.AttorneyName + '|%' 
							OR @AttorneyNames LIKE '%|' + Atty3.AttorneyName + '|%'
							OR @AttorneyNames LIKE '%|' + Atty4.AttorneyName + '|%'
							OR @AttorneyNames LIKE '%|' + Atty5.AttorneyName + '|%') AND
					(@Clients IS NULL OR @Clients LIKE '%|' + cl.Client + '|%') AND 
					  (@ClientNames IS NULL OR @ClientNames LIKE '%|' + cl.ClientName + '|%') AND
					  (@Inventors IS NULL 
							OR EXISTS(SELECT [ia].[AppID] 
										FROM [tblPatInventorApp] [ia] WITH (NOLOCK)
										INNER JOIN [tblPatInventor] [ir] WITH (NOLOCK) ON [ia].[InventorID] = [ir].[InventorID] 
										WHERE [ia].[AppId] = ca.[AppId] AND @Inventors LIKE '%|' + [ir].[Inventor] + '|%' )) AND 
					 (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') ) AND
					  (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
					AND (@RespOffice IS NULL OR ca.RespOffice LIKE @RespOffice) 
					AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
					And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))
			--Adding Related Cases to Compare
		if @IncludeRelatedCases = 1
		begin
		INSERT INTO @tmpIDSCompareCase
		SELECT ca.AppId, ca.CaseNumber, ca.Country, ca.SubCase, ca.CaseType
		FROM [tblPatAppRelatedCases] rc WITH (NOLOCK)
		INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON (@AppID = rc.RelatedAppId and rc.AppId = ca.AppId) OR (@AppID = rc.AppId and rc.RelatedAppId = ca.AppId) AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		where ca.AppId not in (select AppID from @tmpIDSCompareCase)
		end
				-- Get all references of the cases we need to compare
				INSERT INTO @tmpIDSCompareRef ( AppID, RelatedCasesId, CaseNumber, Country, SubCase, RelCountries, CaseType, ActiveSwitch, RelPubNo, RelPubDate, RelPatNo, RelIssDate, RelatedDateFiled) 
				SELECT vwWebPatIDSRelatedCasesUnion.AppId, vwWebPatIDSRelatedCasesUnion.RelatedCasesId, Tmp.CaseNumber, Tmp.Country, Tmp.SubCase, vwWebPatIDSRelatedCasesUnion.RelCountries, Tmp.CaseType,
					   vwWebPatIDSRelatedCasesUnion.ActiveSwitch, vwWebPatIDSRelatedCasesUnion.RelPubNo, vwWebPatIDSRelatedCasesUnion.RelPubDate, vwWebPatIDSRelatedCasesUnion.RelPatNo, 
					   vwWebPatIDSRelatedCasesUnion.RelIssDate, vwWebPatIDSRelatedCasesUnion.RelatedDateFiled 
				FROM vwWebPatIDSRelatedCasesUnion WITH (NOLOCK) INNER JOIN @tmpIDSCompareCase Tmp ON vwWebPatIDSRelatedCasesUnion.AppId = Tmp.AppID 
				WHERE (((vwWebPatIDSRelatedCasesUnion.Relationship) = 'Reference Cited')) 
				
			END

		Else If (@MatchMethod = 2)  -- Same Family Number
			BEGIN

				-- Get the Family Number of the Base Case and used it to match other case
				DECLARE @FamilyNumber varchar(25)
				
				Select DISTINCT @FamilyNumber = FamilyNumber 
				FROM tblPatCountryApplication  WITH (NOLOCK)
				INNER JOIN tblPatInvention WITH (NOLOCK) ON tblPatInvention.InvID = tblPatCountryApplication.InvID AND (@ExportControl=0 OR ISNULL(ExportControl,0)=0)
				WHERE AppID = @AppID
				
				-- Append Candidate Case Numbers to holding table 
				INSERT INTO @tmpIDSCompareCase ( AppID, CaseNumber, Country, SubCase, CaseType ) 
				SELECT ca.AppId, ca.CaseNumber, ca.Country, ca.SubCase, ca.CaseType  
				FROM   dbo.tblPatApplicationStatus apps WITH (NOLOCK) INNER JOIN
					   dbo.tblPatInvention i WITH (NOLOCK) INNER JOIN
					   dbo.tblPatCountryApplication ca WITH (NOLOCK) ON i.InvId = ca.InvId AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0) ON 
					   apps.ApplicationStatus = ca.ApplicationStatus INNER JOIN
					   dbo.tblPatCountry c WITH (NOLOCK) ON ca.Country = c.Country LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty1 WITH (NOLOCK) ON i.Attorney1ID = Atty1.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty2 WITH (NOLOCK) ON i.Attorney2ID = Atty2.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty3 WITH (NOLOCK) ON i.Attorney3ID = Atty3.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty4 WITH (NOLOCK) ON i.Attorney4ID = Atty4.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty5 WITH (NOLOCK) ON i.Attorney5ID = Atty5.AttorneyID LEFT OUTER JOIN
					   dbo.tblClient cl WITH (NOLOCK) ON i.ClientID = cl.ClientID LEFT OUTER JOIN
					   dbo.tblPatIDSRelatedCasesInfo ids WITH (NOLOCK) ON ca.AppId = ids.AppId
				WHERE (i.FamilyNumber LIKE @FamilyNumber AND ca.AppId <> @AppID ) AND 
					  (@CaseNumber IS NULL OR ca.CaseNumber LIKE @CaseNumber) AND 
					  (@Client IS NULL OR cl.Client LIKE @Client) AND 
					  (@ClientName IS NULL OR cl.ClientName LIKE @ClientName) AND 
					  (@Attorney IS NULL OR Atty1.Attorney LIKE @Attorney OR Atty2.Attorney LIKE @Attorney OR Atty3.Attorney LIKE @Attorney OR Atty4.Attorney LIKE @Attorney OR Atty5.Attorney LIKE @Attorney) AND 
					  (@AttorneyName IS NULL 
							OR Atty1.AttorneyName LIKE @AttorneyName 
							OR Atty2.AttorneyName LIKE @AttorneyName 
							OR Atty3.AttorneyName LIKE @AttorneyName
							OR Atty4.AttorneyName LIKE @AttorneyName
							OR Atty5.AttorneyName LIKE @AttorneyName) AND
					  (@GroupArtUnit IS NULL OR ids.GroupArtUnit LIKE @GroupArtUnit) AND
					  (@Country IS NULL OR ca.Country LIKE @Country) AND
					  (@CountryName IS NULL OR c.CountryName LIKE @CountryName) AND
					  (@Inventor IS NULL 
							OR EXISTS(SELECT [ia].[AppID] 
										FROM [tblPatInventorApp] [ia] WITH (NOLOCK)
										INNER JOIN [tblPatInventor] [ir] WITH (NOLOCK) ON [ia].[InventorID] = [ir].[InventorID] 
										WHERE [ia].[AppId] = ca.[AppId] AND [ir].[Inventor] LIKE @Inventor )) AND 
					  (@Keyword IS NULL 
							OR EXISTS(SELECT [k].[InvID] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK)
										WHERE [k].[InvId] = i.[InvId] AND [k].[Keyword] LIKE @Keyword ) ) AND 
					(@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + ca.CaseNumber + '|%') AND 
					(@Countries IS NULL OR @Countries LIKE '%|' + ca.Country + '|%') AND
					(@CountryNames IS NULL OR @CountryNames LIKE '%|' + c.CountryName + '|%') AND
					(@Keywords IS NULL 
							OR EXISTS(SELECT [k].[InvID] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK)
										WHERE [k].[InvId] = i.[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') ) AND 
					 (@Attorneys IS NULL OR @Attorneys LIKE '%|' + Atty1.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty2.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty3.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty4.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty5.Attorney + '|%') AND 
					 (@AttorneyNames IS NULL 
							OR @AttorneyNames LIKE '%|' + Atty1.AttorneyName + '|%' 
							OR @AttorneyNames LIKE '%|' + Atty2.AttorneyName + '|%' 
							OR @AttorneyNames LIKE '%|' + Atty3.AttorneyName + '|%'
							OR @AttorneyNames LIKE '%|' + Atty4.AttorneyName + '|%'
							OR @AttorneyNames LIKE '%|' + Atty5.AttorneyName + '|%') AND
					(@Clients IS NULL OR @Clients LIKE '%|' + cl.Client + '|%') AND 
					  (@ClientNames IS NULL OR @ClientNames LIKE '%|' + cl.ClientName + '|%') AND
					  (@Inventors IS NULL 
							OR EXISTS(SELECT [ia].[AppID] 
										FROM [tblPatInventorApp] [ia] WITH (NOLOCK)
										INNER JOIN [tblPatInventor] [ir] WITH (NOLOCK) ON [ia].[InventorID] = [ir].[InventorID] 
										WHERE [ia].[AppId] = ca.[AppId] AND @Inventors LIKE '%|' + [ir].[Inventor] + '|%' )) AND 
					  (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') ) AND
					  (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
					AND (@RespOffice IS NULL OR ca.RespOffice LIKE @RespOffice) 
					AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
					And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))
					   				  			

				-- Append References of the Candidate Case Numbers to holding table
				INSERT INTO @tmpIDSCompareRef ( AppID, RelatedCasesId, CaseNumber, Country, SubCase, RelCountries, CaseType, ActiveSwitch, RelPubNo, RelPubDate, RelPatNo, RelIssDate, RelatedDateFiled) 
				SELECT vwWebPatIDSRelatedCasesUnion.AppId, vwWebPatIDSRelatedCasesUnion.RelatedCasesId, Tmp.CaseNumber, Tmp.Country, Tmp.SubCase, vwWebPatIDSRelatedCasesUnion.RelCountries, Tmp.CaseType,
					   vwWebPatIDSRelatedCasesUnion.ActiveSwitch, vwWebPatIDSRelatedCasesUnion.RelPubNo, vwWebPatIDSRelatedCasesUnion.RelPubDate, vwWebPatIDSRelatedCasesUnion.RelPatNo, 
					   vwWebPatIDSRelatedCasesUnion.RelIssDate, vwWebPatIDSRelatedCasesUnion.RelatedDateFiled 
				FROM vwWebPatIDSRelatedCasesUnion WITH (NOLOCK) INNER JOIN @tmpIDSCompareCase Tmp ON vwWebPatIDSRelatedCasesUnion.AppId = Tmp.AppID 
				WHERE (((vwWebPatIDSRelatedCasesUnion.Relationship) = 'Reference Cited')) 			

				--Adding Related Cases to Compare
		if @IncludeRelatedCases = 1
		begin
		INSERT INTO @tmpIDSCompareCase
		SELECT ca.AppId, ca.CaseNumber, ca.Country, ca.SubCase, ca.CaseType
		FROM [tblPatAppRelatedCases] rc WITH (NOLOCK)
		INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON (@AppID = rc.RelatedAppId and rc.AppId = ca.AppId) OR (@AppID = rc.AppId and rc.RelatedAppId = ca.AppId) AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		where ca.AppId not in (select AppID from @tmpIDSCompareCase)
		end
			END
			
		Else If (@MatchMethod = 3)  -- Using Filter Options
			BEGIN
				-- Get all Cases to compare using the filter specified.
				INSERT INTO @tmpIDSCompareCase ( AppID, CaseNumber, Country, SubCase, CaseType ) 
				SELECT ca.AppId, ca.CaseNumber, ca.Country, ca.SubCase, ca.CaseType 
				FROM   dbo.tblPatApplicationStatus apps WITH (NOLOCK) INNER JOIN
					   dbo.tblPatInvention i WITH (NOLOCK) INNER JOIN
					   dbo.tblPatCountryApplication ca WITH (NOLOCK) ON i.InvId = ca.InvId  AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0) ON 
					   apps.ApplicationStatus = ca.ApplicationStatus INNER JOIN
					   dbo.tblPatCountry c WITH (NOLOCK) ON ca.Country = c.Country LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty1 WITH (NOLOCK) ON i.Attorney1ID = Atty1.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty2 WITH (NOLOCK) ON i.Attorney2ID = Atty2.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty3 WITH (NOLOCK) ON i.Attorney3ID = Atty3.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty4 WITH (NOLOCK) ON i.Attorney4ID = Atty4.AttorneyID LEFT OUTER JOIN
					   dbo.tblAttorney AS Atty5 WITH (NOLOCK) ON i.Attorney5ID = Atty5.AttorneyID LEFT OUTER JOIN
					   dbo.tblClient cl WITH (NOLOCK) ON i.ClientID = cl.ClientID LEFT OUTER JOIN
					   dbo.tblPatIDSRelatedCasesInfo ids  WITH (NOLOCK) ON ca.AppId = ids.AppId
				WHERE  ca.AppId <> @AppID AND 
					  (@CaseNumber IS NULL OR ca.CaseNumber LIKE @CaseNumber) AND 
					  (@Client IS NULL OR cl.Client LIKE @Client) AND 
					  (@ClientName IS NULL OR cl.ClientName LIKE @ClientName) AND 
					  (@Attorney IS NULL OR Atty1.Attorney LIKE @Attorney OR Atty2.Attorney LIKE @Attorney OR Atty3.Attorney LIKE @Attorney OR Atty4.Attorney LIKE @Attorney OR Atty5.Attorney LIKE @Attorney) AND 
					  (@AttorneyName IS NULL 
							OR Atty1.AttorneyName LIKE @AttorneyName 
							OR Atty2.AttorneyName LIKE @AttorneyName 
							OR Atty3.AttorneyName LIKE @AttorneyName
							OR Atty4.AttorneyName LIKE @AttorneyName
							OR Atty5.AttorneyName LIKE @AttorneyName) AND
					  (@GroupArtUnit IS NULL OR ids.GroupArtUnit LIKE @GroupArtUnit) AND
					  (@Country IS NULL OR ca.Country LIKE @Country) AND
					  (@CountryName IS NULL OR c.CountryName LIKE @CountryName) AND
					  (@Inventor IS NULL 
							OR EXISTS(SELECT [ia].[AppID] 
										FROM [tblPatInventorApp] [ia] WITH (NOLOCK)
										INNER JOIN [tblPatInventor] [ir] WITH (NOLOCK) ON [ia].[InventorID] = [ir].[InventorID] 
										WHERE [ia].[AppId] = ca.[AppId] AND [ir].[Inventor] LIKE @Inventor )) AND 
					  (@Keyword IS NULL 
							OR EXISTS(SELECT [k].[InvID] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK)
										WHERE [k].[InvId] = i.[InvId] AND [k].[Keyword] LIKE @Keyword ) ) AND 
					(@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + ca.CaseNumber + '|%') AND 
					(@Countries IS NULL OR @Countries LIKE '%|' + ca.Country + '|%') AND
					(@CountryNames IS NULL OR @CountryNames LIKE '%|' + c.CountryName + '|%') AND
					(@Keywords IS NULL 
							OR EXISTS(SELECT [k].[InvID] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK)
										WHERE [k].[InvId] = i.[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') ) AND 
					 (@Attorneys IS NULL OR @Attorneys LIKE '%|' + Atty1.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty2.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty3.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty4.Attorney + '|%' OR @Attorneys LIKE '%|' + Atty5.Attorney + '|%') AND 
					 (@AttorneyNames IS NULL 
							OR @AttorneyNames LIKE '%|' + Atty1.AttorneyName + '|%' 
							OR @AttorneyNames LIKE '%|' + Atty2.AttorneyName + '|%' 
							OR @AttorneyNames LIKE '%|' + Atty3.AttorneyName + '|%'
							OR @AttorneyNames LIKE '%|' + Atty4.AttorneyName + '|%'
							OR @AttorneyNames LIKE '%|' + Atty5.AttorneyName + '|%') AND
					(@Clients IS NULL OR @Clients LIKE '%|' + cl.Client + '|%') AND 
					  (@ClientNames IS NULL OR @ClientNames LIKE '%|' + cl.ClientName + '|%') AND
					  (@Inventors IS NULL 
							OR EXISTS(SELECT [ia].[AppID] 
										FROM [tblPatInventorApp] [ia] WITH (NOLOCK)
										INNER JOIN [tblPatInventor] [ir] WITH (NOLOCK) ON [ia].[InventorID] = [ir].[InventorID] 
										WHERE [ia].[AppId] = ca.[AppId] AND @Inventors LIKE '%|' + [ir].[Inventor] + '|%' )) AND 
					  (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') ) AND
					  (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
					AND (@RespOffice IS NULL OR ca.RespOffice LIKE @RespOffice) 
					AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
					And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))
			
			--Adding Related Cases to Compare
		if @IncludeRelatedCases = 1
		begin
		INSERT INTO @tmpIDSCompareCase
		SELECT ca.AppId, ca.CaseNumber, ca.Country, ca.SubCase, ca.CaseType
		FROM [tblPatAppRelatedCases] rc WITH (NOLOCK)
		INNER JOIN tblPatCountryApplication ca WITH (NOLOCK) ON (@AppID = rc.RelatedAppId and rc.AppId = ca.AppId) OR (@AppID = rc.AppId and rc.RelatedAppId = ca.AppId) AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		where ca.AppId not in (select AppID from @tmpIDSCompareCase)
		end

				-- Get all references of the cases we need to compare
				INSERT INTO @tmpIDSCompareRef ( AppID, RelatedCasesId, CaseNumber, Country, SubCase, RelCountries, CaseType, ActiveSwitch, RelPubNo, RelPubDate, RelPatNo, RelIssDate, RelatedDateFiled) 
				SELECT vwWebPatIDSRelatedCasesUnion.AppId, vwWebPatIDSRelatedCasesUnion.RelatedCasesId, Tmp.CaseNumber, Tmp.Country, Tmp.SubCase, vwWebPatIDSRelatedCasesUnion.RelCountries, Tmp.CaseType,
					   vwWebPatIDSRelatedCasesUnion.ActiveSwitch, vwWebPatIDSRelatedCasesUnion.RelPubNo, vwWebPatIDSRelatedCasesUnion.RelPubDate, vwWebPatIDSRelatedCasesUnion.RelPatNo, 
					   vwWebPatIDSRelatedCasesUnion.RelIssDate, vwWebPatIDSRelatedCasesUnion.RelatedDateFiled 
				FROM vwWebPatIDSRelatedCasesUnion WITH (NOLOCK) INNER JOIN @tmpIDSCompareCase Tmp ON vwWebPatIDSRelatedCasesUnion.AppId = Tmp.AppID 
				WHERE (((vwWebPatIDSRelatedCasesUnion.Relationship) = 'Reference Cited')) 			

			END

		-- Build Temp Table for Base References
		INSERT INTO @tmpIDSMasterRef ( AppID, RelatedCasesId, CaseType, RelCountries, ActiveSwitch, RelPubNo, RelPubDate, RelPatNo, RelIssDate, RelatedDateFiled )
		SELECT vwWebPatIDSRelatedCasesUnion.AppId, vwWebPatIDSRelatedCasesUnion.RelatedCasesId, tblPatCountryApplication.CaseType, vwWebPatIDSRelatedCasesUnion.RelCountries, vwWebPatIDSRelatedCasesUnion.ActiveSwitch, 
			   vwWebPatIDSRelatedCasesUnion.RelPubNo, vwWebPatIDSRelatedCasesUnion.RelPubDate, vwWebPatIDSRelatedCasesUnion.RelPatNo, 
			   vwWebPatIDSRelatedCasesUnion.RelIssDate , vwWebPatIDSRelatedCasesUnion.RelatedDateFiled 
		FROM tblPatCountryApplication  WITH (NOLOCK)
			 INNER JOIN vwWebPatIDSRelatedCasesUnion WITH (NOLOCK) ON tblPatCountryApplication.AppId = vwWebPatIDSRelatedCasesUnion.AppIdConnect  AND (@ExportControl=0 OR ISNULL(ExportControl,0)=0)
		WHERE (vwWebPatIDSRelatedCasesUnion.Relationship = 'Reference Cited' ) AND (tblPatCountryApplication.AppID = @AppID )
			
		-- Scan all References that match (Base <-->This)
		IF @ShowDiscrepancy = 0 BEGIN
			INSERT INTO @tmpIDSCompareReport ( AppID, RelatedCasesId, CaseNumber, Country, SubCase, CaseType, RelCountries, RelPubNo, RelPubDate, RelPatNo, RelIssDate, 
											   CitedInMaster, CitedInCompare, RelatedDateFiledInMaster, RelatedDateFiledInCompare, ActiveSwitchInMaster, ActiveSwitchInCompare ) 
			SELECT tmpThis.AppID, 0, tmpThis.CaseNumber, tmpThis.Country, tmpThis.SubCase, tmpThis.CaseType, tmpThis.RelCountries, tmpThis.RelPubNo, tmpThis.RelPubDate, 
				   tmpThis.RelPatNo, tmpThis.RelIssDate, 1 AS CitedInMaster, 1 AS CitedInCompare, tmpBase.RelatedDateFiled AS RelatedDateFiledInMaster, 
				   tmpThis.RelatedDateFiled AS RelatedDateFiledInCompare, tmpBase.ActiveSwitch AS ActiveSwitchInMaster, tmpThis.ActiveSwitch AS ActiveSwitchInCompare 
			FROM @tmpIDSMasterRef tmpBase INNER JOIN @tmpIDSCompareRef tmpThis ON tmpBase.RelCountries = tmpThis.RelCountries 
			WHERE (tmpBase.RelPubNo=[tmpThis].[RelPubNo] AND CONVERT(VARCHAR(20),tmpBase.RelPubNo) >'' AND CONVERT(VARCHAR(20),[tmpThis].[RelPubNo]) >'') OR 
				  (tmpBase.RelPatNo=[tmpThis].RelPatNo AND CONVERT(VARCHAR(20),tmpBase.relPatNo) >'' AND CONVERT(VARCHAR(20),[tmpThis].relPatNo) > '')
			      
		END 
		-- Scan all References that don't match (This-->Base)

		INSERT INTO @tmpIDSCompareReport ( AppID, RelatedCasesId, CaseNumber, Country, SubCase, CaseType, RelCountries, RelPubNo, RelPubDate, RelPatNo, RelIssDate, CitedInMaster, CitedInCompare, RelatedDateFiledInMaster, RelatedDateFiledInCompare, ActiveSwitchInMaster, ActiveSwitchInCompare ) 
		SELECT CompRef.AppID, CompRef.RelatedCasesId, CompRef.CaseNumber, CompRef.Country, CompRef.SubCase, CompRef.CaseType, CompRef.RelCountries + '*', 
			   CompRef.RelPubNo, CompRef.RelPubDate, CompRef.relPatNo, CompRef.RelIssDate, 
			   0 as CitedInMaster, 1 AS CitedInCompare, 
			   NULL AS RelatedDateFiledInMaster, CompRef.RelatedDateFiled AS RelatedDateFiledInCompare, 
				0 AS ActiveSwitchInMaster, CompRef.ActiveSwitch AS ActiveSwitchInCompare 
		FROM @tmpIDSCompareRef CompRef LEFT JOIN @tmpIDSMasterRef BaseRef ON (CompRef.RelPatNo = BaseRef.RelPatNo) AND (CompRef.RelPubNo = BaseRef.RelPubNo) AND (CompRef.RelCountries = BaseRef.RelCountries) 
		WHERE (BaseRef.AppID Is Null) ; 
	    
		-- Scan all References that don't match (Base-->This)
		DECLARE @Base_AppID int
		DECLARE @Base_CaseNumber varchar(25)
		DECLARE @Base_Country varchar(5)
		DECLARE @Base_SubCase varchar(8)
		DECLARE @Base_CaseType varchar(4)
		
		DECLARE BaseRef_curs CURSOR
		LOCAL FAST_FORWARD FOR 
		SELECT DISTINCT AppID, CaseNumber, Country, SubCase, CaseType FROM @tmpIDSCompareCase;
		
		OPEN BaseRef_curs 
		FETCH BaseRef_curs INTO @Base_AppID, @Base_CaseNumber, @Base_Country, @Base_SubCase, @Base_CaseType
		
		WHILE (@@fetch_status = 0)
		BEGIN

			INSERT INTO @tmpIDSCompareReport ( AppID, RelatedCasesId, CaseNumber, Country, SubCase, CaseType, RelCountries, RelPubNo, RelPubDate, RelPatNo, RelIssDate, CitedInMaster, CitedInCompare, RelatedDateFiledInMaster, RelatedDateFiledInCompare, ActiveSwitchInMaster, ActiveSwitchInCompare ) 
			SELECT @Base_AppID, BaseRef.RelatedCasesId, @Base_CaseNumber ,@Base_Country, @Base_SubCase, @Base_CaseType, BaseRef.relCountries + '*', 
					BaseRef.RelPubNo, BaseRef.RelPubDate, BaseRef.relPatNo, BaseRef.RelIssDate, 
					1 AS CitedInMaster, 0 AS CitedInCompare, 
					BaseRef.RelatedDateFiled AS RelatedDateFiledInMaster, null AS RelatedDateFiledInCompare, 
					BaseRef.ActiveSwitch AS ActiveSwitchInMaster, 0 AS ActiveSwitchInCompare 
			FROM @tmpIDSMasterRef BaseRef
				 WHERE NOT (((Exists (SELECT 1 FROM @tmpIDSCompareRef CompRef WHERE AppID = @Base_AppID AND CompRef.RelCountries = BaseRef.RelCountries AND 
						   ((BaseRef.RelPubNo = CompRef.RelPubNo AND CONVERT(VARCHAR(20),BaseRef.RelPubNo) >'' AND CONVERT(VARCHAR(20),CompRef.RelPubNo)>'' ) OR 
							(BaseRef.relPatNo = CompRef.relPatNo AND CONVERT(VARCHAR(20),BaseRef.relPatNo) >'' AND CONVERT(VARCHAR(20),CompRef.relPatNo) >'')))))) 
	                      		

			FETCH BaseRef_curs INTO @Base_AppID, @Base_CaseNumber, @Base_Country, @Base_SubCase, @Base_CaseType

		END

		CLOSE BaseRef_curs
		DEALLOCATE BaseRef_curs
	
		SELECT @AppId AS BaseAppId ,@BaseCaseNumber As BaseCaseNumber, @BaseCountry As BaseCountry, @BaseSubCase As BaseSubCase, @BaseCaseType AS BaseCaseType,* FROM @tmpIDSCompareReport 
		ORDER BY COUNTRY, CASETYPE, RelIssDate , RelPatNo , RelPubDate , RelPubNo 
	END
	







GO



/* jack 10162023 end */

/* ronald 10162023*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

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
/* ronald 10162023 end*/

/* ty 20231016 */


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DateVerified'
          AND Object_ID = Object_ID(N'dbo.tblTmkActionDue'))
BEGIN
    ALTER TABLE tblTmkActionDue
	ADD [DateVerified] [datetime2](7) NULL,
	[VerifiedBy] [nvarchar](20) NULL,
	[VerifierId] [nvarchar](450) NULL
END
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DateVerified'
          AND Object_ID = Object_ID(N'dbo.tblGMActionDue'))
BEGIN
    ALTER TABLE tblGMActionDue
	ADD [DateVerified] [datetime2](7) NULL,
	[VerifiedBy] [nvarchar](20) NULL,
	[VerifierId] [nvarchar](450) NULL
END
GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerification]    Script Date: 10/16/2023 10:53:13 AM ******/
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
	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0	
	
	Declare @AttorneyIDs varchar(max)		
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
	End

	If @TargetData = 'docList' begin
		Select @ActCreatedBy = null, @FromActDateCreated = null, @ToActDateCreated = null, @FromDueDate = null, @ToDueDate = null, @Attorney = null, @FilterAtty = null
	End
	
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
		
	Set @SortCol = IsNull(@SortCol, '')
	--If @SortCol = '' Set @SortCol = 'DocName'
	
	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 
	
	Set NoCount ON
	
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
			LEFT JOIN tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID	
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
				AND (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
				AND (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
				AND (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
				AND (@AttorneyIDs is null
					OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
					OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
					OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
					OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
					OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
					OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))						
				And (@Responsible Is Null 
						OR (@Responsible Like '%|' + doc.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(doc.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = doc.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = doc.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				And (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(doc.UserId, '') <> '' Or doc.GroupId > 0)) OR (@HasResponsible = 0 AND ((doc.UserId Is Null Or doc.UserId Like '') And (doc.GroupId Is null Or doc.GroupId = 0))))
				
				And (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))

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

	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null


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
			LEFT JOIN tblAttorney a1  ON tmk.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON tmk.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON tmk.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON tmk.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON tmk.Attorney5ID = a5.AttorneyID	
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
				AND (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
				AND (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
				AND (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)					
				AND (@AttorneyIDs is null
					OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
					OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
					OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
					OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
					OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%')
					OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%'))
				And (@Responsible Is Null 
						OR (@Responsible Like '%|' + doc.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(doc.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = doc.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = doc.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				And (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(doc.UserId, '') <> '' Or doc.GroupId > 0)) OR (@HasResponsible = 0 AND ((doc.UserId Is Null Or doc.UserId Like '') And (doc.GroupId Is null Or doc.GroupId = 0))))
				And (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
				And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))) 
							   
				)
				
	End

	If (@IsGenMatter_On <> 0) 
	Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null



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
			Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
							(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
							Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
				on matatty.MatId=g.MatId
			Left Join tblAttorney a1  ON matatty.Attorney1ID = a1.AttorneyID
			Left Join tblAttorney a2  ON matatty.Attorney2ID = a2.AttorneyID
			Left Join tblAttorney a3  ON matatty.Attorney3ID = a3.AttorneyID
			Left Join tblAttorney a4  ON matatty.Attorney4ID = a4.AttorneyID
			Left Join tblAttorney a5  ON matatty.Attorney5ID = a5.AttorneyID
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
				AND (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
				AND (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
				AND (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
				AND (@AttorneyIDs is null
					OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
					OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
					OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
					OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
					OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
					OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%'))
				And (@Responsible Is Null 
						OR (@Responsible Like '%|' + doc.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(doc.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = doc.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = doc.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				And (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(doc.UserId, '') <> '' Or doc.GroupId > 0)) OR (@HasResponsible = 0 AND ((doc.UserId Is Null Or doc.UserId Like '') And (doc.GroupId Is null Or doc.GroupId = 0))))
				And (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
				And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
				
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

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationSP]    Script Date: 10/16/2023 10:55:21 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER       PROCEDURE [dbo].[procSysDocumentVerificationSP]
	(
		 @SystemTypes varchar(50) = null
		, @DocName nvarchar(max) = null
		, @DocCreatedBy nvarchar(max) = null
		, @FromUploadedDate datetime = null, @ToUploadedDate datetime = null
		, @ActionType nvarchar(max) = null		
		, @Responsible nvarchar(max) = null
		, @HasResponsible bit = 0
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
	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0	
	
	Declare @AttorneyIDs varchar(max)		
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
	End

	If @TargetData = 'docList' begin
		Select @ActCreatedBy = null, @FromActDateCreated = null, @ToActDateCreated = null, @FromDueDate = null, @ToDueDate = null, @Attorney = null, @FilterAtty = null
	End
	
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
		
	Set @SortCol = IsNull(@SortCol, '')
	--If @SortCol = '' Set @SortCol = 'DocName'
	
	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 
	
	Set NoCount ON
	
	Create Table #tmpDV (RowID int IDENTITY, SPFileId int, VerifyId int, [System] nvarchar(1), SortColumnDate datetime, SortColumnText nvarchar(100))
	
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


		Insert Into #tmpDV ([SPFileId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT spf.SPFileId, vef.VerifyId, 'P' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then spf.DateCreated
				When 'FilDate' Then ca.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then spf.[FileName]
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

			FROM tblSharePointFile spf
			LEFT JOIN tblDocVerification vef ON vef.SPFileId = spf.SPFileId
			INNER JOIN tblPatCountryApplication ca on spf.ParentId = ca.AppId 
			INNER JOIN tblPatInvention i on ca.InvId = i.InvId						
			LEFT JOIN tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID	
			LEFT JOIN tblPatActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblPatActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblPatDueDate dd ON act.ActId = dd.ActId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'Patent' AND spf.DocLibraryFolder = 'Application'
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))
				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
				AND (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
				AND (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
				AND (@AttorneyIDs is null
					OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
					OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
					OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
					OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
					OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
					OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))						
				And (@Responsible Is Null 
						OR (@Responsible Like '%|' + spf.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(spf.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = spf.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = spf.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				And (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(spf.UserId, '') <> '' Or spf.GroupId > 0)) OR (@HasResponsible = 0 AND ((spf.UserId Is Null Or spf.UserId Like '') And (spf.GroupId Is null Or spf.GroupId = 0))))
				
				And (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))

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

	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null


		Insert Into #tmpDV ([SPFileId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT spf.SPFileId, vef.VerifyId, 'T' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then spf.DateCreated
				When 'FilDate' Then tmk.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then spf.[FileName]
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

			FROM tblSharePointFile spf			
			LEFT JOIN tblDocVerification vef ON vef.SPFileId = spf.SPFileId	
			INNER JOIN tblTmkTrademark tmk on spf.ParentId = tmk.TmkId 					
			LEFT JOIN tblAttorney a1  ON tmk.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON tmk.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON tmk.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON tmk.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON tmk.Attorney5ID = a5.AttorneyID	
			LEFT JOIN tblTmkActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblTmkActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblTmkDueDate dd ON act.ActId = dd.ActId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'Trademark' AND spf.DocLibraryFolder = 'Trademark'	
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))
				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
				AND (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
				AND (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)					
				AND (@AttorneyIDs is null
					OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
					OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
					OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
					OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
					OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%')
					OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%'))
				And (@Responsible Is Null 
						OR (@Responsible Like '%|' + spf.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(spf.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = spf.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = spf.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				And (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(spf.UserId, '') <> '' Or spf.GroupId > 0)) OR (@HasResponsible = 0 AND ((spf.UserId Is Null Or spf.UserId Like '') And (spf.GroupId Is null Or spf.GroupId = 0))))
				And (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
				And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))) 
							   
				)
				
	End

	If (@IsGenMatter_On <> 0) 
	Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null



		Insert Into #tmpDV ([SPFileId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT spf.SPFileId, vef.VerifyId, 'G' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then spf.DateCreated
				When 'FilDate' Then g.EffectiveOpenDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then spf.[FileName]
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

			FROM tblSharePointFile spf			
			LEFT JOIN tblDocVerification vef ON vef.SPFileId = spf.SPFileId			
			INNER JOIN tblGMMatter g on spf.ParentId = g.MatId 					
			Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
							(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
							Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
				on matatty.MatId=g.MatId
			Left Join tblAttorney a1  ON matatty.Attorney1ID = a1.AttorneyID
			Left Join tblAttorney a2  ON matatty.Attorney2ID = a2.AttorneyID
			Left Join tblAttorney a3  ON matatty.Attorney3ID = a3.AttorneyID
			Left Join tblAttorney a4  ON matatty.Attorney4ID = a4.AttorneyID
			Left Join tblAttorney a5  ON matatty.Attorney5ID = a5.AttorneyID
			LEFT JOIN tblGMActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblGMActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblGMDueDate dd ON act.ActId = dd.ActId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'General Matter' AND spf.DocLibraryFolder = 'General Matter'	
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))
				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
				AND (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
				AND (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
				AND (@AttorneyIDs is null
					OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
					OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
					OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
					OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
					OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
					OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([ad].[ResponsibleID] as varchar) + '|%'))
				And (@Responsible Is Null 
						OR (@Responsible Like '%|' + spf.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(spf.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = spf.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = spf.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				And (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(spf.UserId, '') <> '' Or spf.GroupId > 0)) OR (@HasResponsible = 0 AND ((spf.UserId Is Null Or spf.UserId Like '') And (spf.GroupId Is null Or spf.GroupId = 0))))
				And (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
				And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				And (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
				
	End
	
	--select * from #tmpDV order by VerifyId, [System]

	If @TargetData In ('docList') Begin
		exec procSysDocumentVerificationDocViewSP @SortCol=@SortCol,@SortOrder=@SortOrder
	End

	Else If @TargetData = 'actList' Begin
		exec procSysDocumentVerificationActViewSP @SortCol=@SortCol,@SortOrder=@SortOrder,@UserName=@UserName,@FromDueDate=@FromDueDate,@ToDueDate=@ToDueDate
	End

END
GO


/****** Object:  View [dbo].[_doc_root_gm_act_docverification]    Script Date: 10/16/2023 11:15:26 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER     VIEW [dbo].[_doc_root_gm_act_docverification]
AS
SELECT        'MatId' AS DataKey, gm.MatId AS DataKeyValue, ad.CaseNumber + CASE IsNull(ad.SubCase, '') 
                         WHEN '' THEN '' ELSE '-' + ad.SubCase END + '/' + IsNull(gm.MatterType, '') AS Text,
						 ad.ActId as GroupId
FROM            dbo.tblGMMatter AS gm WITH (NoLock) INNER JOIN
						dbo.tblGMActionDue AS ad WITH (NoLock) ON ad.MatId = gm.MatId
Where Exists(Select 1 From tblDocFolder folder WITH (NoLock) Inner Join tblDocDocument doc WITH (NoLock) On doc.FolderId=folder.FolderId 
Where folder.SystemType='G' and folder.DataKey='MatId' and folder.DataKeyValue=gm.MatId)
GO


/****** Object:  View [dbo].[_doc_root_tmk_act_docverification]    Script Date: 10/16/2023 11:15:30 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   VIEW [dbo].[_doc_root_tmk_act_docverification]
AS
SELECT        'TmkId' AS DataKey, tmk.TmkId AS DataKeyValue, ad.CaseNumber + '/' + ad.Country + CASE IsNull(ad.SubCase, '') 
                         WHEN '' THEN '' ELSE '-' + ad.SubCase END + '/' + tmk.CaseType AS Text,
						 ad.ActId as GroupId
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
                         dbo.tblTmkActionDue AS ad WITH (NoLock) ON ad.TmkId = tmk.TmkId
Where Exists(Select 1 From tblDocFolder folder WITH (NoLock) Inner Join tblDocDocument doc WITH (NoLock) On doc.FolderId=folder.FolderId 
Where folder.SystemType='T' and folder.DataKey='TmkId' and folder.DataKeyValue=tmk.TmkId)
GO



IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE SystemType = 'T' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Asg')
BEGIN
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('T', 'QE', 'Doc-Responsible-Asg', 'Document Responsible', 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('T', 'QE', 'Doc-Responsible-Reas', 'Reassigned Document Responsible', 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
END
GO

IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE SystemType = 'G' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Asg')
BEGIN
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('G', 'QE', 'Doc-Responsible-Asg', 'Document Responsible', 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('G', 'QE', 'Doc-Responsible-Reas', 'Reassigned Document Responsible', 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
END
GO


/****** Object:  View [dbo].[vwQE_GM_GMMatterDocResponsible]    Script Date: 10/16/2023 11:35:00 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER      View [dbo].[vwQE_GM_GMMatterDocResponsible]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as MatId, doc.DocId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON folder.DataKeyValue = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON doc.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON doc.GroupId = grp.Id
             Where folder.SystemType='G' and folder.DataKey='MatId'   
GO


/****** Object:  View [dbo].[vwQE_GM_GMMatterDocResponsibleReassigned]    Script Date: 10/16/2023 11:35:00 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER      View [dbo].[vwQE_GM_GMMatterDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as MatId, doc.DocId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON folder.DataKeyValue = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 
					cross apply
					 ( Select DataKeyValue as UpdatedDocId, ddLog.DocId,ddLog.GroupId,ddLog.UserId,ddLog.CreatedBy
						From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
							  With(DocId int '$.DocId',							  
							  GroupId int '$.GroupId',
							  UserId nvarchar(450) '$.UserId',
							  CreatedBy nvarchar(20) '$.CreatedBy'
							  ) as ddlog
					 Where IsNull(SystemType,'')='' and DataKey='DocId' 
					 )
					 AS dd
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON dd.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON dd.GroupId = grp.Id
             Where folder.SystemType='G' and folder.DataKey='MatId' and doc.DocId=dd.DocId  
GO




/****** Object:  View [dbo].[vwQE_Tmk_TrademarkDocResponsible]    Script Date: 10/16/2023 11:40:03 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER    View [dbo].[vwQE_Tmk_TrademarkDocResponsible]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as TmkId, doc.DocId, tmk.CaseNumber, tmk.Country, ctry.CountryName, tmk.SubCase, tmk.CaseType, 
                      tmk.TrademarkStatus, tmk.TrademarkStatusDate, tmk.TrademarkName,
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, tmk.AgentRef, tmk.AppNumber, tmk.FilDate, 
                      tmk.PubNumber, tmk.PubDate, tmk.RegNumber, tmk.RegDate,
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblTmkTrademark AS tmk WITH (NOLOCK) ON tmk.TmkId = folder.DataKeyValue INNER JOIN
                      dbo.tblTmkCountry AS ctry ON tmk.Country = ctry.Country LEFT OUTER JOIN
                      dbo.tblAgent ON tmk.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
					  (Select TmkId, [Owner], OwnerName From
			               (Select TmkId, OwnerId, Row_Number() Over (Partition By TmkId Order By OrderOfEntry) as TopMost From tblTmkOwner  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.TmkId=tmk.TmkId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON tmk.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID 
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON doc.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON doc.GroupId = grp.Id
             Where folder.SystemType='T' and folder.DataKey='TmkId'   
GO


/****** Object:  View [dbo].[vwQE_Tmk_TrademarkDocResponsibleReassigned]    Script Date: 10/16/2023 11:40:03 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER    View [dbo].[vwQE_Tmk_TrademarkDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as TmkId, doc.DocId, tmk.CaseNumber, tmk.Country, ctry.CountryName, tmk.SubCase, tmk.CaseType, 
                      tmk.TrademarkStatus, tmk.TrademarkStatusDate, tmk.TrademarkName,
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, tmk.AgentRef, tmk.AppNumber, tmk.FilDate, 
                      tmk.PubNumber, tmk.PubDate, tmk.RegNumber, tmk.RegDate,
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblTmkTrademark AS tmk WITH (NOLOCK) ON tmk.TmkId = folder.DataKeyValue INNER JOIN
                      dbo.tblTmkCountry AS ctry ON tmk.Country = ctry.Country LEFT OUTER JOIN
                      dbo.tblAgent ON tmk.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
					  (Select TmkId, [Owner], OwnerName From
			               (Select TmkId, OwnerId, Row_Number() Over (Partition By TmkId Order By OrderOfEntry) as TopMost From tblTmkOwner  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.TmkId=tmk.TmkId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON tmk.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID 
					cross apply
					 ( Select DataKeyValue as UpdatedDocId, ddLog.DocId,ddLog.GroupId,ddLog.UserId,ddLog.CreatedBy
						From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
							  With(DocId int '$.DocId',							  
							  GroupId int '$.GroupId',
							  UserId nvarchar(450) '$.UserId',
							  CreatedBy nvarchar(20) '$.CreatedBy'
							  ) as ddlog
					 Where IsNull(SystemType,'')='' and DataKey='DocId' 
					 )
					 AS dd
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON dd.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON dd.GroupId = grp.Id
             Where folder.SystemType='T' and folder.DataKey='TmkId' and doc.DocId=dd.DocId     
GO


/****** Object:  View [dbo].[vwQE_GM_GMMatterSPDocResponsible]    Script Date: 10/16/2023 11:35:00 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER      View [dbo].[vwQE_GM_GMMatterSPDocResponsible]
AS
SELECT     TOP (100) PERCENT doc.ParentId as MatId, doc.DriveItemId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblSharePointFile doc WITH (NOLOCK) 
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON doc.ParentId = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON doc.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON doc.GroupId = grp.Id
             Where doc.DocLibrary='General Matter' and doc.DocLibraryFolder='General Matter'    
GO


/****** Object:  View [dbo].[vwQE_GM_GMMatterSPDocResponsibleReassigned]    Script Date: 10/16/2023 11:35:00 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER      View [dbo].[vwQE_GM_GMMatterSPDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT doc.ParentId as MatId, doc.DriveItemId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblSharePointFile doc WITH (NOLOCK) 
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON doc.ParentId = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 
					cross apply
					 ( Select DataKeyValue as UpdatedDocId, ddLog.SPFileId,ddLog.GroupId,ddLog.UserId,ddLog.CreatedBy
						From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
							  With(SPFileId int '$.SPFileId',							  
							  GroupId int '$.GroupId',
							  UserId nvarchar(450) '$.UserId',
							  CreatedBy nvarchar(20) '$.CreatedBy'
							  ) as ddlog
					 Where IsNull(SystemType,'')='' and DataKey='SPFileId' 
					 )
					 AS dd
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON dd.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON dd.GroupId = grp.Id
             Where doc.DocLibrary='General Matter' and doc.DocLibraryFolder='General Matter' and doc.SPFileId=dd.SPFileId
GO




/****** Object:  View [dbo].[vwQE_Tmk_TrademarkSPDocResponsible]    Script Date: 10/16/2023 11:40:03 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER    View [dbo].[vwQE_Tmk_TrademarkSPDocResponsible]
AS
SELECT     TOP (100) PERCENT doc.ParentId as TmkId, doc.DriveItemId, tmk.CaseNumber, tmk.Country, ctry.CountryName, tmk.SubCase, tmk.CaseType, 
                      tmk.TrademarkStatus, tmk.TrademarkStatusDate, tmk.TrademarkName,
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, tmk.AgentRef, tmk.AppNumber, tmk.FilDate, 
                      tmk.PubNumber, tmk.PubDate, tmk.RegNumber, tmk.RegDate,
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblSharePointFile doc WITH (NOLOCK)
			 INNER JOIN
                      dbo.tblTmkTrademark AS tmk WITH (NOLOCK) ON tmk.TmkId = doc.ParentId INNER JOIN
                      dbo.tblTmkCountry AS ctry ON tmk.Country = ctry.Country LEFT OUTER JOIN
                      dbo.tblAgent ON tmk.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
					  (Select TmkId, [Owner], OwnerName From
			               (Select TmkId, OwnerId, Row_Number() Over (Partition By TmkId Order By OrderOfEntry) as TopMost From tblTmkOwner  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.TmkId=tmk.TmkId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON tmk.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID 
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON doc.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON doc.GroupId = grp.Id
             Where doc.DocLibrary='Trademark' and doc.DocLibraryFolder='Trademark'
GO


/****** Object:  View [dbo].[vwQE_Tmk_TrademarkSPDocResponsibleReassigned]    Script Date: 10/16/2023 11:40:03 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER    View [dbo].[vwQE_Tmk_TrademarkSPDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT doc.ParentId as TmkId, doc.DriveItemId, tmk.CaseNumber, tmk.Country, ctry.CountryName, tmk.SubCase, tmk.CaseType, 
                      tmk.TrademarkStatus, tmk.TrademarkStatusDate, tmk.TrademarkName,
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, tmk.AgentRef, tmk.AppNumber, tmk.FilDate, 
                      tmk.PubNumber, tmk.PubDate, tmk.RegNumber, tmk.RegDate,
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblSharePointFile doc WITH (NOLOCK)
			 INNER JOIN
                      dbo.tblTmkTrademark AS tmk WITH (NOLOCK) ON tmk.TmkId = doc.ParentId INNER JOIN
                      dbo.tblTmkCountry AS ctry ON tmk.Country = ctry.Country LEFT OUTER JOIN
                      dbo.tblAgent ON tmk.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
					  (Select TmkId, [Owner], OwnerName From
			               (Select TmkId, OwnerId, Row_Number() Over (Partition By TmkId Order By OrderOfEntry) as TopMost From tblTmkOwner  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.TmkId=tmk.TmkId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON tmk.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID 
					cross apply
					 ( Select DataKeyValue as UpdatedDocId, ddLog.SPFileId,ddLog.GroupId,ddLog.UserId,ddLog.CreatedBy
						From tblDeleteLog d WITH (NOLOCK) cross apply openjson(d.record)
							  With(SPFileId int '$.SPFileId',							  
							  GroupId int '$.GroupId',
							  UserId nvarchar(450) '$.UserId',
							  CreatedBy nvarchar(20) '$.CreatedBy'
							  ) as ddlog
					 Where IsNull(SystemType,'')='' and DataKey='SPFileId' 
					 )
					 AS dd
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON dd.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON dd.GroupId = grp.Id
             Where doc.DocLibrary='Trademark' and doc.DocLibraryFolder='Trademark' and doc.SPFileId=dd.SPFileId
GO


IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE SystemType = 'G' AND ViewName = 'vwQE_GM_GMMatterDocResponsible')
BEGIN
	INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('G', 'Document Responsible', 'vwQE_GM_GMMatterDocResponsible', 'vwGMMatterImage', 'DocId', 'DocName', 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())	
END
GO

IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE SystemType = 'T' AND ViewName = 'vwQE_Tmk_TrademarkDocResponsible')
BEGIN
	INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('T', 'Document Responsible', 'vwQE_Tmk_TrademarkDocResponsible', 'vwTmkImage', 'DocId', 'DocName', 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())	
END
GO


IF NOT EXISTS (SELECT 1 FROM tblQEMain AS main 
				INNER JOIN tblSysScreen AS sc ON main.ScreenId = sc.ScreenId
				WHERE main.TemplateName LIKE 'Document Responsible Assigned' AND sc.SystemType = 'T')
BEGIN
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'T' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Asg'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'T' AND DataSourceName = 'Document Responsible'),
		'Document Responsible Assigned', 
		null, null, 0, 1, 1, 
		'Document Verification: {{DocName}}', 
		'&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;Case Number: {{CaseNumber}}&lt;/p&gt;&lt;p&gt;Country: {{Country}}&lt;/p&gt;&lt;p&gt;Sub Case: {{SubCase}}&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;div style="line-height:10.8px;margin-top:10pt;margin-bottom:0pt;margin-left:0.25in;text-indent:-0.25in;direction:ltr;unicode-bidi:embed;word-break:normal;"&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Document&amp;nbsp;&lt;strong&gt;{{DocName}}&lt;/strong&gt;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;has been assigned by {{AssignedBy}}&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;to you on {{DateToday}}&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;.&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Please check the system for more details.&lt;/span&gt;&lt;/p&gt;&lt;/div&gt;',
		null, null, 0, null, 0, null, 'English', null, null, null,
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM tblQEMain AS main 
				INNER JOIN tblSysScreen AS sc ON main.ScreenId = sc.ScreenId 
				WHERE TemplateName LIKE 'Document Responsible Reassigned' AND sc.SystemType = 'T')
BEGIN
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'T' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Reas'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'T' AND DataSourceName = 'Document Responsible'),
		'Document Responsible Reassigned', 
		null, null, 0, 1, 1, 
		'Document Verification Reassigned: {{DocName}}', 
		'&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;Case Number: {{CaseNumber}}&lt;/p&gt;&lt;p&gt;Country: {{Country}}&lt;/p&gt;&lt;p&gt;Sub Case: {{SubCase}}&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;div style="line-height:10.8px;margin-top:10pt;margin-bottom:0pt;margin-left:0.25in;text-indent:-0.25in;direction:ltr;unicode-bidi:embed;word-break:normal;"&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Document&amp;nbsp;&lt;strong&gt;{{DocName}}&lt;/strong&gt;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&lt;/span&gt;&lt;span style="text-indent:-24px;font-size:11pt;font-family:Calibri;"&gt;which was assigned to you&amp;nbsp;&lt;/span&gt;&lt;span style="text-indent:-24px;font-size:11pt;font-family:Calibri;"&gt;has been reassigned to someone else.&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Please check the system for more details.&lt;/span&gt;&lt;/p&gt;&lt;/div&gt;',
		null, null, 0, null, 0, null, 'English', null, null, null,
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO


IF NOT EXISTS (SELECT 1 FROM tblQEMain AS main 
				INNER JOIN tblSysScreen AS sc ON main.ScreenId = sc.ScreenId
				WHERE main.TemplateName LIKE 'Document Responsible Assigned' AND sc.SystemType = 'G')
BEGIN
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'G' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Asg'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'G' AND DataSourceName = 'Document Responsible'),
		'Document Responsible Assigned', 
		null, null, 0, 1, 1, 
		'Document Verification: {{DocName}}', 
		'&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;Case Number: {{CaseNumber}}&lt;/p&gt;&lt;p&gt;Sub Case: {{SubCase}}&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;div style="line-height:10.8px;margin-top:10pt;margin-bottom:0pt;margin-left:0.25in;text-indent:-0.25in;direction:ltr;unicode-bidi:embed;word-break:normal;"&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Document&amp;nbsp;&lt;strong&gt;{{DocName}}&lt;/strong&gt;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;has been assigned by {{AssignedBy}}&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;to you on {{DateToday}}&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;.&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Please check the system for more details.&lt;/span&gt;&lt;/p&gt;&lt;/div&gt;',
		null, null, 0, null, 0, null, 'English', null, null, null,
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM tblQEMain AS main 
				INNER JOIN tblSysScreen AS sc ON main.ScreenId = sc.ScreenId 
				WHERE TemplateName LIKE 'Document Responsible Reassigned' AND sc.SystemType = 'G')
BEGIN
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'G' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Reas'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'G' AND DataSourceName = 'Document Responsible'),
		'Document Responsible Reassigned', 
		null, null, 0, 1, 1, 
		'Document Verification Reassigned: {{DocName}}', 
		'&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;Case Number: {{CaseNumber}}&lt;/p&gt;&lt;p&gt;Sub Case: {{SubCase}}&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;div style="line-height:10.8px;margin-top:10pt;margin-bottom:0pt;margin-left:0.25in;text-indent:-0.25in;direction:ltr;unicode-bidi:embed;word-break:normal;"&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Document&amp;nbsp;&lt;strong&gt;{{DocName}}&lt;/strong&gt;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&lt;/span&gt;&lt;span style="text-indent:-24px;font-size:11pt;font-family:Calibri;"&gt;which was assigned to you&amp;nbsp;&lt;/span&gt;&lt;span style="text-indent:-24px;font-size:11pt;font-family:Calibri;"&gt;has been reassigned to someone else.&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Please check the system for more details.&lt;/span&gt;&lt;/p&gt;&lt;/div&gt;',
		null, null, 0, null, 0, null, 'English', null, null, null,
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO


DECLARE @assignedQESetupId int = 0
DECLARE @reassignedQESetupId int = 0

SELECT @assignedQESetupId = qe.QESetupId 
FROM tblQEMain qe
INNER JOIN tblSysScreen s ON qe.ScreenId = s.ScreenId
INNER JOIN tblQEDataSource d ON qe.DataSourceID = d.DataSourceID
WHERE s.SystemType = 'T' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Doc-Responsible-Asg' 
AND d.SystemType = 'T' AND d.DataSourceName = 'Document Responsible' 
AND qe.TemplateName = 'Document Responsible Assigned'

SELECT @reassignedQESetupId = qe.QESetupId 
FROM tblQEMain qe
INNER JOIN tblSysScreen s ON qe.ScreenId = s.ScreenId
INNER JOIN tblQEDataSource d ON qe.DataSourceID = d.DataSourceID
WHERE s.SystemType = 'T' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Doc-Responsible-Reas' 
AND d.SystemType = 'T' AND d.DataSourceName = 'Document Responsible' 
AND qe.TemplateName = 'Document Responsible Reassigned'

IF NOT EXISTS (SELECT 1 FROM tblTmkWorkflow WHERE Workflow = 'Document Responsible' AND TriggerTypeId = 14) 
BEGIN
	INSERT INTO tblTmkWorkflow (Workflow, [Description], [ActiveSwitch], [TriggerTypeId], [TriggerValueId], [TriggerValueName], ClientFilter, ScreenId, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CPIWorkflow, AttorneyFilter, CountryFilter, CaseTypeFilter, RespOfficeFilter)
	VALUES ('Document Responsible', 'Document Responsible Assigned', 1, 14, 0, null, '', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 1, null, null, null, null)
		
	INSERT INTO tblTmkWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT WrkId FROM tblTmkWorkflow WHERE Workflow = 'Document Responsible' AND TriggerTypeId = 14),
		0, @assignedQESetupId, 1, 1, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())

END
IF NOT EXISTS (SELECT 1 FROM tblTmkWorkflow WHERE Workflow = 'Document Responsible Reassigned' AND TriggerTypeId = 15) 
BEGIN
	INSERT INTO tblTmkWorkflow (Workflow, [Description], [ActiveSwitch], [TriggerTypeId], [TriggerValueId], [TriggerValueName], ClientFilter, ScreenId, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CPIWorkflow, AttorneyFilter, CountryFilter, CaseTypeFilter, RespOfficeFilter)
	VALUES ('Document Responsible Reassigned', 'Document Responsible Reassigned', 1, 15, 0, null, '', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 1, null, null, null, null)

	INSERT INTO tblTmkWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT WrkId FROM tblTmkWorkflow WHERE Workflow = 'Document Responsible Reassigned' AND TriggerTypeId = 15),
		0, @reassignedQESetupId, 1, 1, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())

END

GO



IF NOT EXISTS (SELECT 1 FROM tblCPiMenuPages WHERE Controller = 'DocumentVerification' AND [Action] = 'Trademark')
BEGIN
	INSERT INTO tblCPiMenuPages ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES ('Document Verification', 'DocumentVerification', 'Trademark', '{"area":"Shared"}', 'CanAccessTrademarkDocumentVerification')

	INSERT INTO tblCPiMenuItems([ParentId], [Title], [PageId], [Url], [SortOrder], [IsEnabled], [Policy], [OpenInNewWindow], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES ((SELECT Id FROM tblCPiMenuItems WHERE ParentId = 'Trademark' AND Title = 'Documents'), 'Document Verification', (SELECT Id FROM tblCPiMenuPages WHERE Controller = 'DocumentVerification' AND [Action] = 'Trademark'), null, 0, 1, 'CanAccessTrademarkDocumentVerification', null, null, null, GETDATE(), GETDATE())
END
GO
/* ty 20231016 */

/* ty 20231017 */


DECLARE @assignedQESetupId int = 0
DECLARE @reassignedQESetupId int = 0

SELECT @assignedQESetupId = qe.QESetupId 
FROM tblQEMain qe
INNER JOIN tblSysScreen s ON qe.ScreenId = s.ScreenId
INNER JOIN tblQEDataSource d ON qe.DataSourceID = d.DataSourceID
WHERE s.SystemType = 'G' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Doc-Responsible-Asg' 
AND d.SystemType = 'G' AND d.DataSourceName = 'Document Responsible' 
AND qe.TemplateName = 'Document Responsible Assigned'

SELECT @reassignedQESetupId = qe.QESetupId 
FROM tblQEMain qe
INNER JOIN tblSysScreen s ON qe.ScreenId = s.ScreenId
INNER JOIN tblQEDataSource d ON qe.DataSourceID = d.DataSourceID
WHERE s.SystemType = 'G' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Doc-Responsible-Reas' 
AND d.SystemType = 'G' AND d.DataSourceName = 'Document Responsible' 
AND qe.TemplateName = 'Document Responsible Reassigned'

IF NOT EXISTS (SELECT 1 FROM tblGMWorkflow WHERE Workflow = 'Document Responsible' AND TriggerTypeId = 13) 
BEGIN
	INSERT INTO tblGMWorkflow (Workflow, [Description], [ActiveSwitch], [TriggerTypeId], [TriggerValueId], [TriggerValueName], ClientFilter, ScreenId, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CPIWorkflow, AttorneyFilter, MatterTypeFilter, RespOfficeFilter)
	VALUES ('Document Responsible', 'Document Responsible Assigned', 1, 13, 0, null, '', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 1, null, null, null)
		
	INSERT INTO tblGMWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT WrkId FROM tblGMWorkflow WHERE Workflow = 'Document Responsible' AND TriggerTypeId = 13),
		0, @assignedQESetupId, 1, 1, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())

END
IF NOT EXISTS (SELECT 1 FROM tblGMWorkflow WHERE Workflow = 'Document Responsible Reassigned' AND TriggerTypeId = 14) 
BEGIN
	INSERT INTO tblGMWorkflow (Workflow, [Description], [ActiveSwitch], [TriggerTypeId], [TriggerValueId], [TriggerValueName], ClientFilter, ScreenId, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CPIWorkflow, AttorneyFilter, MatterTypeFilter, RespOfficeFilter)
	VALUES ('Document Responsible Reassigned', 'Document Responsible Reassigned', 1, 14, 0, null, '', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 1, null, null, null)

	INSERT INTO tblGMWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT WrkId FROM tblGMWorkflow WHERE Workflow = 'Document Responsible Reassigned' AND TriggerTypeId = 14),
		0, @reassignedQESetupId, 1, 1, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())

END

GO


IF NOT EXISTS (SELECT 1 FROM tblCPiMenuPages WHERE Controller = 'DocumentVerification' AND [Action] = 'GeneralMatter')
BEGIN
	INSERT INTO tblCPiMenuPages ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES ('Document Verification', 'DocumentVerification', 'GeneralMatter', '{"area":"Shared"}', 'CanAccessGeneralMatterDocumentVerification')

	INSERT INTO tblCPiMenuItems([ParentId], [Title], [PageId], [Url], [SortOrder], [IsEnabled], [Policy], [OpenInNewWindow], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES ((SELECT Id FROM tblCPiMenuItems WHERE ParentId = 'GeneralMatter' AND Title = 'Documents'), 'Document Verification', (SELECT Id FROM tblCPiMenuPages WHERE Controller = 'DocumentVerification' AND [Action] = 'GeneralMatter'), null, 0, 1, 'CanAccessGeneralMatterDocumentVerification', null, null, null, GETDATE(), GETDATE())
END
GO


UPDATE tblPubOptions
SET OptionValue = 'yes'
WHERE OptionSubKey = 'IsDocumentVerificationOn'
GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationSP]    Script Date: 10/17/2023 11:23:19 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER       PROCEDURE [dbo].[procSysDocumentVerificationSP]
	(
		 @SystemTypes varchar(50) = null
		, @DocName nvarchar(max) = null
		, @DocCreatedBy nvarchar(max) = null
		, @FromUploadedDate datetime = null, @ToUploadedDate datetime = null
		, @ActionType nvarchar(max) = null		
		, @Responsible nvarchar(max) = null
		, @HasResponsible bit = 0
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
	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0	
	
	Declare @AttorneyIDs varchar(max)		
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
	End

	If @TargetData = 'docList' begin
		Select @ActCreatedBy = null, @FromActDateCreated = null, @ToActDateCreated = null, @FromDueDate = null, @ToDueDate = null, @Attorney = null, @FilterAtty = null
	End
	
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
		
	Set @SortCol = IsNull(@SortCol, '')
	--If @SortCol = '' Set @SortCol = 'DocName'
	
	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 
	
	Set NoCount ON
	
	Create Table #tmpDV (RowID int IDENTITY, SPFileId int, VerifyId int, [System] nvarchar(1), SortColumnDate datetime, SortColumnText nvarchar(100))
	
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


		Insert Into #tmpDV ([SPFileId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT spf.SPFileId, vef.VerifyId, 'P' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then spf.DateCreated
				When 'FilDate' Then ca.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then spf.[FileName]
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

			FROM tblSharePointFile spf
			LEFT JOIN tblDocVerification vef ON vef.SPFileId = spf.SPFileId
			INNER JOIN tblPatCountryApplication ca on spf.ParentId = ca.AppId 
			INNER JOIN tblPatInvention i on ca.InvId = i.InvId						
			LEFT JOIN tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID	
			LEFT JOIN tblPatActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblPatActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblPatDueDate dd ON act.ActId = dd.ActId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'Patent' AND spf.DocLibraryFolder = 'Application'
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + spf.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(spf.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = spf.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = spf.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(spf.UserId, '') <> '' Or spf.GroupId > 0)) OR (@HasResponsible = 0 AND ((spf.UserId Is Null Or spf.UserId Like '') And (spf.GroupId Is null Or spf.GroupId = 0))))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
							OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
							OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
							OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
							OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
							OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))		
					))

				AND (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId)))
				)

	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null


		Insert Into #tmpDV ([SPFileId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT spf.SPFileId, vef.VerifyId, 'T' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then spf.DateCreated
				When 'FilDate' Then tmk.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then spf.[FileName]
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

			FROM tblSharePointFile spf			
			LEFT JOIN tblDocVerification vef ON vef.SPFileId = spf.SPFileId	
			INNER JOIN tblTmkTrademark tmk on spf.ParentId = tmk.TmkId 					
			LEFT JOIN tblAttorney a1  ON tmk.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON tmk.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON tmk.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON tmk.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON tmk.Attorney5ID = a5.AttorneyID	
			LEFT JOIN tblTmkActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblTmkActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblTmkDueDate dd ON act.ActId = dd.ActId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'Trademark' AND spf.DocLibraryFolder = 'Trademark'	
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + spf.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(spf.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = spf.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = spf.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(spf.UserId, '') <> '' Or spf.GroupId > 0)) OR (@HasResponsible = 0 AND ((spf.UserId Is Null Or spf.UserId Like '') And (spf.GroupId Is null Or spf.GroupId = 0))))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)					
						and (@AttorneyIDs is null
							OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
							OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
							OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
							OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
							OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%')
							OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))
				
				AND (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))) 
							   
				)
				
	End

	If (@IsGenMatter_On <> 0) 
	Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null



		Insert Into #tmpDV ([SPFileId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT spf.SPFileId, vef.VerifyId, 'G' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then spf.DateCreated
				When 'FilDate' Then g.EffectiveOpenDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then spf.[FileName]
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

			FROM tblSharePointFile spf			
			LEFT JOIN tblDocVerification vef ON vef.SPFileId = spf.SPFileId			
			INNER JOIN tblGMMatter g on spf.ParentId = g.MatId 					
			Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
							(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
							Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
				on matatty.MatId=g.MatId
			Left Join tblAttorney a1  ON matatty.Attorney1ID = a1.AttorneyID
			Left Join tblAttorney a2  ON matatty.Attorney2ID = a2.AttorneyID
			Left Join tblAttorney a3  ON matatty.Attorney3ID = a3.AttorneyID
			Left Join tblAttorney a4  ON matatty.Attorney4ID = a4.AttorneyID
			Left Join tblAttorney a5  ON matatty.Attorney5ID = a5.AttorneyID
			LEFT JOIN tblGMActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblGMActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblGMDueDate dd ON act.ActId = dd.ActId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'General Matter' AND spf.DocLibraryFolder = 'General Matter'	
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + spf.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(spf.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = spf.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = spf.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(spf.UserId, '') <> '' Or spf.GroupId > 0)) OR (@HasResponsible = 0 AND ((spf.UserId Is Null Or spf.UserId Like '') And (spf.GroupId Is null Or spf.GroupId = 0))))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							OR (@AttorneyFilter1 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
							OR (@AttorneyFilter2 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
							OR (@AttorneyFilter3 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
							OR (@AttorneyFilter4 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
							OR (@AttorneyFilter5 <> 0 AND @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
							OR (@AttorneyFilterR <> 0 AND @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))
				
				AND (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
				
	End
	
	--select * from #tmpDV order by VerifyId, [System]

	If @TargetData = 'docList' Begin
		exec procSysDocumentVerificationDocViewSP @SortCol=@SortCol,@SortOrder=@SortOrder
	End

	Else If @TargetData = 'actList' Begin
		exec procSysDocumentVerificationActViewSP @SortCol=@SortCol,@SortOrder=@SortOrder,@UserName=@UserName,@FromDueDate=@FromDueDate,@ToDueDate=@ToDueDate
	End

END

GO


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerification]    Script Date: 10/17/2023 11:38:55 AM ******/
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
	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0	
	
	Declare @AttorneyIDs varchar(max)		
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
	End

	If @TargetData = 'docList' begin
		Select @ActCreatedBy = null, @FromActDateCreated = null, @ToActDateCreated = null, @FromDueDate = null, @ToDueDate = null, @Attorney = null, @FilterAtty = null
	End
	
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
		
	Set @SortCol = IsNull(@SortCol, '')
	--If @SortCol = '' Set @SortCol = 'DocName'
	
	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 
	
	Set NoCount ON
	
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
			LEFT JOIN tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID	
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
						OR (@Responsible Like '%|' + doc.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(doc.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = doc.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = doc.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(doc.UserId, '') <> '' Or doc.GroupId > 0)) OR (@HasResponsible = 0 AND ((doc.UserId Is Null Or doc.UserId Like '') And (doc.GroupId Is null Or doc.GroupId = 0))))
				
				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
							or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
							or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
							or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
							or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))	
					))

				AND (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId)))
				)

	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null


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
			LEFT JOIN tblAttorney a1  ON tmk.Attorney1ID = a1.AttorneyID
			LEFT JOIN tblAttorney a2  ON tmk.Attorney2ID = a2.AttorneyID
			LEFT JOIN tblAttorney a3  ON tmk.Attorney3ID = a3.AttorneyID
			LEFT JOIN tblAttorney a4  ON tmk.Attorney4ID = a4.AttorneyID
			LEFT JOIN tblAttorney a5  ON tmk.Attorney5ID = a5.AttorneyID	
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
						OR (@Responsible Like '%|' + doc.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(doc.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = doc.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = doc.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(doc.UserId, '') <> '' Or doc.GroupId > 0)) OR (@HasResponsible = 0 AND ((doc.UserId Is Null Or doc.UserId Like '') And (doc.GroupId Is null Or doc.GroupId = 0))))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)					
						and (@AttorneyIDs is null
							or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
							or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
							or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
							or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
							or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))

				AND (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))) 
							   
				)
				
	End

	If (@IsGenMatter_On <> 0) 
	Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null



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
			Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
							(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
							Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
				on matatty.MatId=g.MatId
			Left Join tblAttorney a1  ON matatty.Attorney1ID = a1.AttorneyID
			Left Join tblAttorney a2  ON matatty.Attorney2ID = a2.AttorneyID
			Left Join tblAttorney a3  ON matatty.Attorney3ID = a3.AttorneyID
			Left Join tblAttorney a4  ON matatty.Attorney4ID = a4.AttorneyID
			Left Join tblAttorney a5  ON matatty.Attorney5ID = a5.AttorneyID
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
						OR (@Responsible Like '%|' + doc.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(doc.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = doc.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = doc.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(doc.UserId, '') <> '' Or doc.GroupId > 0)) OR (@HasResponsible = 0 AND ((doc.UserId Is Null Or doc.UserId Like '') And (doc.GroupId Is null Or doc.GroupId = 0))))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
							or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
							or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
							or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
							or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))
						
				AND (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
				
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
/* ty 20231017 */

/* jay 10/17/2023 begin */
--Update notification setup menu
DECLARE @lastUpdate datetime = GETDATE()
DECLARE @userName varchar(20) = 'admin'
DECLARE @parentId varchar(450)
DECLARE @name varchar(450) = 'Notification Setup'
DECLARE @policy varchar(450) = 'FullModifyShared'
DECLARE @controller varchar(450) = 'EmailSetup' 
DECLARE @area varchar(450) = 'Shared'
DECLARE @pageId int
DECLARE @IsEnabled bit = 1
DECLARE @menuItemId int


--Admin menu page
SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Action] = 'Admin'
IF @pageId Is Null
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, 'Admin', '{"area":"' + @area + '"}', @policy)

	SELECT @pageId = @@IDENTITY

	--Admin -> Manage
	SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]='Admin' AND [Title]='Manage'
	UPDATE tblCPiMenuItems 
	SET [PageId]=@pageId, [Title]='Notification Setup'
	WHERE [ParentId] = @parentId AND [Title]='Notification Email Setup'

	UPDATE tblCPiMenuItems 
	SET [Title]='Notification Template'
	WHERE [ParentId] = @parentId AND [Title]='Notification Email Template'
END


--AMS menu page
SELECT @pageId = null
SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Action] = 'AMS'
IF @pageId Is Null
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, 'AMS', '{"area":"' + @area + '"}', @policy)

	SELECT @pageId = @@IDENTITY

	--AMS -> Auxiliary
	SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]='AMS' AND [Title]='Auxiliary'
	UPDATE tblCPiMenuItems 
	SET [PageId]=@pageId
	WHERE [ParentId] = @parentId AND [Title]='Notification Setup'
END


--RMS menu page
SELECT @pageId = null
SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Action] = 'RMS'
IF @pageId Is Null
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, 'RMS', '{"area":"' + @area + '"}', @policy)

	SELECT @pageId = @@IDENTITY

	--RMS -> Auxiliary
	SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]='RMS' AND [Title]='Auxiliary'
	UPDATE tblCPiMenuItems 
	SET [PageId]=@pageId
	WHERE [ParentId] = @parentId AND [Title]='Notification Setup'
END


--ForeignFiling menu page
SELECT @pageId = null
SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Action] = 'ForeignFiling'
IF @pageId Is Null
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, 'ForeignFiling', '{"area":"' + @area + '"}', @policy)

	SELECT @pageId = @@IDENTITY

	--ForeignFiling -> Auxiliary
	SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]='ForeignFiling' AND [Title]='Auxiliary'
	UPDATE tblCPiMenuItems 
	SET [PageId]=@pageId
	WHERE [ParentId] = @parentId AND [Title]='Notification Setup'
END

GO
/* jay 10/17/2023 end */

/*Yi 10/20/2023 Letter Module/Quick Email Custom Fields */
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF NOT EXISTS (SELECT 1 FROM [tblCPiMenuPages] WHERE Controller='QEDataSourceSetup' AND [Name]='QE Data Source' AND [RouteOptions] like '%Shared%')
BEGIN

DECLARE @lastUpdate datetime = GETDATE() 
DECLARE @userName varchar(20) = 'yxia'
DECLARE @parentId varchar(450)
DECLARE @sortOrder int
DECLARE @name varchar(450)
DECLARE @policy varchar(450)
DECLARE @controller varchar(450)
DECLARE @area varchar(450)
DECLARE @pageId int

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'Patent'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'Trademark'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'GeneralMatter'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'Disclosure'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'AMS'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'Clearance'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'QuickEmailDataSourceSetup' 
SELECT @name = 'Quick Email Data Source'
SELECT @area = 'PatClearance'
SELECT @policy = 'CanAccessShared'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = @area

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, @area, '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

END
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF NOT EXISTS (SELECT 1 FROM [tblCPiMenuPages] WHERE Controller='LetterDataSourceSetup' AND [Name]='Letter Data Source' AND [RouteOptions] like '%Shared%')
BEGIN

DECLARE @lastUpdate datetime = GETDATE() 
DECLARE @userName varchar(20) = 'yxia'
DECLARE @parentId varchar(450)
DECLARE @sortOrder int
DECLARE @name varchar(450)
DECLARE @policy varchar(450)
DECLARE @controller varchar(450)
DECLARE @area varchar(450)
DECLARE @pageId int

SELECT @controller = 'LetterDataSourceSetup' 
SELECT @name = 'Letter Data Source'
SELECT @area = 'Patent'
SELECT @policy = 'CanAccessPatentLetters'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = 'Patent'

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, 'Patent', '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'LetterDataSourceSetup' 
SELECT @name = 'Letter Data Source'
SELECT @area = 'Trademark'
SELECT @policy = 'CanAccessTrademarkLetters'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = 'Trademark'

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, 'Trademark', '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

SELECT @controller = 'LetterDataSourceSetup' 
SELECT @name = 'Letter Data Source'
SELECT @area = 'GeneralMatter'
SELECT @policy = 'CanAccessGeneralMattersLetters'
SELECT @parentId = Id FROM tblCPiMenuItems WHERE [ParentId]=@area AND [Title]='Documents'
SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId
IF @sortOrder Is Null
begin
 set @sortOrder = 1
end

SELECT @pageId = Id FROM [tblCPiMenuPages] WHERE [Controller] = @controller AND [Name]=@name AND [RouteOptions] like '%Shared%' AND Action = 'GenMatter'

IF @pageId Is Null
BEGIN
INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
VALUES (@name, @controller, 'GenMatter', '{"area":"Shared"}', @policy)
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @@IDENTITY, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
ELSE
BEGIN
IF NOT EXISTS (SELECT Id FROM [tblCPiMenuItems] WHERE [PageId] = @pageId) 
INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
VALUES (@parentId, @name, @pageId, Null, @sortOrder, 1, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END

END
GO

DROP TABLE IF EXISTS tblLetCustomField
GO

CREATE TABLE [dbo].[tblLetCustomField] (
	[CFId] [int] IDENTITY(1,1) NOT NULL,
	[DataSourceId] [int] NOT NULL,
	[FieldName] [varchar](100) NOT NULL,
	[Condition] [varchar](1) NOT NULL,
	[Value] [int] NOT NULL,
	[Period] [varchar](50) NOT NULL,
	[CustomFieldName] [varchar](100) NOT NULL,
	[CreatedBy] [varchar](20) NULL,
	[UpdatedBy] [varchar](20) NULL,
	[DateCreated] [datetime] NULL,
	[LastUpdate] [datetime] NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_[tblLetCustomField] PRIMARY KEY CLUSTERED 
(
	[CFId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblLetCustomField] ADD  CONSTRAINT [DF_tblLetCustomField_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblLetCustomField] ADD  CONSTRAINT [DF_tblLetCustomField_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblLetCustomField] ADD CONSTRAINT [FK_tblLetCustomField_DataSourceId] FOREIGN KEY ([DataSourceId]) REFERENCES [tblLetDataSource]([DataSourceId])
GO

ALTER TABLE [dbo].[tblLetCustomField] ADD CONSTRAINT [FK_tblLetCustomField_DataSourceId_CustomFieldName] UNIQUE ([DataSourceId], [CustomFieldName]);
GO

DROP TABLE IF EXISTS tblQECustomField
GO

CREATE TABLE [dbo].[tblQECustomField] (
	[CFId] [int] IDENTITY(1,1) NOT NULL,
	[DataSourceID] [int] NOT NULL,
	[FieldName] [varchar](100) NOT NULL,
	[Condition] [varchar](1) NOT NULL,
	[Value] [int] NOT NULL,
	[Period] [varchar](50) NOT NULL,
	[CustomFieldName] [varchar](100) NOT NULL,
	[CreatedBy] [varchar](20) NULL,
	[UpdatedBy] [varchar](20) NULL,
	[DateCreated] [datetime] NULL,
	[LastUpdate] [datetime] NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_[tblQECustomField] PRIMARY KEY CLUSTERED 
(
	[CFId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblQECustomField] ADD  CONSTRAINT [DF_tblQECustomField_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblQECustomField] ADD  CONSTRAINT [DF_tblQECustomField_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblQECustomField] ADD CONSTRAINT [FK_tblQECustomField_DataSourceID] FOREIGN KEY ([DataSourceID]) REFERENCES [tblQEDataSource]([DataSourceID])
GO

ALTER TABLE [dbo].[tblQECustomField] ADD CONSTRAINT [FK_tblQECustomField_DataSourceId_CustomFieldName] UNIQUE ([DataSourceId], [CustomFieldName]);
GO

/****** Object:  StoredProcedure [dbo].[procLet_GenSelect]    Script Date: 10/14/2023 7:54:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
---------------------------------------------------------------------------
-- R10 Letters - FORMULATE SQL for data source - fely.s.naval (14-may-2019)
-- adapted from R8 with changes:
--	- entity & respofc filter move to SQL row-level security
--	- no more ad-hoc filter
-- mods (fsn: 16-jul-2020) 
--	- removed row-level security/filtering since it will be too much work if
--	  programmers need to add custom fields to the table
-- mods (fsn) 16-dec-2020
-- mods (yx: 19-Sep-2022)
--  - add logic processing filters on child data soure nodes
---------------------------------------------------------------------------
ALTER     PROCEDURE [dbo].[procLet_GenSelect]
	(	@Action int = 0,									-- 1 = root data source, 2 = child data source
		@LetId int = 0,
		@RecSourceId int = 0,
		@IncludeGenerated bit = 1,
		@ReturnType varchar(10),							-- contact (popup entity/contacts list), genpopup (generate from popup screen), gensetup (generate from setup screen), 
															-- scrsetup (setup screen - grid record preview) :: note: popup == main screen letter popup
		@UserEmail nvarchar(256),
		@DataSql varchar(max) = null Output,
		@DataKey varchar(20) = null Output
	)
AS Begin
	Set NoCount On

	Declare @SystemType varchar(5) = '', @EntityTrigger varchar(50) = ''
	Declare @LetQuery varchar(100), @SourceAlias varchar(100)
	Declare @SelectColumns varchar(max), @ScreenColumns varchar(max), @ContactColumns varchar(max)


	Declare @FieldName varchar(50), @Operator varchar(20), @Operand1 varchar(1000), @Operand2 varchar(1000), @Id bigint
	Declare @Where varchar(max)= ''
	DECLARE @ChildJOIN varchar(MAX) = '' 
	
	Declare @logSql varchar(max)
	Declare @True As bit = 1, @False as bit = 0	
	
	Declare @filterTable Table ( Id bigint IDENTITY, FieldName varchar(50), Operator varchar(20), Operand1 varchar(50), Operand2 varchar(50), IsProcessed bit)			-- data filter
	DECLARE @ChildfilterTable TABLE (Id bigint IDENTITY, TableName varchar(100), TableAlias varchar(50), ParentTableAlias varchar(50), LinkField varchar(50),
									 FieldName varchar(50), Operator varchar(20), Operand1 varchar(50), Operand2 varchar(50), IsProcessed bit)			-- data filter

	--------------------------------
	-- Root Data Source
	--------------------------------
	If @Action = 1 Begin
		-- get root data source
		Select	@SystemType = ds.SystemType,
				@EntityTrigger = IsNull(ds.EntityTrigger,''),
				@RecSourceId = rs.RecSourceID, 
				@LetQuery = ds.DataSourceMain, 
				@SourceAlias = ds.SourceAlias, 
				@DataKey = ds.DataKey,
				@ScreenColumns = ds.ScreenPreviewFields,
				@ContactColumns = ds.ContactFields
			From  dbo.tblLetMain AS letMain INNER JOIN
				  dbo.tblLetRecSource AS rs ON letMain.LetId = rs.LetID INNER JOIN
				  dbo.tblLetDataSource AS ds ON rs.DataSourceId = ds.DataSourceId
			Where (ISNULL(rs.ParentRecSourceID,0) = 0) And letMain.LetId = @LetId


		-- build the query string
		If @LetQuery > '' Begin
			--If @EntityTrigger > '' Set @LetQuery += dbo.fnLet_EntityROFilterSuffix(@SystemType, @EntityTrigger)		-- add entity/RO filter suffix, if applicable
			DECLARE @FilterSuffix varchar(100) = ''
			IF @EntityTrigger > '' SET @FilterSuffix = dbo.fnLet_EntityROFilterSuffix(@SystemType, @EntityTrigger)
			
			SET @LetQuery += @FilterSuffix		-- add entity/RO filter suffix, IF applicable
				
			Set @DataSql = @LetQuery + ' As ' + @SourceAlias + ' With (NoLock)'


			---------------------
			-- popup generate, join with selected contacts
			---------------------
			If @ReturnType = 'genpopup' 
				Set @DataSql += ' Inner Join #tmpLetterSelectedContact As tmpContact On ' + @SourceAlias + '.EntityId = tmpContact.EntityId And ' + @SourceAlias + '.ContactId = tmpContact.ContactId'
				
			---------------------
			-- build where clause 
			---------------------
			-- foremost, filter on LetId
			Set @Where = '(' + @SourceAlias + '.[@LetId] = ' + cast(@LetId as varchar) + ')'

			-- dump filters to temptable and build the query criteria from there (try to avoid cursors)
			-- dump fixed filters
			Insert Into @filterTable ( FieldName, Operator, Operand1, Operand2, IsProcessed )
 			Select f.FieldName, f.Operator, RTrim(LTrim(f.Operand1)), RTrim(LTrim(f.Operand2)), @False
				From dbo.tblLetRecSource AS rs INNER JOIN dbo.tblLetRecSourceFilter AS f ON rs.RecSourceID = f.RecSourceID 
				Where rs.LetId = @LetId
				AND ISNULL(rs.ParentRecSourceId, 0) = 0 -- child table causing issues

			-- dump user or pop-up screen filters
			Declare @FilterSource varchar(1)
			If @ReturnType Like '%setup'		
				Set @FilterSource = 'U'			-- from setup screen (gensetup or scrsetup), apply user filter
			Else 
				Set @FilterSource = 'P'			-- from popup screen, apply pop-up filter

			Insert Into @filterTable ( FieldName, Operator, Operand1, Operand2, IsProcessed )
			Select f.FieldName, f.Operator, RTrim(LTrim(f.Operand1)), RTrim(LTrim(f.Operand2)), @False
				From tblLetRecSourceFilterUser as f Where f.LetId = @LetId And f.UserEmail = @UserEmail And f.FilterSource = @FilterSource
						And (f.RecSourceId = @RecSourceId Or IsNull(f.RecSourceId,0) = 0)

			-- build where clause from fixed and user/pop-up filters
			While Exists(Select * From @filterTable Where IsProcessed = @False) Begin
				Select Top 1 @Id = t.id, @FieldName = t.FieldName, @Operator = t.Operator, @Operand1 = IsNull(t.Operand1,''), @Operand2 = IsNull(t.Operand2,'')
					From @filterTable As t Where t.IsProcessed = @False

				Set @Where = @Where + ' ' + dbo.fnLet_BuildWhere( @Where, @FieldName, @Operator, @Operand1, @Operand2, @SourceAlias )
				Update @filterTable Set IsProcessed = @True Where Id = @Id
			End

			-- child table Filters
			INSERT INTO @ChildfilterTable (TableName, TableAlias, ParentTableAlias, LinkField, FieldName, Operator, Operand1, Operand2, IsProcessed )
 			SELECT ds.DataSourceMain + @FilterSuffix, ds.SourceAlias, pds.SourceAlias, pds.DataKey, f.FieldName, f.Operator, RTrim(LTrim(f.Operand1)), RTrim(LTrim(f.Operand2)), @False
				FROM dbo.tblLetRecSource AS rs WITH (NOLOCK) INNER JOIN 
					 dbo.tblLetRecSourceFilter AS f WITH (NOLOCK) ON rs.RecSourceID = f.RecSourceID INNER JOIN
					 dbo.tblLetDataSource AS ds WITH (NOLOCK) ON rs.DataSourceId = ds.DataSourceId INNER JOIN
					 dbo.tblLetRecSource AS prs WITH (NOLOCK) ON rs.ParentRecSourceId = prs.RecSourceId INNER JOIN 
					 dbo.tblLetDataSource AS pds WITH (NOLOCK) ON prs.DataSourceId = pds.DataSourceId
				WHERE rs.LetId = @LetId 
				AND ISNULL(rs.ParentRecSourceId, 0) <> 0
			
			-- child table User Filters
			INSERT INTO @ChildfilterTable (TableName, TableAlias, ParentTableAlias, LinkField, FieldName, Operator, Operand1, Operand2, IsProcessed )
			SELECT ds.DataSourceMain + @FilterSuffix, ds.SourceAlias, pds.SourceAlias, pds.DataKey, f.FieldName, f.Operator, RTrim(LTrim(f.Operand1)), RTrim(LTrim(f.Operand2)), @False
				FROM tblLetRecSourceFilterUser AS f WITH (NOLOCK) INNER JOIN 
					 dbo.tblLetRecSource AS rs WITH (NOLOCK) ON rs.RecSourceID = f.RecSourceId INNER JOIN 
					 dbo.tblLetDataSource AS ds WITH (NOLOCK) ON rs.DataSourceId = ds.DataSourceId INNER JOIN
					 dbo.tblLetRecSource AS prs WITH (NOLOCK) ON rs.ParentRecSourceId = prs.RecSourceId INNER JOIN 
					 dbo.tblLetDataSource AS pds WITH (NOLOCK) ON prs.DataSourceId = pds.DataSourceId
				WHERE f.LetId = @LetId AND f.UserEmail = @UserEmail AND f.FilterSource = @FilterSource
					  AND (f.RecSourceId <> @RecSourceId OR ISNULL(f.RecSourceId,0) = 0)

			DECLARE @ChildSourceAlias varchar(50) = ''
			DECLARE @ChildTableName varchar(100) = ''
			DECLARE @ParentTableAlias varchar(50) = ''
			DECLARE @LinkField varchar(50) = ''
			
			-- Add Child table filters
			WHILE EXISTS(SELECT * FROM @ChildfilterTable WHERE IsProcessed = @False) BEGIN
				SELECT TOP 1 @Id = t.id, @FieldName = t.FieldName, @Operator = t.Operator, @Operand1 = ISNULL(t.Operand1,''), @Operand2 = ISNULL(t.Operand2,''),
							 @ChildSourceAlias = TableAlias, @ChildTableName = TableName, @ParentTableAlias = ParentTableAlias, @LinkField = LinkField
					FROM @ChildfilterTable AS t WHERE t.IsProcessed = @False

				SET @WHERE = @WHERE + ' ' + dbo.fnLet_BuildWhere(@WHERE, @FieldName, @Operator, @Operand1, @Operand2, @ChildSourceAlias )
				UPDATE @ChildfilterTable SET IsProcessed = @True WHERE Id = @Id
				IF CHARINDEX(@ChildTableName, @ChildJOIN) = 0 -- avoid user filter and main filter using same child table 
					SET @ChildJOIN = @ChildJOIN + ' LEFT JOIN ' + @ChildTableName + ' AS ' + @ChildSourceAlias + ' With(NOLOCK) ON ' + @ParentTableAlias + '.' + @LinkField + ' = ' + @ChildSourceAlias + '.' + @LinkField							
			END

			-- log subquery - this is used to know if letter was previously generated
			Set @logSql = 
				'Select Distinct main.LetId, dtl.DataKeyValue, dtl.EntityId As LogEntityId, dtl.ContactId As LogContactId
					From dbo.tblLetLog AS main WITH (NoLock) INNER JOIN
						  dbo.tblLetLogDtl AS dtl WITH (NoLock) ON main.LetLogId = dtl.LetLogId
					Where main.LetId = ' + cast(@LetId as varchar)

			--Custom Fields
			DECLARE @customFields varchar(max) = ''
			DECLARE @customFields_Formatted varchar(max) = '' --dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted
			IF EXISTS (SELECT 1 FROM dbo.tblLetCustomField AS cf INNER JOIN 
					dbo.tblLetRecSource AS rs ON rs.DataSourceId = cf.DataSourceId INNER JOIN
					dbo.tblLetMain AS letMain ON letMain.LetId = rs.LetID
				Where (ISNULL(rs.ParentRecSourceID,0) = 0) And letMain.LetId = @LetId)
			BEGIN
				SELECT @customFields = ', ' + 
				(
					SELECT 'DATEADD(' + cf.[Period] + ', ' + cf.[Condition] + CAST(cf.[Value] AS varchar) + ', xxyyzz0123.' + cf.[FieldName] + ') AS [' + cf.[CustomFieldName] +']' + ', '
							+ 'dbo.fnLet_FormatDateLang(DATEADD(' + cf.[Period] + ', ' + cf.[Condition] + CAST(cf.[Value] AS varchar) + ', xxyyzz0123.' + cf.[FieldName] + '), DEFAULT, DEFAULT) AS [' + cf.[CustomFieldName] +'_Formatted]' + ', 'AS [text()]
					FROM dbo.tblLetCustomField AS cf INNER JOIN 
						dbo.tblLetRecSource AS rs ON rs.DataSourceId = cf.DataSourceId INNER JOIN
						dbo.tblLetMain AS letMain ON letMain.LetId = rs.LetID
					Where (ISNULL(rs.ParentRecSourceID,0) = 0) And letMain.LetId = @LetId
					FOR XML PATH (''), TYPE
				).value('text()[1]','varchar(max)')

				SELECT @customFields = REPLACE(LEFT(@customFields, LEN(@customFields) - 1), 'xxyyzz0123', @SourceAlias)
			END


			---------------------
			-- build query columns
			---------------------
			If @ReturnType = 'contact'
				Set @SelectColumns = @ContactColumns			-- contacts for popup screen, return contact columns
			Else If @ReturnType = 'scrsetup'
				--Set @SelectColumns =  @ScreenColumns			-- screen preview for setup screen, return screen columns
				SET @SELECTColumns = @SourceAlias + '.' + REPLACE(REPLACE(@ScreenColumns, ', ', ','), ',', ', ' + @SourceAlias + '.')		-- screen preVIEW for setup screen, RETURN screen columns
			Else
				Set @SelectColumns = @SourceAlias + '.*' + @customFields		-- generate for both setup and popup screens, return all

			-- final query
			Set @DataSql = 
				'Select ' + Case When @ReturnType = 'contact' OR @ChildJOIN <> '' Then ' Distinct ' Else '' End + 'Cast(Case When zyx0.LetId Is Null Then 0 Else 1 End as bit) As IsPrevGen, ' + @SelectColumns + ' From ' + @DataSql +
								+ @ChildJOIN + -- Add Child tables
								' Left Join ( ' + @logSql + ' ) As zyx0 On ' + @SourceAlias + '.' + @DataKey + ' = zyx0.DataKeyValue And ' + 
																			   @SourceAlias + '.EntityId = zyx0.LogEntityId And ' +
																			   @SourceAlias + '.ContactId = zyx0.LogContactId' 
	       
			If @Where <> '' Set @DataSql = @DataSql + ' Where ' + @Where
			
			-- addition condition to exclude previously generated letters
			If @IncludeGenerated = 0 Begin
				If @Where = '' 
					Set @logSql = 'Where' 
				Else 
					Set @logSql = 'And'
				Set @DataSql = @DataSql + ' ' + @logSql + ' (zyx0.LetId Is Null)'
			End
		End
		Else  
			Set @DataSql = ''

		Print @DataSQL			

	End	-- @Action = 1

	--------------------------------
	-- Child Data Source - should only be called during letter generation (@ReturnType = gensetup or genpopup)
	--------------------------------
	Else If @Action = 2 Begin
		-- get child data source
		Select	 @SystemType = ds.SystemType,
				 @EntityTrigger = IsNull(ds.EntityTrigger,''),
			     @LetQuery = ds.DataSourceDtl, 
				 @SourceAlias = ds.SourceAlias, 
				 @DataKey = ds.DataKey
			From	dbo.tblLetRecSource AS rs INNER JOIN
					dbo.tblLetDataSource AS ds ON rs.DataSourceId = ds.DataSourceID
			Where (rs.RecSourceID = @RecSourceId)
	
		--build the query
		If @LetQuery > '' Begin
			If @EntityTrigger > '' Set @LetQuery += dbo.fnLet_EntityROFilterSuffix(@SystemType, @EntityTrigger)		-- add entity/RO filter suffix, if applicable

			Set @DataSql = @LetQuery + ' As ' + @SourceAlias + ' With (NoLock)'
		
			-- for child, there is no letter id filter
			Set @Where = ''

			-- dump filters to temptable and build the query criteria from there (try to avoid cursors)
			-- dump fixed filters
			Insert Into @filterTable ( FieldName, Operator, Operand1, Operand2, IsProcessed )
 			Select f.FieldName, f.Operator, f.Operand1, f.Operand2, @False
				From dbo.tblLetRecSource AS rs INNER JOIN dbo.tblLetRecSourceFilter AS f ON rs.RecSourceID = f.RecSourceID 
				Where rs.LetId = @LetId And f.RecSourceId = @RecSourceId

			-- dump user or pop-up screen filters (should only be gensetup or genpopup)
			If @ReturnType = 'gensetup'		
				Set @FilterSource = 'U'			-- from setup screen, apply user filter
			Else If @ReturnType = 'genpopup'
				Set @FilterSource = 'P'			-- from popup screen, apply user filter

			Insert Into @filterTable ( FieldName, Operator, Operand1, Operand2, IsProcessed )
			Select f.FieldName, f.Operator, f.Operand1, f.Operand2, @False
				From tblLetRecSourceFilterUser as f Where f.LetId = @LetId And f.UserEmail = @UserEmail And f.FilterSource = 'U'
						And (f.RecSourceId = @RecSourceId)

			-- build where clause from fixed and user/pop-up filters
			While Exists(Select * From @filterTable Where IsProcessed = @False) Begin
				Select Top 1 @Id = t.id, @FieldName = t.FieldName, @Operator = t.Operator, @Operand1 = IsNull(t.Operand1,''), @Operand2 = IsNull(t.Operand2,'')
					From @filterTable As t Where t.IsProcessed = @False

				Set @Where = @Where + ' ' + dbo.fnLet_BuildWhere( @Where, @FieldName, @Operator, @Operand1, @Operand2, @SourceAlias )

				Update @filterTable Set IsProcessed = @True Where Id = @Id
			End

			-- final query
			Set @DataSql = 'Select ' + @SourceAlias + '.* From ' + @DataSql 
	       
			If @Where <> '' 
				Set @DataSql = @DataSql + ' Where ' + @where
			
		End
		Else  
			Set @DataSql = ''

		Print @DataSQL			
	End	-- @Action = 2

End -- end of proc

/*----- test -----
	Exec sp_set_session_context 'EntityFilterType', 1
	Exec sp_set_session_context 'EntityFilter', '|5|16|549|'
	--Exec sp_set_session_context 'EntityFilter', '|16|'
		--Select top 1 clientid, [dbo].[fnLet_EntityROFilterSuffix] ('P', '1|2|3|4|RO') From tblPatInvention

	DECLARE	@return_value int, @DataSql varchar(max), @DataKey varchar(20)

	EXEC	@return_value = [dbo].[procLet_GenSelect] 
			@Action = 1,
			@LetId = 1,
			@RecSourceId = 0,
			@IncludeGenerated = 1,
			@ReturnType = N'genpopup',
			@UserEmail = N'felynaval@yahoo.com',
			@DataSql = @DataSql OUTPUT,
			@DataKey = @DataKey OUTPUT

	SELECT	@DataSql as N'@DataSql',
			@DataKey as N'@DataKey'

	SELECT	'Return Value' = @return_value
*/
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[procLet_DataSorceFieldList]
	(	@DataSourceId int = 0, 
		@SortColumn varchar(20) = '',
		@SortDirection varchar(10) = '',
		@DataType varchar(100) = ''
	)
AS
BEGIN
	Declare @sql varchar(max)

	If IsNull(@SortColumn,'') = '' Begin
		Set @SortColumn = '[ColumnName]'
		Set @SortDirection = 'Asc'
	End
	If IsNull(@SortDirection,'') = ''
		Set @SortDirection = 'Asc'
	Else
		Set @SortDirection = LEFT(@SortDirection,3)
	If @SortDirection = 'des' Set @SortDirection = 'Desc'

	IF @DataType = '' Set @sql = 
		'Select ColumnName, DataType, DataValue
			From (
				Select Distinct ''[['' + col.COLUMN_NAME + '']]'' AS ColumnName, col.DATA_TYPE + 
					Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
					Then '' ('' + 
					+ Case When Character_Maximum_Length < 0 Then ''max''
					Else CAST([Character_Maximum_Length] AS varchar) End + '')''
					Else ''''
				End AS DataType, '''' As DataValue
				From dbo.tblLetDataSource AS dataSource INNER JOIN
				INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
				sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.DataSourceMain = col.TABLE_NAME
				Where (col.COLUMN_NAME NOT LIKE ''@%'') AND (dataSource.DataSourceId = ' + cast(@DataSourceId as varchar) + ') 
				) as tmp
			Order By ' + @SortColumn + ' ' + @SortDirection
	ELSE
	Set @sql = 
		'Select ColumnName, DataType, DataValue
			From (
				Select Distinct col.COLUMN_NAME AS ColumnName, col.DATA_TYPE + 
					Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
					Then '' ('' + 
					+ Case When Character_Maximum_Length < 0 Then ''max''
					Else CAST([Character_Maximum_Length] AS varchar) End + '')''
					Else ''''
				End AS DataType, '''' As DataValue
				From dbo.tblLetDataSource AS dataSource INNER JOIN
				INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
				sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.DataSourceMain = col.TABLE_NAME
				Where (col.COLUMN_NAME NOT LIKE ''@%'') AND (dataSource.DataSourceId = ' + cast(@DataSourceId as varchar) + ')  AND col.DATA_TYPE LIKE ''' + @DataType + '''
				) as tmp
			Order By ' + @SortColumn + ' ' + @SortDirection
		
		print @sql
		Exec(@sql)
END
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

---------------------------------------------------------
-- R9 LETTER Field List proc - fely.s.naval (9-may-2019) 
---------------------------------------------------------
ALTER   Procedure [dbo].[procLet_FieldList]
	(	@LetId int = 0, 
		@SortColumn varchar(20) = '',
		@SortDirection varchar(10) = ''
	)
	
As Begin
	Declare @sql varchar(max)

	If IsNull(@SortColumn,'') = '' Begin
		Set @SortColumn = '[ColumnName]'
		Set @SortDirection = 'Asc'
	End
	If IsNull(@SortDirection,'') = ''
		Set @SortDirection = 'Asc'
	Else
		Set @SortDirection = LEFT(@SortDirection,3)
	If @SortDirection = 'des' Set @SortDirection = 'Desc'

	Set @sql = 
		'Select ColumnName, DataType, DataValue
			From (
				Select Distinct ''[['' + col.COLUMN_NAME + '']]'' AS ColumnName, col.DATA_TYPE + 
									Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
												Then '' ('' + 
													+ Case When Character_Maximum_Length < 0 Then ''max''
															Else CAST([Character_Maximum_Length] AS varchar) End + '')'' 
										  Else '''' 
									End AS DataType, '''' As DataValue
						From dbo.tblLetRecSource AS letSource INNER JOIN
								dbo.tblLetDataSource AS dataSource ON letSource.DataSourceId = dataSource.DataSourceID INNER JOIN
									INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
										sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.DataSourceMain = col.TABLE_NAME
						Where (IsNull(letSource.ParentRecSourceID, 0) = 0) AND (col.COLUMN_NAME NOT LIKE ''@%'') AND (letSource.LetID = ' + cast(@LetId as varchar) + ') 
				Union

				Select Distinct ''[['' + col.COLUMN_NAME + '']]'' AS ColumnName, col.DATA_TYPE + 
									Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
												Then '' ('' + 
													+ Case When Character_Maximum_Length < 0 Then ''max'' 
															Else CAST([Character_Maximum_Length] AS varchar) End + '')'' 
										  Else '''' 
									End AS DataType, '''' As DataValue
						From dbo.tblLetRecSource AS letSource INNER JOIN
								dbo.tblLetDataSource AS dataSource ON letSource.DataSourceId = dataSource.DataSourceID INNER JOIN
									INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
										sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.DataSourceMain = col.TABLE_NAME
						Where IsNull(letSource.ParentRecSourceID,0) <> 0 AND (col.DATA_TYPE NOT IN (''timestamp'')) AND (col.COLUMN_NAME NOT LIKE ''@%'') AND (letSource.LetID = ' + cast(@LetId as varchar) + ')
				Union

				Select ''[['' + DataName + '']]'' As  ColumnName, col.DATA_TYPE + Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
												Then '' ('' + 
													+ Case When Character_Maximum_Length < 0 Then ''max''
															Else CAST([Character_Maximum_Length] AS varchar) End + '')''
										  Else '''' 
									End AS DataType, DefaultValue From tblLetUserData Cross Join
				INFORMATION_SCHEMA.COLUMNS AS col 
						Where (tblLetUserData.LetID = ' + cast(@LetId as varchar) + ') And TABLE_NAME = ''tblLetUserData'' And COLUMN_NAME=''DefaultValue''

				Union
				Select Distinct ''[['' + cf.CustomFieldName + '']]'' AS ColumnName, col.DATA_TYPE + 
									Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
												Then '' ('' + 
													+ Case When Character_Maximum_Length < 0 Then ''max''
															Else CAST([Character_Maximum_Length] AS varchar) End + '')'' 
										  Else '''' 
									End AS DataType, '''' As DataValue
						From dbo.tblLetRecSource AS letSource INNER JOIN
								dbo.tblLetDataSource AS dataSource ON letSource.DataSourceId = dataSource.DataSourceID INNER JOIN
									INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
										sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.DataSourceMain = col.TABLE_NAME INNER JOIN
										dbo.tblLetCustomField AS cf ON col.COLUMN_NAME = cf.FieldName
						Where (IsNull(letSource.ParentRecSourceID, 0) = 0) AND (col.COLUMN_NAME NOT LIKE ''@%'') AND (letSource.LetID = ' + cast(@LetId as varchar) + ')  

				) as tmp
			Order By ' + @SortColumn + ' ' + @SortDirection
		
		print @sql
		Exec(@sql)
End
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[procQE_DataSorceFieldList]
	(	@DataSourceID int = 0, 
		@SortColumn varchar(20) = '',
		@SortDirection varchar(10) = '',
		@DataType varchar(100) = ''
	)
AS
BEGIN
	Declare @sql varchar(max)

	If IsNull(@SortColumn,'') = '' Begin
		Set @SortColumn = '[ColumnName]'
		Set @SortDirection = 'Asc'
	End
	If IsNull(@SortDirection,'') = ''
		Set @SortDirection = 'Asc'
	Else
		Set @SortDirection = LEFT(@SortDirection,3)
	If @SortDirection = 'des' Set @SortDirection = 'Desc'

	IF @DataType = '' Set @sql = 
		'Select ColumnName, DataType, DataValue
			From (
				Select Distinct ''[['' + col.COLUMN_NAME + '']]'' AS ColumnName, col.DATA_TYPE + 
					Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
					Then '' ('' + 
					+ Case When Character_Maximum_Length < 0 Then ''max''
					Else CAST([Character_Maximum_Length] AS varchar) End + '')''
					Else ''''
				End AS DataType, '''' As DataValue
				From dbo.tblQEDataSource AS dataSource INNER JOIN
				INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
				sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.ViewName = col.TABLE_NAME
				Where (col.COLUMN_NAME NOT LIKE ''@%'') AND (dataSource.DataSourceID = ' + cast(@DataSourceID as varchar) + ') 
				) as tmp
			Order By ' + @SortColumn + ' ' + @SortDirection
	ELSE
	Set @sql = 
		'Select ColumnName, DataType, DataValue
			From (
				Select Distinct col.COLUMN_NAME AS ColumnName, col.DATA_TYPE + 
					Case When Data_Type Like ''%varchar%'' OR Data_Type Like ''%text%''
					Then '' ('' + 
					+ Case When Character_Maximum_Length < 0 Then ''max''
					Else CAST([Character_Maximum_Length] AS varchar) End + '')''
					Else ''''
				End AS DataType, '''' As DataValue
				From dbo.tblQEDataSource AS dataSource INNER JOIN
				INFORMATION_SCHEMA.COLUMNS AS col INNER JOIN
				sys.objects AS obj ON col.TABLE_NAME = obj.name ON dataSource.ViewName = col.TABLE_NAME
				Where (col.COLUMN_NAME NOT LIKE ''@%'') AND (dataSource.DataSourceID = ' + cast(@DataSourceID as varchar) + ')  AND col.DATA_TYPE LIKE ''' + @DataType + '''
				) as tmp
			Order By ' + @SortColumn + ' ' + @SortDirection
		
		print @sql
		Exec(@sql)
END
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[procQE_GetCustomFieldData]
	(	@DataSourceID int = 0, 
		@ParentId int = 0
	)
AS
BEGIN
	Declare @sql varchar(max) = 'SELECT * FROM (SELECT '''' AS ColumnName, ''datetime2'' AS DataType, '''' AS DataValue) AS q WHERE q.DataValue <> '''''

	IF (EXISTS (SELECT 1 FROM dbo.tblQECustomField WHERE DataSourceId = @DataSourceID) AND @ParentId > 0)
	BEGIN
		SELECT @sql = 'SELECT ColumnName, ''datetime2'' AS DataType, DataValue FROM (SELECT ' + 
		(
			SELECT 'ISNULL(CONVERT(varchar(25), DATEADD(' + cf.[Period] + ', ' + cf.[Condition] + CAST(cf.[Value] AS varchar) + ', ' + cf.[FieldName] + ') , 120), '''') AS [' + cf.[CustomFieldName] +']' + ', ' AS [text()]
			FROM dbo.tblQECustomField AS cf 
			WHERE cf.DataSourceID = @DataSourceID
			FOR XML PATH (''), TYPE
		).value('text()[1]','varchar(max)') 
	
		SELECT @sql = LEFT(@sql, LEN(@sql) - 1) + ' FROM ' + ds.ViewName + ' WHERE ' + ds.DataKey + ' = ' + CAST(@ParentId AS varchar(100)) + ') cf UNPIVOT(DataValue for ColumnName IN (' --[Response Date],[processing date])) AS upvt'
		FROM dbo.tblQEDataSource ds
		WHERE ds.DataSourceID = @DataSourceID

		SELECT @sql = @sql + 
		(
			SELECT '[' + cf.[CustomFieldName] + '], ' AS [text()]
			FROM dbo.tblQECustomField AS cf 
			WHERE cf.DataSourceID = @DataSourceID
			FOR XML PATH (''), TYPE
		).value('text()[1]','varchar(max)')

		SELECT @sql = LEFT(@sql, LEN(@sql) - 1) + ')) AS upvt'
	END
			
	print @sql
	Exec(@sql)
END
GO

GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procSysQEGetDataFields] (
	@ViewName VarChar(50) = ''
)	
AS

Begin
	Set NoCount On 



	DECLARE @SQLString varchar(max)
	SET @SQLString = 
	N'SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(''' + @ViewName + ''')
	UNION 
	SELECT cf.CustomFieldName FROM [tblQEDataSource] ds INNER JOIN tblQECustomField cf ON ds.DataSourceID = cf.DataSourceID
	WHERE ViewName = ''' + @ViewName + ''''
	EXEC(@SQLString)

End
GO
/*Yi 10/20/2023 end */



DECLARE @ReleaseDate varchar(10) = '2023-10-23'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO