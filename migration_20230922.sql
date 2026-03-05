/* jay 9/8/2023 begin */
/****** Object:  StoredProcedure [dbo].[procDQ_MetaData]    Script Date: 9/6/2023 1:17:00 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-----------------------------------------------
-- R9 Data Query (22-jul-2019 fsn)
-- modified 15-apr-2020 (fsn)
-- modified 06-jun-2020 (fsn)
-- last modified: 14-aug-2020
-----------------------------------------------
CREATE OR ALTER PROC [dbo].[procDQ_MetaData] (
	@UserEmail varchar(256),
	@ReturnType varchar(5) = null
)
As 
Begin
	Set NoCount On
	
	Declare @UserId nvarchar(450) = ''

	Select @UserId = Id From tblCPiUsers Where Email = @UserEmail

	Declare @tmpDQ Table (ObjectName varchar(100), ObjectType varchar(1), SqlView varchar(100), FilterTrigger varchar(20), SystemId nvarchar(450), Visible bit)
	Insert Into @tmpDQ
	    /*
		Select dqctrl.ObjectName, dqctrl.ObjectType, dqctrl.SqlView, '|' + dqctrl.FilterTrigger + '|', dqctrl.SystemId
			From dbo.tblCPiUserSystemRoles AS sysrole INNER JOIN
                         dbo.tblCPiSystems AS sys ON sysrole.SystemId = sys.Id INNER JOIN
                         dbo.tblCPiUsers AS usr ON sysrole.UserId = usr.Id INNER JOIN
                         dbo.tblDQControl AS dqctrl ON sys.Id = dqctrl.SystemId
				Where (usr.Email = @UserEmail) And (sys.IsEnabled = 1)  And (dqctrl.IsInclude = 1) And IsNull(dqctrl.SqlView,'') <> ''
		Union 
		Select dqctrl.ObjectName, dqctrl.ObjectType, dqctrl.SqlView, '|' + dqctrl.FilterTrigger + '|' AS Expr1, dqctrl.SystemId
			From dbo.tblCPiSystems AS sys INNER JOIN
							dbo.tblDQControl AS dqctrl ON sys.Id = dqctrl.SystemId
				Where (dbo.fnIsAdmin(@UserId) = 1 ) And (sys.IsEnabled = 1) AND (dqctrl.IsInclude = 1) AND (ISNULL(dqctrl.SqlView, '') <> '')
	    */
	    --Filter dq objects based on user's custom query permissions
		Select distinct dqctrl.ObjectName, dqctrl.ObjectType, dqctrl.SqlView, '|' + dqctrl.FilterTrigger + '|', dqctrl.SystemId,
			Case 
				When dbo.fnIsAdmin(@UserId) = 1 Or sysRole.SystemId Not In('Patent', 'Trademark', 'GeneralMatter') Then 1
				When sysrole.SystemId In('Patent', 'Trademark', 'GeneralMatter') And  sysrole.RoleId = 'CustomQueryModify' Then 1

				Else 0
			End As Visible
			From dbo.tblCPiUserSystemRoles AS sysrole INNER JOIN
                         dbo.tblCPiSystems AS sys ON sysrole.SystemId = sys.Id INNER JOIN
                         dbo.tblCPiUsers AS usr ON sysrole.UserId = usr.Id INNER JOIN
                         dbo.tblDQControl AS dqctrl ON sys.Id = dqctrl.SystemId
				Where (dbo.fnIsAdmin(@UserId) = 1 Or (usr.Email = @UserEmail And (sysRole.SystemId Not In('Patent', 'Trademark', 'GeneralMatter') Or sysrole.RoleId In ('CustomQueryModify', 'CustomQueryReadOnly')))) 
					And (sys.IsEnabled = 1)  And (dqctrl.IsInclude = 1) And IsNull(dqctrl.SqlView,'') <> ''

	If @ReturnType = 'rel' 
		Select SqlView As TableName, ObjectName As TableAlias 
			From @tmpDQ dq Inner Join sys.views v On dq.SqlView = v.name
			Where ObjectType = 'T'		-- T = table
	Else 
		Select tmp.TableName, dq.ObjectName As TableAlias,  dq.ObjectType, tmp.ColumnName, tmp.DataType, tmp.DataSize, dq.Visible
		From @tmpDQ as dq Inner Join 
			sys.views v On dq.SqlView = v.name Inner Join 
			(Select db_name() as DBName, schema_name(vw.schema_id) As SchemaName,  Object_Name(col.object_id) As TableName, 
					col.name AS ColumnName, typ.name as DataType, col.max_length As DataSize,
					col.column_id As ColumnId
				From sys.columns AS col 
					Inner Join sys.types AS typ ON col.user_type_id = typ.user_type_id 
					Inner Join sys.views vw On col.Object_Id = vw.Object_Id
			) as tmp 
			On dq.SqlView = tmp.TableName
		Where  (tmp.DataType Not In ('timestamp') And tmp.ColumnName Not Like '@%') 
		Order By TableName, ColumnId 
End

/*----- test -----
	Exec sp_set_session_context 'EntityFilterType', 1
	Exec sp_set_session_context 'EntityFilter', '|5|16|549|'

	EXEC	[dbo].[procDQ_MetaData] @UserEmail = N'felynaval@yahoo.com'

*/

GO

UPDATE tblCPiMenuItems
SET [Policy] = 'CanAccessPatentCustomQuery'
WHERE Title = 'Custom Query'
AND [ParentId] IN (SELECT[Id] FROM tblCPiMenuItems WHERE [Title] = 'Utility' AND [ParentId] = 'Patent')

UPDATE tblCPiMenuItems
SET [Policy] = 'CanAccessTrademarkCustomQuery'
WHERE Title = 'Custom Query'
AND [ParentId] IN (SELECT[Id] FROM tblCPiMenuItems WHERE [Title] = 'Utility' AND [ParentId] = 'Trademark')

UPDATE tblCPiMenuItems
SET [Policy] = 'CanAccessGeneralMattersCustomQuery'
WHERE Title = 'Custom Query'
AND [ParentId] IN (SELECT[Id] FROM tblCPiMenuItems WHERE [Title] = 'Utility' AND [ParentId] = 'GeneralMatter')

GO

DECLARE @ReleaseDate varchar(10) = '2023-09-08'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 9/8/2023 end */

/* ty 20230908 */
UPDATE tblCPiWidgets 
SET [Settings] = '{"ShowAMSServiceFee":true,"ShowClient":true,"ShowCountry":true,"ShowInstructed":true}'
WHERE ViewName = '_AmsCount' AND RepositoryMethodName = 'TotalAnnuityCostThisYear'
GO


/****** Object:  StoredProcedure [dbo].[procPatCostEstimatorUpdate]    Script Date: 9/8/2023 12:03:49 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = 'Hosted CE Update'
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, '1753/1/1')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp

	--ANNUITY SETUP/COSTS
	CREATE TABLE #tempAnnMain (RowID int IDENTITY, CEAnnuityId int, Country nvarchar(5), CaseType nvarchar(max), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempAnnMain (CEAnnuityId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CEAnnuityId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp


	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		

	----delete existing cpi annuity costs if not in used and not in law db
	--DELETE cost
	--FROM tblPatCEAnnuityCost cost
	--INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
	--INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	--LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId AND cost.CostType = law.CostType
	--WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi annuity costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCEAnnuityCost cost
	INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId AND cost.[CostType] = law.[CostType]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 
	--CLEAN UP --END--			
			
	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblPatCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblPatCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
				
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 
		AND (cost.CostId = law.CostId OR cost.[Description] = law.[Description])
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		
		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 
		AND (child.CCId = law.CCId OR child.CDescription = law.CDescription)
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END
			
	--SELECT * FROM #tempAnnMain
	IF EXISTS(SELECT 1 FROM #tempAnnMain)
	BEGIN

		--INSERT MISSING COUNTRIES
		INSERT INTO tblPatCountry (CPICode, Country, CountryName, CountryPaidThruCPi, Latitude, Longitude, LabelTaxSched, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CurrencyType)
		SELECT DISTINCT main.Country, main.Country, main.Country, 0, null, null, null, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.CurrencyType
		FROM #tempAnnMain main	
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup law ON main.CEAnnuityId = law.CEAnnuityId
		WHERE main.Country NOT IN (select Country from tblPatCountry)
				
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCEAnnuitySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempAnnMain main ON law.CEAnnuityId = main.CEAnnuityId

		--add new setups
		INSERT INTO tblPatCEAnnuitySetup(Country, CaseType, EntityStatus, CurrencyType, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup law
		INNER JOIN #tempAnnMain main ON law.CEAnnuityId = main.CEAnnuityId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEAnnuitySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)
				
		--update existing costs
		UPDATE cost
		SET cost.[CostType] = law.[CostType], 
		cost.[Y1] = law.[Y1], cost.[Y2] = law.[Y2], cost.[Y3] = law.[Y3], cost.[Y4] = law.[Y4], cost.[Y5] = law.[Y5],
		cost.[Y6] = law.[Y6], cost.[Y7] = law.[Y7], cost.[Y8] = law.[Y8], cost.[Y9] = law.[Y9], cost.[Y10] = law.[Y10],
		cost.[Y11] = law.[Y11], cost.[Y12] = law.[Y12], cost.[Y13] = law.[Y13], cost.[Y14] = law.[Y14], cost.[Y15] = law.[Y15],
		cost.[Y16] = law.[Y16], cost.[Y17] = law.[Y17], cost.[Y18] = law.[Y18], cost.[Y19] = law.[Y19], cost.[Y20] = law.[Y20],
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp
		FROM tblPatCEAnnuityCost cost
		INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId
		INNER JOIN #tempAnnMain main ON lawsetup.CEAnnuityId = main.CEAnnuityId
		WHERE cost.CPICost = 1 
		AND (cost.CostId = law.CostId OR cost.CostType = law.CostType)
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCEAnnuityCost([CEAnnuityId], [CostType], [CPICost], [ActiveSwitch], 
		[Y1], [Y2], [Y3], [Y4], [Y5],
		[Y6], [Y7], [Y8], [Y9], [Y10],
		[Y11], [Y12], [Y13], [Y14], [Y15],
		[Y16], [Y17], [Y18], [Y19], [Y20],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT setup.[CEAnnuityId], law.[CostType], 1, law.[ActiveSwitch], 
		law.[Y1], law.[Y2], law.[Y3], law.[Y4], law.[Y5],
		law.[Y6], law.[Y7], law.[Y8], law.[Y9], law.[Y10],
		law.[Y11], law.[Y12], law.[Y13], law.[Y14], law.[Y15],
		law.[Y16], law.[Y17], law.[Y18], law.[Y19], law.[Y20],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuityCost law 
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblPatCEAnnuitySetup lawsetup ON law.CEAnnuityId = lawsetup.CEAnnuityId
		INNER JOIN #tempAnnMain main ON lawsetup.CEAnnuityId = main.CEAnnuityId
		INNER JOIN tblPatCEAnnuitySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEAnnuityCost cost WHERE cost.CEAnnuityId = setup.CEAnnuityId AND cost.[CostType] = law.[CostType])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCEAnnuityCost cost WHERE cost.CEAnnuityId = setup.CEAnnuityId AND cost.[CostType] = law.[CostType])
	END
			
	IF EXISTS(SELECT 1 FROM #tempMain) OR EXISTS(SELECT 1 FROM #tempAnnMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END
END		
GO


/****** Object:  StoredProcedure [dbo].[procTmkCostEstimatorUpdate]    Script Date: 9/8/2023 12:06:46 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER PROCEDURE [dbo].[procTmkCostEstimatorUpdate]
AS
BEGIN	

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = 'Hosted CE Update'
	SELECT TOP 1 @LastRunDate = RunDate FROM tblTmkCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, '1753/1/1')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, FeesEffDate)
	SELECT CECountryId, Country, CaseType, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp


	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblTmkCECountryCostChild child
	INNER JOIN tblTmkCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblTmkCECountryCostChild child
	INNER JOIN tblTmkCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblTmkCECountryCost cost
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN  [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblTmkCECountryCost cost
	INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
	LEFT JOIN  [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblTmkCEQuestionCountry q WHERE cost.CostId = q.CostId)	
			
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblTmkCECountrySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblTmkCECountrySetup(Country, CaseType, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblTmkCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblTmkCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblTmkCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[R10Test].[dbo].tblTmkCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblTmkCECountryCost cost
		INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType
		INNER JOIN  [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 
		AND (cost.CostId = law.CostId OR cost.[Description] = law.[Description])
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblTmkCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost law 
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblTmkCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblTmkCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblTmkCECountryCostChild child
		INNER JOIN tblTmkCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblTmkCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType	
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 
		AND (child.CCId = law.CCId OR child.CDescription = law.CDescription)
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblTmkCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCostChild law
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[R10Test].[dbo].tblTmkCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblTmkCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType
		INNER JOIN tblTmkCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblTmkCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblTmkCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END
	   	
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--log update
		INSERT INTO tblTmkCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END
GO
/* ty 20230908 */

/* ronald 09082023*/
DECLARE @lastUpdate datetime = GETDATE()
DECLARE @userName varchar(20) = 'admin'
DECLARE @parentId varchar(450)
DECLARE @sortOrder int
DECLARE @name varchar(450) = 'eSignature Review'
DECLARE @policy varchar(450) = 'CanAccessShared'
DECLARE @controller varchar(450) = 'Signature' 
DECLARE @action varchar(450) = 'Patent' 
DECLARE @area varchar(450) = 'Shared'
DECLARE @pageId int
DECLARE @IsEnabled bit = 1


if not exists(SELECT 1 FROM tblCPiMenuPages WHERE name=@name)
BEGIN
	INSERT INTO [tblCPiMenuPages] ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES (@name, @controller, @action, '{"area":"' + @area + '"}', @policy)
	Select @pageId=@@identity

    SELECT @parentId = Id FROM tblCPiMenuItems WHERE title = 'utility' and parentid='Patent'
    SELECT @sortOrder = MAX(SortOrder) + 1 FROM tblCPiMenuItems WHERE [ParentId] = @parentId

     IF @sortOrder IS NULL
	 SELECT @sortOrder = 0
	
	INSERT INTO [tblCPiMenuItems] ([ParentId],[Title],[PageId],[Url],[SortOrder],[IsEnabled],[Policy],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate])
	VALUES (@parentId, @name, @pageId, Null, @sortOrder, @IsEnabled, @policy, @userName, @userName, @lastUpdate, @lastUpdate)
END
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewed' AND Object_ID = Object_ID(N'dbo.tblDocFileSignature'))
BEGIN
    ALTER TABLE tblDocFileSignature
	ADD  SignatureReviewed bit 
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewed' AND Object_ID = Object_ID(N'dbo.tblSharePointFileSignature'))
BEGIN
    ALTER TABLE tblSharePointFileSignature
	ADD  SignatureReviewed bit 
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewed' AND Object_ID = Object_ID(N'dbo.tblLetLog'))
BEGIN
    ALTER TABLE tblLetLog
	ADD  SignatureReviewed bit 
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewed' AND Object_ID = Object_ID(N'dbo.tblEFS_Log'))
BEGIN
    ALTER TABLE tblEFS_Log
	ADD  SignatureReviewed bit 
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewedBy' AND Object_ID = Object_ID(N'dbo.tblDocFileSignature'))
BEGIN
    ALTER TABLE tblDocFileSignature
	ADD  SignatureReviewedBy nvarchar(20)

	ALTER TABLE tblDocFileSignature
	ADD  SignatureReviewedDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewedBy' AND Object_ID = Object_ID(N'dbo.tblSharePointFileSignature'))
BEGIN
    ALTER TABLE tblSharePointFileSignature
	ADD  SignatureReviewedBy nvarchar(20)

	ALTER TABLE tblSharePointFileSignature
	ADD  SignatureReviewedDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewedBy' AND Object_ID = Object_ID(N'dbo.tblLetLog'))
BEGIN
    ALTER TABLE tblLetLog
	ADD  SignatureReviewedBy nvarchar(20)

	ALTER TABLE tblLetLog
	ADD  SignatureReviewedDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignatureReviewedBy' AND Object_ID = Object_ID(N'dbo.tblEFS_Log'))
BEGIN
    ALTER TABLE tblEFS_Log
	ADD  SignatureReviewedBy nvarchar(20)

	ALTER TABLE tblEFS_Log
	ADD  SignatureReviewedDate [datetime2](7)
END
go


create or alter procedure [dbo].[procDoc_SignatureReview]
    @SystemType char(1)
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
	  SystemType char(1),
	  ScreenCode varchar(10),
	  ParentId int,
      SignatureReviewedBy nvarchar(20),
      SignatureReviewedDate [datetime2](7)
	 )

     If exists(Select 1 from tblPubOptions Where OptionSubkey='IsSharePointIntegrationOn' and OptionValue in('yes','true','1')) 
       Insert Into #SignatureReview(DocId, SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DocLibrary,DriveItemId,SystemType,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate)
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
			'Document Upload' as Source,
			FileName, CreatedBy as UploadedBy,DateCreated as DateUploaded,isnull(SignatureReviewed,0),DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,
			SignatureReviewedBy,SignatureReviewedDate
			From tblSharePointFileSignature Where (EnvelopeId is null or EnvelopeId='') and SystemTypeCode=@SystemType
     Else

	      Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,FileId,SystemType,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate)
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
			'Document Upload' as Source,
			f.UserFileName as FileName, f.CreatedBy as UploadedBy,f.DateCreated as DateUploaded,isnull(s.SignatureReviewed,0),f.FileId,
			SystemType,ScreenCode,s.DataKeyValue,s.SignatureReviewedBy,s.SignatureReviewedDate
			From tblDocFileSignature s Inner Join tblDocFile f on f.FileId=s.FileId
			Where (EnvelopeId is null or EnvelopeId='') and SystemType=@SystemType


      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase From #SignatureReview s Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

      Select DocId, SystemName, Screen, Source, CaseNumber, Country,SubCase, [FileName], DateUploaded, UploadedBy, SignatureReviewed,
	  DocLibrary, DriveItemId,FileId,SystemType,ScreenCode,SignatureReviewedBy,SignatureReviewedDate From #SignatureReview

 End
 go
	 
/* ronald 09082023 end*/

/* ronald 09112023*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

create or ALTER   procedure [dbo].[procDoc_SignatureReview]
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
	  SignatureCompleted bit
	 )

     If exists(Select 1 from tblPubOptions Where OptionSubkey='IsSharePointIntegrationOn' and OptionValue in('yes','true','1')) 
       Insert Into #SignatureReview(DocId, SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
	   QESetupId,RoleLink,EnvelopeId,SignatureCompleted)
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
			'Document Upload' as Source,
			FileName, CreatedBy as UploadedBy,DateCreated as DateUploaded,isnull(SignatureReviewed,0),DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,
			SignatureReviewedBy,SignatureReviewedDate,QESetupId,RoleLink,EnvelopeId,SignatureCompleted
			From tblSharePointFileSignature Where SystemTypeCode=@SystemType
     Else

	      Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,FileId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,RoleLink,EnvelopeId,SignatureCompleted)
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
			'Document Upload' as Source,
			f.UserFileName as FileName, f.CreatedBy as UploadedBy,f.DateCreated as DateUploaded,isnull(s.SignatureReviewed,0),f.FileId,
			SystemType,ScreenCode,s.DataKeyValue,s.SignatureReviewedBy,s.SignatureReviewedDate,s.QESetupId,s.RoleLink,
			s.EnvelopeId,s.SignatureCompleted
			From tblDocFileSignature s Inner Join tblDocFile f on f.FileId=s.FileId
			Where  SystemType=@SystemType


      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase From #SignatureReview s Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

	  If @DisplayType='RV' --for review
		  Select t.DocId, t.SystemName, t.Screen, t.Source, t.CaseNumber, t.Country,t.SubCase, t.[FileName], 
		  t.DateUploaded, t.UploadedBy, t.SignatureReviewed,
		  t.DocLibrary, t.DriveItemId,t.FileId,t.SystemTypeCode,t.ScreenCode,t.SignatureReviewedBy,t.SignatureReviewedDate,
		  t.QESetupId,t.ParentId,t.RoleLink,qe.TemplateName as SignatureQETemplateName,t.EnvelopeId
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId Where t.SignatureReviewed <> 1
      
	  Else If @DisplayType='SD' --for sending
	      Select t.DocId, t.SystemName, t.Screen, t.Source, t.CaseNumber, t.Country,t.SubCase, t.[FileName], 
		  t.DateUploaded, t.UploadedBy, t.SignatureReviewed,
		  t.DocLibrary, t.DriveItemId,t.FileId,t.SystemTypeCode,t.ScreenCode,t.SignatureReviewedBy,t.SignatureReviewedDate,
		  t.QESetupId,t.ParentId,t.RoleLink,qe.TemplateName as SignatureQETemplateName,t.EnvelopeId
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 
		  Where t.SignatureReviewed = 1 and (t.EnvelopeId='' or t.EnvelopeId is null)

      Else If @DisplayType='ST' --sent
	      Select t.DocId, t.SystemName, t.Screen, t.Source, t.CaseNumber, t.Country,t.SubCase, t.[FileName], 
		  t.DateUploaded, t.UploadedBy, t.SignatureReviewed,
		  t.DocLibrary, t.DriveItemId,t.FileId,t.SystemTypeCode,t.ScreenCode,t.SignatureReviewedBy,t.SignatureReviewedDate,
		  t.QESetupId,t.ParentId,t.RoleLink,qe.TemplateName as SignatureQETemplateName,t.EnvelopeId
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 
		  Where t.SignatureReviewed = 1 and (t.EnvelopeId > '') and t.SignatureCompleted <> 1

      Else If @DisplayType='C' --completed
	      Select t.DocId, t.SystemName, t.Screen, t.Source, t.CaseNumber, t.Country,t.SubCase, t.[FileName], 
		  t.DateUploaded, t.UploadedBy, t.SignatureReviewed,
		  t.DocLibrary, t.DriveItemId,t.FileId,t.SystemTypeCode,t.ScreenCode,t.SignatureReviewedBy,t.SignatureReviewedDate,
		  t.QESetupId,t.ParentId,t.RoleLink,qe.TemplateName as SignatureQETemplateName,t.EnvelopeId
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 
		  Where t.SignatureCompleted = 1

 End
go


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
and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'

-- map existing application
update dc set dc.GenAppId = ca.AppId
	From dbo.tblPatCountryApplication ca_parent Inner Join
		tblPatDesignatedCountry dc On	ca_parent.AppId = dc.AppId Inner Join
		tblPatCountryApplication ca On dc.DesCountry = ca.Country 
								And dc.GenCaseNumber = ca.CaseNumber 
								And dc.GenSubCase = ca.SubCase
								And dc.DesCaseType = ca.CaseType
Where (dc.GenApp = 1) And ca_parent.AppId=@AppID 
and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'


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
			   @FromFields = concat(@FromFields, '[', f.FromField,'],')  from tblPatDesCaseTypeFields f Where f.DesCaseType=@DesCaseType And f.InUse=1 And f.FromField <> 'OwnerId'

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


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedFileName' AND Object_ID = Object_ID(N'dbo.tblSharePointFileSignature'))
BEGIN
    ALTER TABLE tblSharePointFileSignature
	ADD  SignedFileName nvarchar(250)
END
go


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
	  SignedDocDriveItemId nvarchar(255)
	 )

     If exists(Select 1 from tblPubOptions Where OptionSubkey='IsSharePointIntegrationOn' and OptionValue in('yes','true','1')) 
       Insert Into #SignatureReview(DocId, SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
	   QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedDocDriveItemId,SignedFileName)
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
			'Document Upload' as Source,
			FileName, CreatedBy as UploadedBy,DateCreated as DateUploaded,isnull(SignatureReviewed,0),DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,
			SignatureReviewedBy,SignatureReviewedDate,QESetupId,RoleLink,EnvelopeId,SignatureCompleted, cast(case when EnvelopeId > '' then 1 else 0 end as bit),
			SignedDocDriveItemId,SignedFileName
			From tblSharePointFileSignature Where SystemTypeCode=@SystemType
     Else

	      Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,FileId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName)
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
			'Document Upload' as Source,
			f.UserFileName as FileName, f.CreatedBy as UploadedBy,f.DateCreated as DateUploaded,isnull(s.SignatureReviewed,0),f.FileId,
			SystemType,ScreenCode,s.DataKeyValue,s.SignatureReviewedBy,s.SignatureReviewedDate,s.QESetupId,s.RoleLink,
			s.EnvelopeId,s.SignatureCompleted, cast(case when s.EnvelopeId > '' then 1 else 0 end as bit),f2.UserFileName
			From tblDocFileSignature s Inner Join tblDocFile f on f.FileId=s.FileId
			Left Join tblDocFile f2 on f2.FileId=s.SignedDocFileId
			Where  SystemType=@SystemType


      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase From #SignatureReview s Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

	  --'RV' for review
	  --'SD' for sending
	  --'ST' sent
	  --'C' completed
	  Select t.DocId, t.SystemName, t.Screen, t.Source, t.CaseNumber, t.Country,t.SubCase, t.[FileName], 
		  t.DateUploaded, t.UploadedBy, t.SignatureReviewed,
		  t.DocLibrary, t.DriveItemId,t.FileId,t.SystemTypeCode,t.ScreenCode,t.SignatureReviewedBy,t.SignatureReviewedDate,
		  t.QESetupId,t.ParentId,t.RoleLink,qe.TemplateName as SignatureQETemplateName,t.EnvelopeId,t.SentToDocuSign,t.SignatureCompleted,
		  t.SignedFileName,t.SignedDocDriveItemId
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 
		  Where 
		  (@DisplayType='RV' and t.SignatureReviewed <> 1) or  
		  (@DisplayType='SD' and t.SignatureReviewed = 1 and (t.EnvelopeId='' or t.EnvelopeId is null)) or  
          (@DisplayType='ST' and t.SignatureReviewed = 1 and (t.EnvelopeId > '') and t.SignatureCompleted <> 1) or  
		  (@DisplayType='C' and t.SignatureCompleted = 1)

 End
go
/* ronald 09112023 end */

/* jay 9/13/2023 begin */
--Add French Remuneration Roles
IF NOT EXISTS(SELECT 1 FROM tblCPiRoles WHERE [Id]='FrRemunerationModify')
	INSERT INTO tblCPiRoles([Id], [IsEnabled], [Name], [NormalizedName])
	VALUES('FrRemunerationModify', 1, 'Modify', 'FRREMUNERATIONMODIFY')

IF NOT EXISTS(SELECT 1 FROM tblCPiRoles WHERE [Id]='FrRemunerationReadOnly')
	INSERT INTO tblCPiRoles([Id], [IsEnabled], [Name], [NormalizedName])
	VALUES('FrRemunerationReadOnly', 1, 'Read Only', 'FRREMUNERATIONREADONLY')

IF NOT EXISTS(SELECT 1 FROM tblCPiRoles WHERE [Id]='FrRemunerationRemarksOnly')
	INSERT INTO tblCPiRoles([Id], [IsEnabled], [Name], [NormalizedName])
	VALUES('FrRemunerationRemarksOnly', 0, 'Remarks Only', 'FRREMUNERATIONREMARKSONLY')

GO

UPDATE tblCPiMenuPages
SET [Policy]='CanAccessGermanRemunerationPatent'
WHERE [Policy]='CanAccessPatentRemuneration' AND [Controller] IN ('EmployeePosition', 'TurnOver', 'ValorizationRule', 'FormulaFactor', 'Formula', 'ValuationMatrix', 'PatInventorRemuneration', 'Report', 'Staggering', 'EuroExchangeRate')

UPDATE tblCPiMenuPages
SET [Policy]='CanAccessFrenchRemunerationPatent'
WHERE [Policy]='CanAccessPatentRemuneration' AND [Controller] IN ('PatInventorFRRemuneration', 'IRFRFormula', 'IRFRFormulaFactor', 'IRFRValuationMatrix')

UPDATE tblCPiMenuItems 
SET tblCPiMenuItems.[Policy]=tblCPiMenuPages.[Policy]
FROM tblCPiMenuItems INNER JOIN tblCPiMenuPages ON tblCPiMenuItems.PageId = tblCPiMenuPages.Id
WHERE tblCPiMenuItems.[Policy]='CanAccessPatentRemuneration' AND tblCPiMenuPages.[Policy] IN ('CanAccessGermanRemunerationPatent', 'CanAccessFrenchRemunerationPatent')

UPDATE tblCPiMenuItems 
SET [Policy]='CanAccessGermanRemunerationPatent'
WHERE [Policy]='CanAccessPatentRemuneration' AND [ParentId]='Patent' AND [Title]='German Inventor Awards'

UPDATE tblCPiMenuItems 
SET [Policy]='CanAccessFrenchRemunerationPatent'
WHERE [Policy]='CanAccessPatentRemuneration' AND [ParentId]='Patent' AND [Title]='French Inventor Awards'

GO

--Default
UPDATE tblCPiMenuPages
SET [Policy]='CanAccessGermanRemunerationPatent'
WHERE [Policy]='CanAccessPatentRemuneration'

UPDATE tblCPiMenuItems 
SET [Policy]='CanAccessGermanRemunerationPatent'
WHERE [Policy]='CanAccessPatentRemuneration'

GO
/* jay 9/13/2023 end */


/* ty 20230913 */

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'CanRevertToEdit'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN
	ALTER TABLE [dbo].[tblDMSDisclosureStatus] DROP CONSTRAINT [DF_tblDMSDisclosureStatus_CanSubmit1]

    ALTER TABLE tblDMSDisclosureStatus
	DROP COLUMN [CanRevertToEdit]
END
GO

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'CPIStatus'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN
	ALTER TABLE [dbo].[tblDMSDisclosureStatus] DROP CONSTRAINT [DF_tblDMSDisclosureStatus_CPIStatus]

    ALTER TABLE tblDMSDisclosureStatus
	DROP COLUMN [CPIStatus]
END
GO

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'_delete_below_later'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN
    ALTER TABLE tblDMSDisclosureStatus
	DROP COLUMN [_delete_below_later]
END
GO

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'CanEdit'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN
	ALTER TABLE [dbo].[tblDMSDisclosureStatus] DROP CONSTRAINT [DF_tblDMSDisclosureStatus_CanEdit]

    ALTER TABLE tblDMSDisclosureStatus
	DROP COLUMN [CanEdit]
END
GO

IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'IsSendEmail'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN
	ALTER TABLE [dbo].[tblDMSDisclosureStatus] DROP CONSTRAINT [DF_tblDMSDisclosureStatus_IsSendEmail]

    ALTER TABLE tblDMSDisclosureStatus
	DROP COLUMN [IsSendEmail]
END
GO


/****** Object:  Trigger [dbo].[tblDMSDisclosureStatus_DTrig]    Script Date: 9/13/2023 12:10:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER TRIGGER [dbo].[tblDMSDisclosureStatus_DTrig]
ON [dbo].[tblDMSDisclosureStatus]
FOR DELETE AS
BEGIN
  IF EXISTS(SELECT 1 FROM deleted d where d.CPIDiscStatus=1)
   BEGIN
    ROLLBACK;
    RAISERROR('Cannot delete record marked as CPI Status',16,1);
   END

END
GO

ALTER TABLE [dbo].[tblDMSDisclosureStatus] ENABLE TRIGGER [tblDMSDisclosureStatus_DTrig]
GO


IF (OBJECT_ID(N'[dbo].[tblDMSDisclosureStatus_U_Trig]') IS NOT NULL)
BEGIN
      DROP TRIGGER [dbo].[tblDMSDisclosureStatus_U_Trig]
END
GO

/****** Object:  Trigger [dbo].[tblDMSDisclosureStatus_IU_Trig]    Script Date: 9/13/2023 12:25:56 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[tblDMSDisclosureStatus_IU_Trig]
ON [dbo].[tblDMSDisclosureStatus]
FOR INSERT,UPDATE AS
Begin	

   Set Nocount On;	

	--Clear IsDefault for other statuses
	IF EXISTS (SELECT 1 FROM inserted i WHERE i.IsDefault = 1)
	BEGIN
		UPDATE tblDMSDisclosureStatus
		SET IsDefault = 0
		WHERE DisclosureStatusId NOT IN (SELECT DisclosureStatusId FROM inserted)
	END

End
GO

ALTER TABLE [dbo].[tblDMSDisclosureStatus] ENABLE TRIGGER [tblDMSDisclosureStatus_IU_Trig]
GO



IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DisclosureStatus'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN
	ALTER TABLE [dbo].[tblDMSDisclosure] DROP CONSTRAINT [DF_tblDMSDisclosure_DisclosureStatus]

    ALTER TABLE tblDMSDisclosure
	ALTER COLUMN [DisclosureStatus] [nvarchar](20) NOT NULL
	
	ALTER TABLE [dbo].[tblDMSDisclosure] ADD CONSTRAINT [DF_tblDMSDisclosure_DisclosureStatus]  DEFAULT ('Draft') FOR [DisclosureStatus]
END
GO

IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.REFERENTIAL_CONSTRAINTS 
		WHERE CONSTRAINT_NAME='FK_tblDMSDisclosure_tblDMSDisclosureStatus')
BEGIN
	ALTER TABLE [dbo].[tblDMSDisclosure]  WITH CHECK ADD  CONSTRAINT [FK_tblDMSDisclosure_tblDMSDisclosureStatus] FOREIGN KEY([DisclosureStatus])
	REFERENCES [dbo].[tblDMSDisclosureStatus] ([DisclosureStatus])

	ALTER TABLE [dbo].[tblDMSDisclosure] CHECK CONSTRAINT [FK_tblDMSDisclosure_tblDMSDisclosureStatus]
END
GO
/* ty 20230913 */

/* ronald 09132023*/
--DROP CONSTRAINT
DECLARE @Command  nvarchar(1000)
SELECT @Command = 'IF OBJECT_ID(''[' + d.name + ']'', ''D'') IS NOT NULL BEGIN ALTER TABLE dbo.[tblLetLogDtl] DROP CONSTRAINT [' + d.name + '] END'
FROM sys.tables t
INNER JOIN sys.default_constraints d on d.parent_object_id = t.object_id
INNER JOIN sys.columns c on c.object_id = t.object_id and c.column_id = d.parent_column_id
WHERE t.name = 'tblLetLogDtl' AND t.schema_id = schema_id('dbo') AND c.name = 'SentToDocuSign'

EXEC (@Command)
GO

IF EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SentToDocuSign' AND Object_ID = Object_ID(N'dbo.tblLetLogDtl'))
BEGIN
   --ALTER TABLE tblLetLogDtl DROP CONSTRAINT DF__tblLetLog__SentT__59F5CC40; 

    ALTER TABLE tblLetLogDtl
	drop column SentToDocuSign
END
go

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[procSysDocsOut] (
	  @SystemType varchar(100) = null, 
      @DocumentCode varchar(5) = null, 
      @DataKey varchar(20) = null, 
      @DataKeyValue int = null,
      @LogId int = null 
	  )

AS Begin
	Set NoCount On

	Declare @sql varchar(Max)
	Declare @ScreenCode varchar(5)

	Set @DocumentCode = IsNull(@DocumentCode, 'All')
		
	If (object_id('tempdb..#LogTmp') Is Not Null) Drop Table #LogTmp;
	Create Table #LogTmp (DocumentCode varchar(20), DocumentType varchar(50), DocLogId int, Document nvarchar(2000), GeneratedOn datetime, GeneratedBy varchar(20),
	                      ScreenCode varchar(5),RecKey int,ItemId nvarchar(250),LogFile varchar(255),ForSignature bit,SentToDocuSign bit,  SignatureQESetupId int,
						  SystemType varchar(1),SignatureCompleted bit,EnvelopeId nvarchar(255),SignerName nvarchar(100),SignerEmail nvarchar(500),SignerAnchorCode nvarchar(20),
						  SignatureReviewed bit);

	
	Select @ScreenCode = case @DataKey when 'InvId' then 'Inv' when 'AppId' then 'CA' when 'TmkId' then 'Tmk' when 'MatId' then 'GM' when 'ActId' then 'Act' when 'CostTrackId' then 'Cost' end;

	If @DocumentCode = 'All' Or @DocumentCode = 'QE'
	Begin
		Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId) 
		Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,@ScreenCode,@DataKeyValue,ItemId
		From tblQELog 
		Where SystemType = @systemtype AND DataKey = @DataKey AND DataKeyValue = @DataKeyValue

		If (@DataKey='ActId')
		Begin
		       If @SystemType='P' 
			   Begin
			     Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblPatDueDate dd Inner Join tblPatActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
				 
				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationId' and DataKeyValue In(Select DelegationId From tblPatDueDateDelegation ddd Inner Join tblPatDueDate dd on dd.DdID=ddd.DdId Inner Join tblPatActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
                End
                Else If @SystemType='T'
				Begin
			     Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblTmkDueDate dd Inner Join tblTmkActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)

 				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationId' and DataKeyValue In(Select DelegationId From tblTmkDueDateDelegation ddd Inner Join tblTmkDueDate dd on dd.DdID=ddd.DdId Inner Join tblTmkActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
			    End
				Else If @SystemType='G'
				Begin
			      Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			      Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			      Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblGMDueDate dd Inner Join tblGMActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)

   				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationId' and DataKeyValue In(Select DelegationId From tblGMDueDateDelegation ddd Inner Join tblGMDueDate dd on dd.DdID=ddd.DdId Inner Join tblGMActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)

                End
		End

		If (@DataKey='AppId')
			Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId) 
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Inv',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='InvId' and DataKeyValue In(Select InvId From tblPatCountryApplication Where AppId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='ActId' and DataKeyValue In(Select ActId From tblPatActionDue Where AppId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblPatDueDate dd Inner Join tblPatActionDue ad On ad.ActId=dd.ActId Where ad.AppId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Cost',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblPatCostTracking Where AppId=@DataKeyValue)

		Else If (@DataKey='TmkId')
			Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='ActId' and DataKeyValue In(Select ActId From tblTmkActionDue Where TmkId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblTmkDueDate dd Inner Join tblTmkActionDue ad On ad.ActId=dd.ActId Where ad.TmkId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Cost',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblTmkCostTracking Where TmkId=@DataKeyValue)

		Else If (@DataKey='MatId')
			Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='ActId' and DataKeyValue In(Select ActId From tblGMActionDue Where MatId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblGMDueDate dd Inner Join tblGMActionDue ad On ad.ActId=dd.ActId Where ad.MatId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Cost',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblGMCostTracking Where MatId=@DataKeyValue)


	End
		
	If @DocumentCode = 'All' Or @DocumentCode = 'Let'     
	Begin
	    Declare @IsESignatureOn bit=0 

		If Exists(Select 1 From tblPubOptions where OptionKey='General' and OptionSubkey='IsESignatureOn' and OptionValue in('yes','true','1'))
		   Set @IsESignatureOn=1

		Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed) 
		Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,@ScreenCode,@DataKeyValue,main.ItemId,
		  case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
		  main.SignatureReviewed
		From tblLetLog AS main INNER JOIN
		        tblLetMain s on s.LetId=main.LetId INNER JOIN
				tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
                tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
		Where main.SystemType = @systemtype AND main.DataKey = @DataKey AND dtl.DataKeyValue = @DataKeyValue

		If (@DataKey='AppId')
		    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Inv',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='InvId' and dtl.DataKeyValue In(Select InvId From tblPatCountryApplication Where AppId=@DataKeyValue)				
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='ActId' and DataKeyValue In(Select ActId From tblPatActionDue Where AppId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblPatCostTracking Where AppId=@DataKeyValue)

		Else If (@DataKey='TmkId')
		    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed) 
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='ActId' and DataKeyValue In(Select ActId From tblTmkActionDue Where TmkId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblTmkCostTracking Where TmkId=@DataKeyValue)

		Else If (@DataKey='MatId')
		    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed) 
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='ActId' and DataKeyValue In(Select ActId From tblGMActionDue Where MatId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblGMCostTracking Where MatId=@DataKeyValue)

	End
    If Exists(Select 1 From tblPubOptions Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes') 
	Begin
	  	If @DocumentCode = 'All' Or @DocumentCode = 'EFS'
		Begin
					Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,LogFile,
					 ForSignature,SignatureQESetupId,SentToDocuSign,SystemType,SignatureCompleted,EnvelopeId,SignerAnchorCode, SignatureReviewed) 
					Select 'EFS', 'Electronic Forms', logMain.EfsLogId, 
							 Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
							 logMain.GenDate, logMain.GenBy,@ScreenCode,@DataKeyValue,logMain.ItemId,logMain.EfsFile,
							 efs.ForSignature,efs.SignatureQESetupId,logMain.SentToDocuSign,logMain.SystemType,logMain.SignatureCompleted,logMain.EnvelopeId,
							 efs.AnchorCode, logMain.SignatureReviewed
								From tblEFS_Log AS logMain LEFT OUTER JOIN
									  tblDoc_LogLookup AS logLookup ON logMain.LogEfsDocId = logLookup.CodeId LEFT JOIN
									  tblEFS efs on efs.DocDesc=logLookup.CodeDesc
									Where (logMain.SystemType = @SystemType) AND (logMain.DataKey = @DataKey) AND (logMain.DataKeyValue = @DataKeyValue) 
                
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
					From #LogTmp tmp Inner Join tblEFS_Log logMain With (NoLock) on logMain.EfsLogId=tmp.DocLogId 
					Inner Join tblPatCountryApplication ca With (NoLock) on ca.AppId=logMain.DataKeyValue 
					Inner Join tblPatInvention inv With (NoLock) on ca.InvId=inv.InvId
					Left Join tblAttorney as atty1 With (NoLock) On inv.Attorney1Id = atty1.AttorneyId
					Left Join tblAttorney as atty2 With (NoLock) On inv.Attorney2Id = atty2.AttorneyId
					Left Join tblAttorney as atty3 With (NoLock) On inv.Attorney3Id = atty3.AttorneyId
					Left Join tblAttorney as atty4 With (NoLock) On inv.Attorney4Id = atty4.AttorneyId
					Left Join tblAttorney as atty5 With (NoLock) On inv.Attorney5Id = atty5.AttorneyId
					Where tmp.DocumentCode='EFS'

       End
	End

	--Reminders begin
	Declare @UserName nvarchar(256) = Cast(SESSION_CONTEXT(N'UserName') as nvarchar(256))
	Declare @ShowReminders bit = Coalesce((Select 1 From tblPubOptions Where OptionKey = 'General' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), Cast(0 as bit))

	If @DocumentCode = 'All' Or @DocumentCode = 'REM'
	Begin
		If Coalesce((Select 1 From tblPubOptions Where OptionKey = 'AMS' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), @ShowReminders) = 1 And @SystemType='A' And
		Exists(Select 1 From tblCPiSystems Where Id = 'AMS' And IsEnabled = 1) And
		Exists(Select Top 1 1 From tblCPiUsers u Left Outer Join tblCPiUserSystemRoles r On u.Id = r.UserId Where (u.UserType In (3, 99) Or r.SystemId = 'AMS') and u.Email = @UserName)
		Begin
			If @DataKey='AnnId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblAMSRemLog AS [log] Inner Join
				tblAMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblAMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.CPIClient Inner Join
				tblAMSDue due On logDue.DueID = due.DueID 
				WHERE due.AnnID=@DataKeyValue
			Else If @DataKey='DueId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblAMSRemLog AS [log] Inner Join
				tblAMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblAMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.CPIClient
				WHERE logDue.DueID=@DataKeyValue
		End
		
		If Coalesce((Select 1 From tblPubOptions Where OptionKey = 'FF' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), @ShowReminders) = 1 And @SystemType='P' And
		Exists(Select 1 From tblCPiSystems Where Id = 'ForeignFiling' And IsEnabled = 1) And
		Exists(Select Top 1 1 From tblCPiUsers u Left Outer Join tblCPiUserSystemRoles r On u.Id = r.UserId Where (u.UserType In (3, 99) Or r.SystemId = 'ForeignFiling') and u.Email = @UserName)
		Begin
			If @DataKey='InvId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblFFRemLog AS [log] Inner Join
				tblFFRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblFFRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblPatDueDate patDue On logDue.DueID = patDue.DDId Inner Join
				tblPatActionDue patAct On patDue.ActId = patAct.ActId Inner Join
				tblPatCountryApplication patApp On patAct.AppId = patApp.AppId
				WHERE patApp.InvId=@DataKeyValue
			Else If @DataKey='AppId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblFFRemLog AS [log] Inner Join
				tblFFRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblFFRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblPatDueDate patDue On logDue.DueID = patDue.DDId Inner Join
				tblPatActionDue patAct On patDue.ActId = patAct.ActId
				WHERE patAct.AppId=@DataKeyValue
			Else If @DataKey='ActId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblFFRemLog AS [log] Inner Join
				tblFFRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblFFRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblPatDueDate patDue On logDue.DueID = patDue.DDId
				WHERE patDue.ActId=@DataKeyValue
		End
		
		If Coalesce((Select 1 From tblPubOptions Where OptionKey = 'RMS' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), @ShowReminders) = 1 And @SystemType='T' And
		Exists(Select 1 From tblCPiSystems Where Id = 'RMS' And IsEnabled = 1) And
		Exists(Select Top 1 1 From tblCPiUsers u Left Outer Join tblCPiUserSystemRoles r On u.Id = r.UserId Where (u.UserType In (3, 99) Or r.SystemId = 'RMS') and u.Email = @UserName)
		Begin
			If @DataKey='TmkId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblRMSRemLog AS [log] Inner Join
				tblRMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblRMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblTmkDueDate tmkDue On logDue.DueID = tmkDue.DDId Inner Join
				tblTmkActionDue tmkAct On tmkDue.ActId = tmkAct.ActId
				WHERE tmkAct.TmkId=@DataKeyValue
			Else If @DataKey='ActId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblRMSRemLog AS [log] Inner Join
				tblRMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblRMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblTmkDueDate tmkDue On logDue.DueID = tmkDue.DDId
				WHERE tmkDue.ActId=@DataKeyValue
		End
	End
	--Reminders end
		
	Set @sql = 'Select DocumentCode, DocumentType, DocLogId, Document + case when LogFile like ''%Signed.pdf'' then ''-Signed'' else '''' end as Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,LogFile,
	            cast(case when isnull(ForSignature,0)=1 and LogFile like ''%Signed.pdf'' then 0 else isnull(ForSignature,0) end as bit)  as ForSignature,
	            isnull(SentToDocuSign,0) as SentToDocuSign,isnull(SignatureQESetupId,0) as SignatureQESetupId, SystemType,isnull(SignatureCompleted,0) as SignatureCompleted,EnvelopeId,
				SignerName,SignerEmail, SignerAnchorCode, isnull(SignatureReviewed,0) as SignatureReviewed From #LogTmp Order By GeneratedOn DESC'

	Exec (@sql)

End
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedFileName' AND Object_ID = Object_ID(N'dbo.tblLetLog'))
BEGIN
    ALTER TABLE tblLetLog
	ADD  SignedFileName nvarchar(250)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedFileName' AND Object_ID = Object_ID(N'dbo.tblEFS_Log'))
BEGIN
    ALTER TABLE tblEFS_Log
	ADD  SignedFileName nvarchar(250)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedDocDriveItemId' AND Object_ID = Object_ID(N'dbo.tblLetLog'))
BEGIN
    ALTER TABLE tblLetLog
	ADD  [SignedDocDriveItemId] [nvarchar](255) NULL
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedDocDriveItemId' AND Object_ID = Object_ID(N'dbo.tblEFS_Log'))
BEGIN
    ALTER TABLE tblEFS_Log
	ADD  [SignedDocDriveItemId] [nvarchar](255) NULL
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedLetLogId' AND Object_ID = Object_ID(N'dbo.tblLetLog'))
BEGIN
    ALTER TABLE tblLetLog
	ADD  SignedLetLogId int
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SignedEfsLogId' AND Object_ID = Object_ID(N'dbo.tblEFS_Log'))
BEGIN
    ALTER TABLE tblEFS_Log
	ADD  SignedEfsLogId int
END
go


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
      SignerAnchorCode varchar(20)
	 )

	 --documents uploaded
     If exists(Select 1 from tblPubOptions Where OptionSubkey='IsSharePointIntegrationOn' and OptionValue in('yes','true','1')) 
       Insert Into #SignatureReview(DocId, SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
	   QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedDocDriveItemId,SignedFileName)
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
			SignedDocDriveItemId,SignedFileName
			From tblSharePointFileSignature Where SystemTypeCode=@SystemType
     Else

	      Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,FileId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName)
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
			s.EnvelopeId,s.SignatureCompleted, cast(case when s.EnvelopeId > '' then 1 else 0 end as bit),f2.UserFileName
			From tblDocFileSignature s Inner Join tblDocFile f on f.FileId=s.FileId
			Left Join tblDocFile f2 on f2.FileId=s.SignedDocFileId
			Where  SystemType=@SystemType

	  --letter log
	  Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocumentCode,DocLogId,SignedDocDriveItemId)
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
			'Let' as DocumentCode,l.LetLogId,l.SignedDocDriveItemId
			From tblLetLog l
			Inner Join (select ScreenId, substring(ScreenCode,1, charindex('-',ScreenCode,1)-1)  as ScreenCode from tblSysScreen where FeatureType='Let') s  on s.ScreenId=l.ScreenId
			Inner Join tblLetLogDtl AS dtl ON l.LetLogId = dtl.LetLogId
			Inner Join tblLetMain m on m.LetId=l.LetId 
			Where  m.ForSignature=1 and l.SystemType=@SystemType and LetFile not like '%-Signed.pdf'

      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase,RoleLink='PI,'+ cast(ca.InvId as varchar(max)) + '|PC,' + cast(ca.AppId as varchar(max)) From #SignatureReview s 
	  Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

	  --EFS log
	  Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocumentCode,DocLogId,SignedDocDriveItemId,SignerAnchorCode)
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
			'EFS' as DocumentCode,l.EfsLogId,l.SignedDocDriveItemId,efs.AnchorCode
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
		  t.SignedFileName,t.SignedDocDriveItemId,t.DocLogId,t.DocumentCode,t.SignerName,t.SignerEmail,t.SignerAnchorCode
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 
		  Where 
		  (@DisplayType='RV' and t.SignatureReviewed <> 1) or  
		  (@DisplayType='SD' and t.SignatureReviewed = 1 and (t.EnvelopeId='' or t.EnvelopeId is null)) or  
          (@DisplayType='ST' and t.SignatureReviewed = 1 and (t.EnvelopeId > '') and t.SignatureCompleted <> 1) or  
		  (@DisplayType='C' and t.SignatureCompleted = 1)

 End
go

/* ronald 09132023 end */

/* ronald 09142023*/
ALTER PROC [dbo].[procSysEFSLog] ( 
		 @SystemType varchar(100)
		, @EfsDocId int 
		, @DataKey varchar(20)
		, @DataKeyValue int
		, @EfsFileName varchar(50) = ''
		, @GenBy varchar(20) 
		, @PageNo int 
		, @PageCount int 
		, @ItemId nvarchar(250)
		, @Signatory varchar(10)

) 
AS Begin
   Set NoCount On
	
	Declare @DocDesc varchar(100), @LogEfsDocId int
	Declare @ModuleId int
	Declare @GenDate datetime
	Declare @LetLogId int
	Declare @SignatureReviewed bit=0
	
	Select @DocDesc = DocDesc, @ModuleId = ModuleId
				From dbo.tblEFS Where EfsDocId = @EfsDocId
	
	-- qe setup name (keep in a log lookup in case main entry gets deleted)
	If Not Exists (Select CodeId From tblDoc_LogLookup Where CodeDesc = @DocDesc)
		Insert Into tblDoc_LogLookup ( CodeDesc ) Values ( @DocDesc )
				
	Select @LogEfsDocId = CodeId 
		From tblDoc_LogLookup Where CodeDesc = @DocDesc

    if exists(select 1 from tblPuboptions Where OptionKey='General' and OptionSubkey='IsESignatureOn' And OptionValue in ('yes','true','1')) and 
       not exists(select 1 from tblPuboptions Where OptionKey='General' and OptionSubkey='IsESignatureReviewOn' And OptionValue in ('yes','true','1'))
       Set @SignatureReviewed=1;

	-- main log
	Set @GenDate = getdate()
	Insert Into tblEFS_Log ( SystemType, ModuleId, LogEfsDocId, EfsFile, DataKey, DataKeyValue, PageNo, [PageCount], GenDate, GenBy,ItemId,Signatory,SignatureReviewed) 
		Values ( @SystemType, @ModuleId, @LogEfsDocId, @EfsFileName, @DataKey, @DataKeyValue, @PageNo, @PageCount, @GenDate, @GenBy,@ItemId,@Signatory,@SignatureReviewed )

End
go

ALTER   Procedure [dbo].[procLet_Log]
	(  
      @SessionId bigint = 0,
      @SystemType varchar(1), 
      @LetId int = 0,
      @LetFile varchar(50) = null,
	  @GenBy varchar(20) = null,
	  @LetLogId int output
	)

AS Begin
	Set NoCount On
	
	Declare @LetName varchar(50), @LogLetId int
	Declare @CatDesc varchar(50), @LogCatId int
	Declare @ScreenId int
	Declare @DataKey varchar(20)
	Declare @GenDate datetime
	Declare @SignatureReviewed bit=0
	
	Select @LetName = main.LetName, @CatDesc = categ.LetCatDesc, @ScreenId = main.ScreenId
		From dbo.tblLetMain AS main LEFT OUTER JOIN
				dbo.tblLetCategory AS categ ON main.LetCatId = categ.LetCatID 
		Where main.LetId = @LetId
					
	Select @DataKey = DataKey 
		From tmpLet_GenLog Where SessionId = @SessionId And LetId = @LetId
					
	-- letter name (keep in a log lookup in case main entry gets deleted)
	Select @LogLetId = CodeId 
		From tblDoc_LogLookup Where CodeDesc = @LetName

	If @LogLetId Is Null Begin
		Insert Into tblDoc_LogLookup ( CodeDesc ) Values ( @LetName )
		Select @LogLetId = CodeId 
			From tblDoc_LogLookup Where CodeDesc = @LetName
	End
	
	-- category description (keep in a log lookup in case main entry gets deleted)
	if @CatDesc Is Not Null Begin
		Select @LogCatId = CodeId 
			From tblDoc_LogLookup Where CodeDesc = @CatDesc

		If @LogCatId Is Null Begin
			Insert Into tblDoc_LogLookup ( CodeDesc ) Values ( @CatDesc )
			Select @LogCatId = CodeId 
				From tblDoc_LogLookup Where CodeDesc = @CatDesc
		End
	
	End
	Else
		Set @LogCatId = 0
									
	-- entities/contacts - keep in tblLetLogEntity, in case main entry gets deleted
	-- append entities/contacts not yet in tblLetLogEntity
	Insert Into tblLetLogEntity (EntityName) 
		Select Distinct tmp.EntityName 
			From dbo.tmpLet_GenLog tmp LEFT OUTER JOIN dbo.tblLetLogEntity entityLog ON  tmp.EntityName = entityLog.EntityName
			Where tmp.SessionId = @SessionId And IsNull(tmp.EntityName,'') > '' And entityLog.LogEntityId Is Null
	Insert Into tblLetLogEntity (EntityName) 
		Select Distinct tmp.ContactName 
			From dbo.tmpLet_GenLog tmp LEFT OUTER JOIN dbo.tblLetLogEntity entityLog ON  tmp.ContactName = entityLog.EntityName
			Where tmp.SessionId = @SessionId And IsNull(tmp.ContactName,'') > '' And entityLog.LogEntityId Is Null
	-- update entity/contact logids
	Update tmp Set tmp.LogEntityId = entityLog.LogEntityId
			From dbo.tmpLet_GenLog tmp 
				INNER JOIN dbo.tblLetLogEntity entityLog ON  tmp.EntityName = entityLog.EntityName
			Where tmp.SessionId = @SessionId And IsNull(tmp.EntityName,'') > '' 
	Update tmp Set tmp.LogContactId = entityLog.LogEntityId
			From dbo.tmpLet_GenLog tmp 
				INNER JOIN dbo.tblLetLogEntity entityLog ON  tmp.ContactName = entityLog.EntityName
			Where tmp.SessionId = @SessionId And IsNull(tmp.EntityName,'') > '' 

    if exists(select 1 from tblPuboptions Where OptionKey='General' and OptionSubkey='IsESignatureOn' And OptionValue in ('yes','true','1')) and 
      not exists(select 1 from tblPuboptions Where OptionKey='General' and OptionSubkey='IsESignatureReviewOn' And OptionValue in ('yes','true','1'))
      Set @SignatureReviewed=1;

	--------------------------------
	-- Log Generated Letters
	--------------------------------
		Begin Try
			Begin Transaction
				
				-- main log
				Set @GenDate = getdate()
				Insert Into tblLetLog ( SystemType, ScreenId, LetId, LetFile, LogLetId, LogCatId, DataKey, GenDate, GenBy,SignatureReviewed ) 
					Values ( @SystemType, @ScreenId, @LetId, @LetFile, @LogLetId, @LogCatId, @DataKey, @GenDate, @GenBy,@SignatureReviewed )
				
				Set @LetLogId = scope_identity() 
			
				-- log detail
				Insert Into tblLetLogDtl ( LetLogId, DataKeyValue, EntityType, EntityId, ContactId, LogEntityId, LogContactId )
					Select @LetLogId, DataKeyValue, EntityType, EntityId, ContactId, LogEntityId, LogContactId 
						From tmpLet_GenLog Where SessionId = @SessionId And LetId = @LetId

				-- clean up log
				Delete From tmpLet_GenLog 
					Where (SessionId = @SessionId) Or (DateCreated <= DATEADD(day,-1,GETDATE()))
				Commit
		End Try
		Begin Catch
			If @@TranCount > 0 Rollback Tran
			Exec procSysRaiseError
		End Catch
			
End
go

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
	  SignedDocLogId int
	 )

	 --documents uploaded
     If exists(Select 1 from tblPubOptions Where OptionSubkey='IsSharePointIntegrationOn' and OptionValue in('yes','true','1')) 
       Insert Into #SignatureReview(DocId, SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DocLibrary,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
	   QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedDocDriveItemId,SignedFileName)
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
			SignedDocDriveItemId,SignedFileName
			From tblSharePointFileSignature Where SystemTypeCode=@SystemType
     Else

	      Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,FileId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,RoleLink,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocFileName,SignedDocFileName,DataKey)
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
			f2.DocFileName as SignedDocFileName, s.DataKey
			From tblDocFileSignature s Inner Join tblDocFile f on f.FileId=s.FileId
			Left Join tblDocFile f2 on f2.FileId=s.SignedDocFileId
			Where  SystemType=@SystemType

	  --letter log
	  Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocumentCode,DocLogId,SignedDocDriveItemId,SignedDocLogId)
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
			'Let' as DocumentCode,l.LetLogId,l.SignedDocDriveItemId,l.SignedLetLogId
			From tblLetLog l
			Inner Join (select ScreenId, substring(ScreenCode,1, charindex('-',ScreenCode,1)-1)  as ScreenCode from tblSysScreen where FeatureType='Let') s  on s.ScreenId=l.ScreenId
			Inner Join tblLetLogDtl AS dtl ON l.LetLogId = dtl.LetLogId
			Inner Join tblLetMain m on m.LetId=l.LetId 
			Where  m.ForSignature=1 and l.SystemType=@SystemType and LetFile not like '%-Signed.pdf'

      Update s Set s.CaseNumber=ca.CaseNumber, s.Country=ca.Country, s.SubCase=ca.Subcase,RoleLink='PI,'+ cast(ca.InvId as varchar(max)) + '|PC,' + cast(ca.AppId as varchar(max)) From #SignatureReview s 
	  Inner Join tblPatCountryApplication ca On ca.AppId=s.ParentId Where s.ScreenCode='CA'

	  --EFS log
	  Insert Into #SignatureReview(DocId,SystemName,Screen,Source,[FileName],UploadedBy,DateUploaded,SignatureReviewed,DriveItemId,SystemTypeCode,ScreenCode,ParentId,SignatureReviewedBy,SignatureReviewedDate,
		  QESetupId,EnvelopeId,SignatureCompleted,SentToDocuSign,SignedFileName,DocumentCode,DocLogId,SignedDocDriveItemId,SignerAnchorCode,SignedDocLogId)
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
			'EFS' as DocumentCode,l.EfsLogId,l.SignedDocDriveItemId,efs.AnchorCode,l.SignedEfsLogId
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
		  t.DataKey,t.SignedDocLogId
		  From #SignatureReview t Left Join tblQEMain qe on t.QESetupId=qe.QESetupId 
		  Where 
		  (@DisplayType='RV' and t.SignatureReviewed <> 1) or  
		  (@DisplayType='SD' and t.SignatureReviewed = 1 and (t.EnvelopeId='' or t.EnvelopeId is null)) or  
          (@DisplayType='ST' and t.SignatureReviewed = 1 and (t.EnvelopeId > '') and t.SignatureCompleted <> 1) or  
		  (@DisplayType='C' and t.SignatureCompleted = 1)

 End
go
/* ronald 09142023 end */

DECLARE @ReleaseDate varchar(10) = '2023-09-15'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO

/* Yi 20230918 */

If(NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsInventionProductOn'))
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('PMS', 'IsInventionProductOn', 'no', 'yes/no? has invention level product?')
END
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
DROP TABLE IF EXISTS [dbo].[tblPatProductInv]
GO
CREATE TABLE [dbo].[tblPatProductInv](
	[Id] [int] IDENTITY(1,1) NOT NULL,
	[ProductId] [int] NULL,
	[InvId] [int] NOT NULL,
	[OrderOfEntry] [int] NOT NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatProductInv] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
ALTER TABLE [dbo].[tblPatProductInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatProductInv_tblPatInvention] FOREIGN KEY([InvId])
REFERENCES [dbo].[tblPatInvention] ([InvId])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[tblPatProductInv] CHECK CONSTRAINT [FK_tblPatProductInv_tblPatInvention]
GO
ALTER TABLE [dbo].[tblPatProductInv]  WITH CHECK ADD  CONSTRAINT [FK_tblPatProductInv_tblPrdProduct] FOREIGN KEY([ProductId])
REFERENCES [dbo].[tblPrdProduct] ([ProductId])
GO
ALTER TABLE [dbo].[tblPatProductInv] CHECK CONSTRAINT [FK_tblPatProductInv_tblPrdProduct]
GO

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
	@CopyProducts bit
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

	If @CopyImages=1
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

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch

GO

ALTER TRIGGER [dbo].[tblPatCountryApplication_I_Trig]
ON [dbo].[tblPatCountryApplication]
FOR INSERT AS
Begin	

    Set Nocount On;

	Update ca
	Set  ca.PMSID=[dbo].[fnDefaultCPiID](getdate(), CAST(RAND(CAST(NEWID() AS VARBINARY))*50652 AS INT),ca.AppId)
	From tblPatCountryApplication ca
	Inner Join inserted ON inserted.AppId =ca.AppId
	Where ca.PMSID is null or ca.PMSID=''

	--defaults
	Update ca Set  ca.AppTitle = inv.InvTitle From tblPatCountryApplication ca	Inner Join inserted ON inserted.AppId =ca.AppId
	Inner join tblPatInvention inv on inv.InvId=ca.InvId Where ca.AppTitle is null or ca.AppTitle = ''
	
	Update ca Set  ca.AgentId = cl.DefaultAgent From tblPatCountryApplication ca	Inner Join inserted ON inserted.AppId =ca.AppId
	Inner join tblPatCountryLaw cl on cl.Country=ca.Country and cl.CaseType=ca.CaseType
	Where ca.AgentId is null or ca.AgentId=0

	Insert into tblPatInventorApp (AppId, InventorId, OrderOfEntry, Remarks,IsApplicant,CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	Select inserted.AppId,invtr.InventorId, invtr.OrderOfEntry, invtr.Remarks,invtr.IsApplicant,inserted.CreatedBy, inserted.CreatedBy, inserted.DateCreated, inserted.DateCreated
	From inserted 	Inner join tblPatInventorInv invtr On inserted.InvId =invtr.InvId

	Insert into tblPatOwnerApp (AppId, OwnerId, OrderOfEntry, Remarks,IsApplicant, [Percentage], CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	Select inserted.AppId,owr.OwnerId, owr.OrderOfEntry, owr.Remarks,owr.IsApplicant, owr.[Percentage], inserted.CreatedBy, inserted.CreatedBy, inserted.DateCreated, inserted.DateCreated
	From inserted 	Inner join tblPatOwnerInv owr On inserted.InvId =owr.InvId

	IF EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsInventionProductOn' AND OptionValue = 'yes')
	INSERT INTO tblPatProduct (AppId, ProductId, OrderOfEntry, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT inserted.Appid, ProductId, OrderOfEntry, inserted.CreatedBy, inserted.UpdatedBy, inserted.DateCreated, inserted.LastUpdate
	FROM inserted INNER JOIN tblPatProductInv prd ON inserted.InvId = prd.InvId

End
GO
/* Yi 20230918 end */

/* ronald 09192023*/
IF  not EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatDueDateExtension]') AND type in (N'U'))
begin
	CREATE TABLE [dbo].[tblPatDueDateExtension](
		[ExtensionId] [int] IDENTITY(1,1) NOT NULL,
		[DDId] [int] NOT NULL,
		ExtendDay int,
		ExtendWeek int,
		ExtendMonth int,
		RepeatInterval int,
		RepeatRecurrence [nvarchar](1),
		RepeatOnDay int,
		StopIndicator [nvarchar](1),
		StopDate [datetime2](7) NULL,
		StopAfterCount int,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblPatDueDateExtension] PRIMARY KEY CLUSTERED 
	(
		[ExtensionId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] 

	ALTER TABLE [dbo].[tblPatDueDateExtension]  WITH CHECK ADD  CONSTRAINT [FK_tblPatDueDateExtension_tblPatDueDate] FOREIGN KEY([DDId])
	REFERENCES [dbo].[tblPatDueDate] ([DDId])
	ON DELETE CASCADE

	ALTER TABLE [dbo].[tblPatDueDateExtension] CHECK CONSTRAINT [FK_tblPatDueDateExtension_tblPatDueDate]

end
go

IF  not EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblTmkDueDateExtension]') AND type in (N'U'))
begin
	CREATE TABLE [dbo].[tblTmkDueDateExtension](
		[ExtensionId] [int] IDENTITY(1,1) NOT NULL,
		[DDId] [int] NOT NULL,
		ExtendDay int,
		ExtendWeek int,
		ExtendMonth int,
		RepeatInterval int,
		RepeatRecurrence [nvarchar](1),
		RepeatOnDay int,
		StopIndicator [nvarchar](1),
		StopDate [datetime2](7) NULL,
		StopAfterCount int,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblTmkDueDateExtension] PRIMARY KEY CLUSTERED 
	(
		[ExtensionId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] 

	ALTER TABLE [dbo].[tblTmkDueDateExtension]  WITH CHECK ADD  CONSTRAINT [FK_tblTmkDueDateExtension_tblTmkDueDate] FOREIGN KEY([DDId])
	REFERENCES [dbo].[tblTmkDueDate] ([DDId])
	ON DELETE CASCADE

	ALTER TABLE [dbo].[tblTmkDueDateExtension] CHECK CONSTRAINT [FK_tblTmkDueDateExtension_tblTmkDueDate]

end
go
IF  not EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblGMDueDateExtension]') AND type in (N'U'))
begin
	CREATE TABLE [dbo].[tblGMDueDateExtension](
		[ExtensionId] [int] IDENTITY(1,1) NOT NULL,
		[DDId] [int] NOT NULL,
		ExtendDay int,
		ExtendWeek int,
		ExtendMonth int,
		RepeatInterval int,
		RepeatRecurrence [nvarchar](1),
		RepeatOnDay int,
		StopIndicator [nvarchar](1),
		StopDate [datetime2](7) NULL,
		StopAfterCount int,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblGMDueDateExtension] PRIMARY KEY CLUSTERED 
	(
		[ExtensionId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] 

	ALTER TABLE [dbo].[tblGMDueDateExtension]  WITH CHECK ADD  CONSTRAINT [FK_tblGMDueDateExtension_tblGMDueDate] FOREIGN KEY([DDId])
	REFERENCES [dbo].[tblGMDueDate] ([DDId])
	ON DELETE CASCADE

	ALTER TABLE [dbo].[tblGMDueDateExtension] CHECK CONSTRAINT [FK_tblGMDueDateExtension_tblGMDueDate]

end
go
IF  not EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDMSDueDateExtension]') AND type in (N'U'))
begin
	CREATE TABLE [dbo].[tblDMSDueDateExtension](
		[ExtensionId] [int] IDENTITY(1,1) NOT NULL,
		[DDId] [int] NOT NULL,
		ExtendDay int,
		ExtendWeek int,
		ExtendMonth int,
		RepeatInterval int,
		RepeatRecurrence [nvarchar](1),
		RepeatOnDay int,
		StopIndicator [nvarchar](1),
		StopDate [datetime2](7) NULL,
		StopAfterCount int,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL,
		[tStamp] [timestamp] NULL,
	 CONSTRAINT [PK_tblDMSDueDateExtension] PRIMARY KEY CLUSTERED 
	(
		[ExtensionId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] 

	ALTER TABLE [dbo].[tblDMSDueDateExtension]  WITH CHECK ADD  CONSTRAINT [FK_tblDMSDueDateExtension_tblDMSDueDate] FOREIGN KEY([DDId])
	REFERENCES [dbo].[tblDMSDueDate] ([DDId])
	ON DELETE CASCADE

	ALTER TABLE [dbo].[tblDMSDueDateExtension] CHECK CONSTRAINT [FK_tblDMSDueDateExtension_tblDMSDueDate]

end
go


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DueDateExtendDay' AND Object_ID = Object_ID(N'dbo.tblClient'))
BEGIN
    ALTER TABLE tblClient
	ADD DueDateExtendDay int,
		DueDateExtendWeek int,
		DueDateExtendMonth int,
		DueDateExtendRepeatInterval int,
		DueDateExtendRepeatRecurrence [nvarchar](1),
		DueDateExtendRepeatOnDay int,
		DueDateExtendStopIndicator [nvarchar](1),
		DueDateExtendStopDate [datetime2](7) NULL,
		DueDateExtendStopAfterCount int 
END
go

/* ronald 09192023 end*/

/* ronald 09212023*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'ActiveSwitch' AND Object_ID = Object_ID(N'dbo.tblDeDocketInstruction'))
BEGIN
    ALTER TABLE tblDeDocketInstruction
	ADD ActiveSwitch bit not null default 0,
	CloseDeadlineWith varchar(1) not null default 'D'
END
go
update tblDeDocketInstruction set activeswitch=1 where instruction not in('abandon')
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
	If @CopyImages=1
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
	    From tblPatIDSRelatedCases WHERE (AppId=@OldAppId)
           
        Insert Into tblPatAppNonPatLiterature(AppId,NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,CreatedBy,UpdatedBy,DateCreated,LastUpdate,DataSource)
        Select @NewAppId, NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,@CreatedBy, @CreatedBy,getdate(),getdate(),DataSource
	   	From tblPatAppNonPatLiterature WHERE (AppId=@OldAppId)           
	END

	If @CopyRelatedCases=1
	Begin
	   Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, rc.RelatedAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatAppRelatedCases rc WHERE (AppId=@OldAppId)

	   Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select rc.AppId, @NewAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatAppRelatedCases rc WHERE (RelatedAppID=@OldAppId)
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

If(NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsRelatedCasesMassCopyOn'))
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('PMS', 'IsRelatedCasesMassCopyOn', 'yes', 'yes/no? has related cases mass copy?')
END
GO

If(NOT EXISTS(SELECT 1 FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsIDSMassCopyOn'))
BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('PMS', 'IsIDSMassCopyOn', 'yes', 'yes/no? has IDS mass copy?')
END
GO


CREATE or alter PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
   @AppId int=0,
   @InvId int=0,
   @CreatedBy nvarchar(20)
)
As	
Begin

    --add newly added family member
    Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
    Select ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() 
	from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
    Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, i2.FamilyNumber, i2.CaseNumber From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
	    Where (ca2.AppId=@AppId or ca2.InvId=@InvId)
	    And (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> f.AppId
    And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
    And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)

	 --add existing members to newly added (not necessary because of the relationship? -  appid and relatedappid (will double on screen display))
	--Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
 --   Select f.AppId, ca.AppId as RelatedAppId, ca.CaseNumber, ca.Country,ca.Subcase, ca.PatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() 
	--from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
 --   Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, i2.FamilyNumber, i2.CaseNumber From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId Where ca2.AppId=@AppId
	--    And (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> @AppId
 --    And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=@AppId and rc2.RelatedAppId=ca.AppId)



End
Go

/* ronald 09212023 end*/


DECLARE @ReleaseDate varchar(10) = '2023-09-22'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO