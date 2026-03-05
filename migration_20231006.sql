/* ty 20231002 */

/****** Object:  StoredProcedure [dbo].[procPatCostEstimatorUpdate]    Script Date: 10/2/2023 9:58:39 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER     PROCEDURE [dbo].[procPatCostEstimatorUpdate]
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
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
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
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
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
		WHERE cost.CPICost = 1 AND cost.CostType = law.CostType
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



/****** Object:  StoredProcedure [dbo].[procTmkCostEstimatorUpdate]    Script Date: 10/2/2023 9:57:22 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER   PROCEDURE [dbo].[procTmkCostEstimatorUpdate]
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
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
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
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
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

/* ty 20231002 */

/* ronald 10032023*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
   @InvId int=0,
   @CopyIDS bit=1,
   @Ids as TVP_AppInvId readonly,
   
   @CreatedBy nvarchar(20)
)
As	
Begin
    Declare @Priorities as Table(InvId int,Country varchar(5),AppNumber nvarchar(20),FilDate datetime2(7))
	Declare @Tmp as Table(AppId int,RelatedAppId int, RelatedCaseNumber varchar(25), RelatedCountry varchar(5),RelatedSubCase nvarchar(8), 
	       RelatedPatNumber nvarchar(20),RelatedPubNumber nvarchar(20),RelatedActiveSwitch bit, ActiveSwitch bit,RelatedCaseType varchar(3),CaseType varchar(3),Country varchar(5))

    Declare @CurrentDate datetime,@BaseDate datetime
	Declare @ActionRemarks as nvarchar(1000)
	Declare @IDSRemarks as nvarchar(1000)

	Set @ActionRemarks = 'This action was auto-added as a result of family record creation - {CaseNumber} {Country} {Subcase}'
	Set @IDSRemarks = 'This reference was auto-added as a result of family record creation'

	Set @CurrentDate = getdate()
	Set @BaseDate = Cast(@CurrentDate AS Date) 

    --add newly added family member to existing records (based on casenumber or family number)
	If (@InvId=0)
	Begin
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country 
		from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
		Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber,ca2.PubNumber, ca2.CaseType, i2.FamilyNumber, i2.CaseNumber,rst.ActiveSwitch From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
		    Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
			Inner Join  @Ids i3 on i3.AppId=ca2.AppId and i3.InvId=ca2.InvId
			Where (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> f.AppId
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
		
		Insert Into @Priorities(InvId,Country,AppNumber,FilDate)
        Select  InvId,Country,AppNumber,FilDate From tblPatPriority Where InvID In(Select InvId From @Ids)

    End
	Else
	Begin
	   Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
       Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
	          from tblPatCountryApplication ca  Inner Join tblPatInvention i on i.invid=ca.InvId
			  Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
         Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.PubNumber,ca2.CaseType,i2.FamilyNumber, i2.CaseNumber,rst.ActiveSwitch From tblPatInvention i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId 
		   Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
	       Where (ca2.InvId=@InvId) And (i2.CaseNumber=i.CaseNumber Or (i2.FamilyNumber=i.FamilyNumber and i2.FamilyNumber > '')) ) f Where ca.AppId <> f.AppId
        And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
        And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)

		Insert Into @Priorities(InvId,Country,AppNumber,FilDate)
        Select  InvId,Country,AppNumber,FilDate From tblPatPriority Where InvID=@InvId
    End

    Declare @Continue bit=1
    While (@Continue=1)
    Begin
      Insert Into @Priorities(InvId,Country,AppNumber,FilDate) 
	  Select p2.InvId,p2.Country,p2.AppNumber,p2.FilDate  From tblPatPriority p2
		  Inner Join 
	      (Select p1.InvId From tblPatPriority p1 
		  Inner Join @Priorities prio On p1.Country=prio.Country and p1.AppNumber=prio.AppNumber 
		  Where  (p1.FilDate=prio.FilDate or (p1.FilDate is null and prio.FilDate is null)) and 
		  not exists(Select 1 From @Priorities prio2 Where prio2.InvId=p1.InvId)) c2
		  On p2.InvId=c2.InvId 

       If @@ROWCOUNT=0
	    Set @Continue=0
     End

	--add newly added family member to existing records (based on priority)
	If (@InvId=0)
		Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
		from tblPatCountryApplication ca Inner Join tblPatInvention i on i.invid=ca.InvId
		Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.PubNumber,ca2.CaseType,ca2.CaseNumber,rst.ActiveSwitch From @Priorities i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId
				 Inner Join  @Ids i3 on i3.AppId=ca2.AppId and i3.InvId=ca2.InvId
				 Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
			Where  exists(Select 1 From @Priorities p Where p.InvId=i.InvId)) f Where ca.AppId <> f.AppId
				 And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
				 And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
 				 And Not Exists(Select 1 From tblPatAppRelatedCases rc3 Where  rc3.AppId=ca.AppId and rc3.RelatedAppId=f.AppId)

	Else
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country   
		from tblPatCountryApplication ca Inner Join tblPatInvention i on i.invid=ca.InvId
		Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
		Cross Apply (Select ca2.AppId, ca2.Country, ca2.Subcase, ca2.PatNumber, ca2.PubNumber,ca2.CaseType,ca2.CaseNumber,rst.ActiveSwitch From @Priorities i2 Inner Join tblPatCountryApplication ca2 on ca2.InvId=i2.InvId
		    Inner Join tblPatApplicationStatus rst on rst.ApplicationStatus=ca2.ApplicationStatus
			Where ca2.InvId=@InvId
			And exists(Select 1 From @Priorities p Where p.InvId=i.InvId)) f Where ca.AppId <> f.AppId
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.AppId=ca.AppId and rc2.RelatedAppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc2 Where  rc2.RelatedAppId=ca.AppId and rc2.AppId=f.AppId)
		And Not Exists(Select 1 From tblPatAppRelatedCases rc3 Where  rc3.AppId=ca.AppId and rc3.RelatedAppId=f.AppId)

	Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	Select Distinct AppId, RelatedAppId, RelatedCaseNumber, RelatedCountry, RelatedSubcase, RelatedPatNumber,'Family',@CreatedBy,@CreatedBy,getdate(),getdate() From @Tmp
	
	If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1')) 
	Begin
		Select * Into #tmp From @Tmp Where Country='US' and RelatedCountry='US' and CaseType <> 'PRO' and RelatedCaseType <> 'PRO' And ActiveSwitch=1 and RelatedActiveSwitch=1
		If Exists(Select 1 From #Tmp )
		Begin
		   --US Related Case workflow 
		   Select Distinct t1.AppId,wf.ActionTypeID, wf.ActionType  Into #tmp2
		   From #tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId Inner Join tblPatInvention inv on ca.InvId=inv.InvId
		   Cross Apply(Select t3.ActionTypeID, t3.ActionType from tblPatWorkflow t1 Inner Join tblPatWorkflowAction t2 on t1.WrkId=t2.WrkId Inner join tblPatActionType t3 on t2.ActionValueId=t3.ActionTypeID
			Where t2.ActionTypeid=1 And t1.TriggerTypeId=8 and t1.ActiveSwitch=1 and 
			(t1.ClientFilter is null or t1.ClientFilter='' or t1.ClientFilter like '|' + cast(inv.ClientId as varchar) + '|') and
			(t1.AttorneyFilter is null or t1.AttorneyFilter='' or t1.AttorneyFilter like '|' + cast(inv.Attorney1ID as varchar) + '|'
  			   or t1.AttorneyFilter like '|' + cast(inv.Attorney2ID as varchar) + '|' or t1.AttorneyFilter like '|' + cast(inv.Attorney3ID as varchar) + '|'
			   or t1.AttorneyFilter like '|' + cast(inv.Attorney4ID as varchar) + '|' or t1.AttorneyFilter like '|' + cast(inv.Attorney5ID as varchar) + '|')  and
	 		(t1.CountryFilter is null or t1.CountryFilter='' or t1.CountryFilter like '|' + ca.Country + '|') and
			(t1.CaseTypeFilter is null or t1.CaseTypeFilter='' or t1.CaseTypeFilter like '|' + ca.CaseType + '|') and
			(t1.RespOfficeFilter is null or t1.RespOfficeFilter='' or t1.RespOfficeFilter like '|' + ca.RespOffice + '|') 
			) wf

			Declare @ActIds as TVP_RecId
            Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks) Output inserted.ActId Into @ActIds          
            Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,tmp.ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
			replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp2.RelatedCaseNumber),'{Country}',tmp2.RelatedCountry),'{SubCase}',tmp2.RelatedSubCase)
	        From #tmp2 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			Cross Apply(Select Top 1 RelatedCaseNumber,RelatedCountry,RelatedSubCase From #tmp Where #tmp.AppId=tmp.AppId) tmp2
			Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=tmp.ActionType and hdr.BaseDate=@BaseDate) 
	
	        IF @@RowCount > 0
			Begin
			   Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
				Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
				p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From @ActIds hdr
				Inner Join  #tmp2 tmp on tmp.AppId=hdr.Id 
				Cross apply (Select * From tblPatActionParameter ap Where ap.ActionTypeId=tmp.ActionTypeId) p
			End
				
		End
	End

    If @CopyIDS=1 and Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSMassCopyOn' And OptionValue in ('yes','true','1')) 
    Begin
          Select t1.AppId, rc.RelatedAppId, related.CaseNumber, related.Country,related.SubCase,'Cited' as MatchTypeUsed,related.PatNumber, related.IssDate,
		  related.PubNumber, related.PubDate,invtr.Inventor Into #tmp3 From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId 
		  Inner Join tblPatCountryApplication related on related.AppId=rc.RelatedAppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus Inner Join 
		  tblPatApplicationStatus st2 on st2.ApplicationStatus=related.ApplicationStatus
		  Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=related.AppId Order By invtrApp.OrderOfEntry) invtr
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1
		  and related.Country='US' and related.CaseType <> 'PRO' and st2.ActiveSwitch=1 and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedAppId=rc.RelatedAppId)
         
		  Insert Into #tmp3(AppId,RelatedAppId,CaseNumber,Country, SubCase,MatchTypeUsed,PatNumber)
          Select t1.AppId, rc.RelatedAppId, rc.RelatedCaseNumber, rc.RelatedCountry,rc.RelatedSubCase,'Cited' as MatchTypeUsed,rc.RelatedPatNumber
		  From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus 
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and (rc.RelatedAppId is null or rc.RelatedAppId=0)
		  and rc.RelatedCountry='US' and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedCountry=rc.RelatedCountry and ids.RelatedPatNumber=rc.RelatedPatNumber)

		  If Exists(Select 1 From #tmp3)
		  Begin
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select AppId, RelatedAppId, CaseNumber, Country,SubCase,MatchTypeUsed, PatNumber,IssDate,PubNumber, PubDate,Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3
			
			--other side
			 Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed,RelatedPatNumber,RelatedIssDate,
						RelatedPubNumber,RelatedPubDate,RelatedFirstNamedInventor,ActiveSwitch, CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
                 Select tmp.RelatedAppId, ca.AppId, ca.CaseNumber, ca.Country,ca.SubCase,MatchTypeUsed, ca.PatNumber,ca.IssDate,ca.PubNumber, ca.PubDate,invtr.Inventor,1, @CreatedBy,@CreatedBy,getdate(),getdate(),@IDSRemarks
				 From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
				 Outer Apply(Select Top 1 invtr.Inventor  From tblPatInventorApp invtrApp Inner Join tblPatInventor invtr on invtr.InventorID=invtrApp.InventorID  Where invtrApp.AppId=tmp.RelatedAppId Order By invtrApp.OrderOfEntry) invtr

		     --in case no File IDS action was added above (workflow)
		     If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1'))  
		     Begin
				Declare @ActionType varchar(60)
				Select @ActionType = OptionValue from tblpuboptions where OptionKey='PMS' and OptionSubkey='IDSCopyActionToGenerate'
				If @ActionType is null or @ActionType=''
				  Set @ActionType = 'File IDS'

                Declare @ActIds2 as TVP_RecId
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks) Output inserted.ActId Into @ActIds2          
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.AppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From @ActIds2 hdr
					Inner Join  #tmp3 tmp on tmp.AppId=hdr.Id 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p

                --other side
				Declare @ActIds3 as TVP_RecId
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks) Output inserted.ActId Into @ActIds3          
                Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate,
				replace(replace(replace(@ActionRemarks,'{CaseNumber}',tmp.CaseNumber),'{Country}',tmp.Country),'{SubCase}',tmp.SubCase)
	            From #tmp3 tmp Inner Join tblPatCountryApplication ca on ca.AppId=tmp.RelatedAppId
			    Where Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
	
	            If @@RowCount > 0
					Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
					Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
					p.Indicator, @CreatedBy,@CreatedBy,@CurrentDate,@CurrentDate From @ActIds3 hdr
					Inner Join  #tmp3 tmp on tmp.RelatedAppId=hdr.Id --and hdr.ActionType=@ActionType And hdr.BaseDate=@BaseDate 
					Cross apply (Select ap.* From tblPatActionParameter ap Inner Join tblPatActionType ah on ah.ActionTypeID=ap.ActionTypeId 
					    Where (ah.CdueId=0 or ah.CdueId is null)   and ah.ActionType=@ActionType) p
             End 
		   End

    End
   --add existing members to newly added (not necessary because of the relationship? -  appid and relatedappid (will display double on screen))

End
go
/* ronald 10032023 end*/

/* jay 10/4/2023 begin */
/****** Object:  Table [dbo].[tblPatCostTrackingWebSvc]    Script Date: 10/4/2023 10:04:56 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatCostTrackingWebSvc]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[tblPatCostTrackingWebSvc](
	[EntityId] [int] IDENTITY(1,1) NOT NULL,
	[LogId] [int] NOT NULL,
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NOT NULL,
	[CostType] [nvarchar](30) NOT NULL,
	[InvoiceDate] [datetime2](7) NOT NULL,
	[InvoiceNumber] [nvarchar](50) NOT NULL,
	[InvoiceAmount] [money] NULL,
	[PayDate] [datetime2](7) NULL,
	[Agent] [nvarchar](10) NULL,

 CONSTRAINT [PK_tblPatCostTrackingWebSvc] PRIMARY KEY CLUSTERED 
(
	[EntityId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO

/* jay 10/4/2023 end */

/* ronald 10/04/2023 */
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
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			        tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			   Where main.SystemType = @systemtype AND main.DataKey='DDId' and DataKeyValue In(Select DDId From tblPatDueDate dd Inner Join tblPatActionDue ad on ad.ActId=dd.ActId Where ad.AppId=@DataKeyValue)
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
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			        tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			   Where main.SystemType = @systemtype AND main.DataKey='DDId' and DataKeyValue In(Select DDId From tblTmkDueDate dd Inner Join tblTmkActionDue ad on ad.ActId=dd.ActId Where ad.TmkId=@DataKeyValue)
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
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			        tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			   Where main.SystemType = @systemtype AND main.DataKey='DDId' and DataKeyValue In(Select DDId From tblGMDueDate dd Inner Join tblGMActionDue ad on ad.ActId=dd.ActId Where ad.MatId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblGMCostTracking Where MatId=@DataKeyValue)

       Else If (@DataKey='ActId')
		Begin
		       Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
		            Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			   	    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
               Where main.SystemType = @systemtype AND main.DataKey='DDId' and (
			   (@SystemType='P' and DataKeyValue In(Select DDId From tblPatDueDate Where ActId=@DataKeyValue)) or
			   (@SystemType='T' and DataKeyValue In(Select DDId From tblTmkDueDate Where ActId=@DataKeyValue)) or
			   (@SystemType='G' and DataKeyValue In(Select DDId From tblGMDueDate Where ActId=@DataKeyValue)) 
			   )
		End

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

/* ronald 10/04/2023 end */

/* Yi 20231004 */
DROP PROCEDURE IF EXISTS [dbo].[procTL_SaveBR_MainData]
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_BR_Main]
GO

CREATE TYPE [dbo].[TVP_TL_BR_Main] AS TABLE(
	AppNo [nvarchar](20) NULL,
	FilDate [datetime] NULL,
	RegNo [nvarchar](20) NULL,
	RegDate [datetime] NULL,
	NextRenewalDate [datetime] NULL,
	CurrentStatus [nvarchar](100) NULL,
	--StatusDate [datetime] NULL,
	Applicant [nvarchar](max) NULL,
	ApplicantCountry [nvarchar](max) NULL,
	TrademarkName [nvarchar](max) NULL
)
GO

DROP TYPE IF EXISTS [dbo].[TVP_TL_BR_Goods]
GO

CREATE TYPE [dbo].[TVP_TL_BR_Goods] AS TABLE(
	[OrderOfEntry] [int] NULL,
	[Class] [varchar](max) NULL,
	[Goods] [nvarchar](max) NULL
)
GO

CREATE OR ALTER PROCEDURE [dbo].[procTL_SaveBR_MainData]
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
Where  (t1.AppNo <> IsNull(t1.AppNo,'')))
   
-- Bibliographic Data  
Insert Into tblTLSearchBiblio(TLTmkID, AppNo, RegNo,  FilDate, RegDate,CurrentStatus, LastWebUpdate) 
        Select @TLTmkId,IsNull(t1.AppNo,''), IsNull(t1.RegNo,''),  t1.FilDate,t1.RegDate, left(t1.CurrentStatus,255), @LastWebUpdate 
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
        t1.TLStdAppNo=RIGHT(dbo.procTLGetNumeric(t2.AppNo), 7),  t1.TLStdRegNo=RIGHT(dbo.procTLGetNumeric(t2.RegNo), 7) 
        From tblTLSearch t1 
        inner Join tblTLSearchBiblio t2 On t1.TLTmkId=t2.TLTmkId
        Where t1.TLTmkID=@TLTmkId
GO

DECLARE @taskName varchar(100)
DECLARE @MainControlID int

SET @taskName = 'BR-TMView'
SET @MainControlID = 19

DELETE FROM tblTLSchMain WHERE SchedCode = @taskName
DBCC CHECKIDENT (tblTLSchMain, RESEED)
INSERT INTO tblTLSchMain (SchedCode, SchedDesc, SchedFreq, SchedFreqSub, SchedFreqMonOption, SchedDay, IsActive)
VALUES(@taskName, @taskName, 2, 1, 1, 2, 1)

DELETE FROM tblTLDloadControl WHERE MainControlCode = @taskName
INSERT INTO tblTLDloadControl (MainControlID, MainControlCode, Country, DefaultValue, ProcessOrder, DownloadMode, NoParse, [Description], Details, WebSite, NoHitsBatch, LinkNoHits, URLGroup, MainLink, SubLink, WLModuleID, WLMainID, AllowMassDownload, InUse, InUseWeb, HasDocuments, Downloader, Repository)
VALUES (@MainControlID, @taskName, 'BR', 0, 50, 'U', 0, @taskName, @taskName, 'TMView', 10, 1, @taskName, 1, 0, 0, 0, 1, 1, 1, 1, 'BRDownloader', 'TMView_BR')

EXEC procTL_SyncTMS_Insert

DECLARE @SchedID int
SELECT @SchedID = SchedID FROM tblTLSchMain WHERE SchedCode = @taskName
--SELECT @MainControlID = MainControlID FROM tblTLDLoadControl WHERE MainControlCode = @taskName

DELETE FROM tblTLSchParam WHERE SchedID = @SchedID
DBCC CHECKIDENT (tblTLSchParam, RESEED)
INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'Country', 50, 'BR')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'CaseType', 10, '''ORD'', ''PRI'', ''MPR'', ''IR''')
--VALUES(@SchedID, 'CaseType', 50, '''ORD'' OR CaseType = ''PRI''')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'ActiveSwitch', 50, '1')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1)
VALUES(@SchedID, 'TrademarkStatus', 50, 'Registered')

INSERT INTO tblTLschparam (SchedID, FieldName, Operator, Operand1, Sort)
VALUES(@SchedID, 'LastWebCheckDate', 80, 'null or lastwebcheckdate < getdate()', 'A')

DELETE FROM tblTLSchPTOSite WHERE SchedID = @SchedID OR MainControlID = @MainControlID
INSERT INTO tblTLSchPTOSite (SchedID, MainControlID)
VALUES (@SchedID, @MainControlID)

PRINT ('BR ' + CAST(@SchedID AS varchar(10)))
GO
/* Yi 20231004 end */

/* ty 20231004 */


/****** Object:  Table [dbo].[tblDocVerification]    Script Date: 2/27/2023 8:45:53 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDocVerification]') AND type in (N'U'))
DROP TABLE [dbo].[tblDocVerification]
GO

/****** Object:  Table [dbo].[tblDocVerification]    Script Date: 2/27/2023 8:45:53 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblDocVerification](
	[VerifyId] [int] IDENTITY(1,1) NOT NULL,
	[DocId] [int] NOT NULL,	
	[ActionTypeID] [int] NULL,
	[ActId] [int] NULL,		
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblDocVerification] PRIMARY KEY NONCLUSTERED 
(
	[VerifyId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblDocVerification_Unique] UNIQUE CLUSTERED 
(
	[DocId] ASC,
	[ActionTypeID] ASC,
	[ActId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblDocVerification] ADD  CONSTRAINT [DF_tblDocVerification_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblDocVerification] ADD  CONSTRAINT [DF_tblDocVerification_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblDocVerification]  WITH CHECK ADD  CONSTRAINT [FK_tblDocVerification_tblDocDocument] FOREIGN KEY([DocId])
REFERENCES [dbo].[tblDocDocument] ([DocId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblDocVerification] CHECK CONSTRAINT [FK_tblDocVerification_tblDocDocument]
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'IsActRequired'
          AND Object_ID = Object_ID(N'dbo.tblDocDocument'))
BEGIN
    ALTER TABLE tblDocDocument
	ADD [IsActRequired] [bit] NULL	CONSTRAINT [DF_tblDocDocument_IsActRequired]  DEFAULT (0) WITH VALUES,
	[UserId] [nvarchar](450) NULL,
	[GroupId] [int] NULL
END
GO


/****** Object:  View [dbo].[_doc_root_pat_act_docverification]    Script Date: 4/3/2023 12:09:17 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER    VIEW [dbo].[_doc_root_pat_act_docverification]
AS
SELECT        'AppId' AS DataKey, ca.AppId AS DataKeyValue, ca.CaseNumber + '/' + ca.Country + CASE IsNull(ad.SubCase, '') 
                         WHEN '' THEN '' ELSE '-' + ca.SubCase END + '/' + ca.CaseType AS Text,
						 ad.ActId as GroupId
FROM            dbo.tblPatCountryApplication AS ca WITH (NoLock) INNER JOIN
                         dbo.tblPatActionDue AS ad WITH (NoLock) ON ad.AppId = ca.AppId
Where Exists(Select 1 From tblDocFolder folder WITH (NoLock) Inner Join tblDocDocument doc WITH (NoLock) On doc.FolderId=folder.FolderId 
Where folder.SystemType='P' and folder.DataKey='AppId' and folder.DataKeyValue=ca.AppId)
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DateVerified'
          AND Object_ID = Object_ID(N'dbo.tblPatActionDue'))
BEGIN
    ALTER TABLE tblPatActionDue
	ADD [DateVerified] [datetime2](7) NULL,
	[VerifiedBy] [nvarchar](20) NULL,
	[VerifierId] [nvarchar](450) NULL
END
GO



IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE SystemType = 'P' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Asg')
BEGIN
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'QE', 'Doc-Responsible-Asg', 'Document Responsible', 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'QE', 'Doc-Responsible-Reas', 'Reassigned Document Responsible', 'tnguyen', 'tnguyen', GETDATE(), GETDATE())
END
GO


/****** Object:  View [dbo].[vwQE_Pat_CountryAppDocResponsible]    Script Date: 9/21/2023 4:52:24 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[vwQE_Pat_CountryAppDocResponsible]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as AppId, doc.DocId, ctryapp.CaseNumber, ctryapp.Country, ctry.CountryName, ctryapp.SubCase, ctryapp.CaseType, 
                      ctryapp.ApplicationStatus, ctryapp.ApplicationStatusDate, inv.InvTitle, ctryapp.AppTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, ctryapp.AgentRef, ctryapp.AppNumber, ctryapp.FilDate, 
                      ctryapp.PubNumber, ctryapp.PubDate, ctryapp.PatNumber, ctryapp.ParentAppNumber, ctryapp.ParentFilDate, ctryapp.ParentPatNumber, 
                      ctryapp.ParentIssDate, ctryapp.PCTNumber, ctryapp.PCTDate, ctryapp.IssDate, ctryapp.ExpDate, 
                      doc.DocName,f.DocFileName,f.ThumbFileName,f.DateCreated as ImageDate,doc.Remarks,f.UserFileName,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblPatCountryApplication AS ctryapp WITH (NOLOCK) ON folder.DataKeyValue = ctryapp.AppId INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON ctryapp.CaseNumber = inv.CaseNumber INNER JOIN
                      dbo.tblPatCountry AS ctry ON ctryapp.Country = ctry.Country LEFT OUTER JOIN
                      dbo.tblAgent ON ctryapp.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 					  
					LEFT OUTER JOIN dbo.tblCPiUsers AS usr WITH (NOLOCK) ON doc.UserId = usr.Id
					LEFT OUTER JOIN dbo.tblCPiGroups AS grp WITH (NOLOCK) ON doc.GroupId = grp.Id
             Where folder.SystemType='P' and folder.DataKey='AppId'   


GO



/****** Object:  Trigger [dbo].[tblDocDocument_LogResp_Update]    Script Date: 9/21/2023 5:26:08 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER trigger [dbo].[tblDocDocument_LogResp_Update] ON [dbo].[tblDocDocument]
   AFTER UPDATE
   NOT FOR REPLICATION AS

Begin
	If (UPDATE(UserId) OR UPDATE(GroupId)) 
	Begin
		Declare @DeletedBy varchar(100)
		Set @DeletedBy = cast(SESSION_CONTEXT(N'UserName') as varchar)

		if isnull(@DeletedBy,'')=''
			Set @DeletedBy=dbo.fnGetUser();

		Insert Into tblDeleteLog(SystemType,DataKey,DataKeyValue,DeletedBy,DateDeleted,Record)
			Select '' as SystemType,'DocId' as DataKey,d.DocId as DataKeyValue,@DeletedBy, getdate() as DateDeleted,
				(Select j.DocId, j.UserId, j.GroupId From deleted j Where j.DocId=d.DocId For Json auto) as Record 
			From deleted d
	End
End 
GO

ALTER TABLE [dbo].[tblDocDocument] ENABLE TRIGGER [tblDocDocument_LogResp_Update]
GO




/****** Object:  View [dbo].[vwQE_Pat_CountryAppDocResponsibleReassigned]    Script Date: 9/21/2023 4:52:24 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[vwQE_Pat_CountryAppDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as AppId, doc.DocId, ctryapp.CaseNumber, ctryapp.Country, ctry.CountryName, ctryapp.SubCase, ctryapp.CaseType, 
                      ctryapp.ApplicationStatus, ctryapp.ApplicationStatusDate, inv.InvTitle, ctryapp.AppTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, ctryapp.AgentRef, ctryapp.AppNumber, ctryapp.FilDate, 
                      ctryapp.PubNumber, ctryapp.PubDate, ctryapp.PatNumber, ctryapp.ParentAppNumber, ctryapp.ParentFilDate, ctryapp.ParentPatNumber, 
                      ctryapp.ParentIssDate, ctryapp.PCTNumber, ctryapp.PCTDate, ctryapp.IssDate, ctryapp.ExpDate, 
                      doc.DocName,f.DocFileName,f.ThumbFileName,f.DateCreated as ImageDate,doc.Remarks,f.UserFileName,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = Case When ISNULL(doc.UserId, '') > '' Then usr.FirstName + ' ' + usr.LastName 
										  When ISNULL(doc.GroupId, 0) > 0 Then grp.[Name]
										  Else '' END
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblPatCountryApplication AS ctryapp WITH (NOLOCK) ON folder.DataKeyValue = ctryapp.AppId INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NOLOCK) ON ctryapp.CaseNumber = inv.CaseNumber INNER JOIN
                      dbo.tblPatCountry AS ctry ON ctryapp.Country = ctry.Country LEFT OUTER JOIN
                      dbo.tblAgent ON ctryapp.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
					  (Select InvId, [Owner], OwnerName From
			               (Select InvID, OwnerId, Row_Number() Over (Partition By InvId Order By OrderOfEntry) as TopMost From tblPatOwnerInv  With(NoLock)) oa 
						   Inner Join tblOwner ON tblOwner.OwnerID = oa.OwnerID	Where  oa.Topmost=1) as tblOwner on tblOwner.InvId=inv.InvId LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON inv.ClientID = dbo.tblClient.ClientID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 					  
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

             Where folder.SystemType='P' and folder.DataKey='AppId' and doc.DocId=dd.DocId


GO



IF NOT EXISTS (SELECT 1 FROM tblQEDataSource WHERE SystemType = 'P' AND ViewName = 'vwQE_Pat_CountryAppDocResponsible')
BEGIN
	INSERT INTO tblQEDataSource (SystemType, DataSourceName, ViewName, ImageTableName, DataKey, OrderBy, InUse, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('P', 'Document Responsible', 'vwQE_Pat_CountryAppDocResponsible', 'vwPatImageApp', 'DocId', 'DocName', 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())	
END
GO





IF NOT EXISTS (SELECT 1 FROM tblQEMain WHERE TemplateName LIKE 'Document Responsible Assigned')
BEGIN
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'P' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Asg'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'P' AND DataSourceName = 'Document Responsible'),
		'Document Responsible Assigned', 
		null, null, 0, 1, 1, 
		'Document Verification: {{DocName}}', 
		'&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;Case Number: {{CaseNumber}}&lt;/p&gt;&lt;p&gt;Country: {{Country}}&lt;/p&gt;&lt;p&gt;Sub Case: {{SubCase}}&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;div style="line-height:10.8px;margin-top:10pt;margin-bottom:0pt;margin-left:0.25in;text-indent:-0.25in;direction:ltr;unicode-bidi:embed;word-break:normal;"&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Document&amp;nbsp;&lt;strong&gt;{{DocName}}&lt;/strong&gt;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;has been assigned by {{AssignedBy}}&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;to you on {{DateToday}}&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;.&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Please check the system for more details.&lt;/span&gt;&lt;/p&gt;&lt;/div&gt;',
		null, null, 0, null, 0, null, 'English', null, null, null,
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM tblQEMain WHERE TemplateName LIKE 'Document Responsible Reassigned')
BEGIN
	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'P' AND FeatureType = 'QE' AND ScreenCode = 'Doc-Responsible-Reas'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'P' AND DataSourceName = 'Document Responsible'),
		'Document Responsible Reassigned', 
		null, null, 0, 1, 1, 
		'Document Verification Reassigned: {{DocName}}', 
		'&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;p&gt;Case Number: {{CaseNumber}}&lt;/p&gt;&lt;p&gt;Country: {{Country}}&lt;/p&gt;&lt;p&gt;Sub Case: {{SubCase}}&lt;/p&gt;&lt;p&gt;&amp;nbsp;&lt;/p&gt;&lt;div style="line-height:10.8px;margin-top:10pt;margin-bottom:0pt;margin-left:0.25in;text-indent:-0.25in;direction:ltr;unicode-bidi:embed;word-break:normal;"&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Document&amp;nbsp;&lt;strong&gt;{{DocName}}&lt;/strong&gt;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&amp;nbsp;&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&lt;/span&gt;&lt;span style="text-indent:-24px;font-size:11pt;font-family:Calibri;"&gt;which was assigned to you&amp;nbsp;&lt;/span&gt;&lt;span style="text-indent:-24px;font-size:11pt;font-family:Calibri;"&gt;has been reassigned to someone else.&lt;/span&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;&lt;/span&gt;&lt;/p&gt;&lt;p&gt;&lt;span style="font-size:11pt;font-family:Calibri;"&gt;Please check the system for more details.&lt;/span&gt;&lt;/p&gt;&lt;/div&gt;',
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
WHERE s.SystemType = 'P' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Doc-Responsible-Asg' 
AND d.SystemType = 'P' AND d.DataSourceName = 'Document Responsible' 
AND qe.TemplateName = 'Document Responsible Assigned'

SELECT @reassignedQESetupId = qe.QESetupId 
FROM tblQEMain qe
INNER JOIN tblSysScreen s ON qe.ScreenId = s.ScreenId
INNER JOIN tblQEDataSource d ON qe.DataSourceID = d.DataSourceID
WHERE s.SystemType = 'P' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Doc-Responsible-Reas' 
AND d.SystemType = 'P' AND d.DataSourceName = 'Document Responsible' 
AND qe.TemplateName = 'Document Responsible Reassigned'

IF NOT EXISTS (SELECT 1 FROM tblPatWorkflow WHERE Workflow = 'Document Responsible' AND TriggerTypeId = 18) 
BEGIN
	INSERT INTO tblPatWorkflow (Workflow, [Description], [ActiveSwitch], [TriggerTypeId], [TriggerValueId], [TriggerValueName], ClientFilter, ScreenId, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CPIWorkflow, AttorneyFilter, CountryFilter, CaseTypeFilter, RespOfficeFilter)
	VALUES ('Document Responsible', 'Document Responsible Assigned', 1, 18, 0, null, '', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 1, null, null, null, null)
		
	INSERT INTO tblPatWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT WrkId FROM tblPatWorkflow WHERE Workflow = 'Document Responsible' AND TriggerTypeId = 18),
		0, @assignedQESetupId, 1, 1, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())

END
IF NOT EXISTS (SELECT 1 FROM tblPatWorkflow WHERE Workflow = 'Document Responsible Reassigned' AND TriggerTypeId = 19) 
BEGIN
	INSERT INTO tblPatWorkflow (Workflow, [Description], [ActiveSwitch], [TriggerTypeId], [TriggerValueId], [TriggerValueName], ClientFilter, ScreenId, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CPIWorkflow, AttorneyFilter, CountryFilter, CaseTypeFilter, RespOfficeFilter)
	VALUES ('Document Responsible Reassigned', 'Document Responsible Reassigned', 1, 19, 0, null, '', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 1, null, null, null, null)

	INSERT INTO tblPatWorkflowAction (WrkId, ActionTypeId, ActionValueId, OrderOfEntry, Preview, IncludeAttachments, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT WrkId FROM tblPatWorkflow WHERE Workflow = 'Document Responsible Reassigned' AND TriggerTypeId = 19),
		0, @reassignedQESetupId, 1, 1, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())

END

GO



IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'ParentKeyField'
          AND Object_ID = Object_ID(N'dbo.tblGSTable'))
BEGIN
    ALTER TABLE tblGSTable
	ADD [ParentKeyField] [varchar](20) NULL
END
GO



IF NOT EXISTS (SELECT 1 FROM tblGSTable AS t INNER JOIN tblGSScreen S ON t.ScreenId = s.ScreenId WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = 'tblPatInvention')
BEGIN
	INSERT INTO tblGSTable (ScreenId, TableName, TableAlias, KeyField, EntityROFilter, EntityFilterTypes, IsEnabled, IsDocContent, EntryOrder, IsROEnabled, ParentKeyField, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT ScreenId FROM tblGSScreen WHERE SystemType = 'P' AND ScreenCode = 'CA'),
		'tblPatInvention', 'parent', '', '', '', 1, 0, 11, 1, 'InvId', 
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM tblGSField AS f 
				INNER JOIN tblGSTable AS t ON f.TableId = t.TableId 
				INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId
				WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = 'tblPatInvention')
BEGIN
	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, CreatedBy, UpdatedBy, DateCreated, LastUpdate, IsDefaultCriteria)
	VALUES (
		(SELECT ScreenId FROM tblGSScreen WHERE SystemType = 'P' AND ScreenCode = 'CA'),
		(SELECT t.TableId FROM tblGSTable AS t INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = 'tblPatInvention'),
		'FamilyNumber', 'Family Number', 'App-Inv Family Number', 140, '', '', 0, 0, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 0
	)

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, CreatedBy, UpdatedBy, DateCreated, LastUpdate, IsDefaultCriteria)
	VALUES (
		(SELECT ScreenId FROM tblGSScreen WHERE SystemType = 'P' AND ScreenCode = 'CA'),
		(SELECT t.TableId FROM tblGSTable AS t INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = 'tblPatInvention'),
		'ClientRef', 'Client Reference', 'App-Inv Client Reference', 141, '', '', 0, 0, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 0
	)
END
GO



/****** Object:  View [dbo].[_gs_pat_priority_app]    Script Date: 10/2/2023 4:03:09 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   VIEW [dbo].[_gs_pat_priority_app]
AS
	--SELECT TOP 1 WITH TIES *
	--FROM (SELECT app.AppId, p.AppNumber, p.CaseType, p.Country, p.FilDate
	--		FROM dbo.tblPatPriority AS p
	--		INNER JOIN dbo.tblPatInvention AS inv ON p.InvId = inv.InvId
	--		INNER JOIN dbo.tblPatCountryApplication AS app ON inv.InvId = app.InvId
	--	) AS main
	--	ORDER BY ROW_NUMBER() OVER(PARTITION BY main.AppId ORDER BY main.FilDate)
	SELECT app.AppId, p.AppNumber, p.CaseType, p.Country, p.FilDate
	FROM dbo.tblPatPriority AS p
	INNER JOIN dbo.tblPatInvention AS inv ON p.InvId = inv.InvId
	INNER JOIN dbo.tblPatCountryApplication AS app ON inv.InvId = app.InvId
	
GO





IF NOT EXISTS (SELECT 1 FROM tblGSTable AS t INNER JOIN tblGSScreen S ON t.ScreenId = s.ScreenId WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = '_gs_pat_priority_app')
BEGIN
	INSERT INTO tblGSTable (ScreenId, TableName, TableAlias, KeyField, EntityROFilter, EntityFilterTypes, IsEnabled, IsDocContent, EntryOrder, IsROEnabled, ParentKeyField, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT ScreenId FROM tblGSScreen WHERE SystemType = 'P' AND ScreenCode = 'CA'),
		'_gs_pat_priority_app', 'pri', '', '', '', 1, 0, 12, 1, null, 
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM tblGSField AS f 
				INNER JOIN tblGSTable AS t ON f.TableId = t.TableId 
				INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId
				WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = '_gs_pat_priority_app')
BEGIN
	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, CreatedBy, UpdatedBy, DateCreated, LastUpdate, IsDefaultCriteria)
	VALUES (
		(SELECT ScreenId FROM tblGSScreen WHERE SystemType = 'P' AND ScreenCode = 'CA'),
		(SELECT t.TableId FROM tblGSTable AS t INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA' AND t.TableName = '_gs_pat_priority_app'),
		'AppNumber', 'Priority Number', 'App-Inv Priority Number', 150, '', '', 0, 0, 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE(), 0
	)
END
GO




/****** Object:  Table [dbo].[tblDocVerificationSearchField]    Script Date: 10/2/2023 12:21:46 PM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDocVerificationSearchField]') AND type in (N'U'))
DROP TABLE [dbo].[tblDocVerificationSearchField]
GO

/****** Object:  Table [dbo].[tblDocVerificationSearchField]    Script Date: 10/2/2023 12:21:46 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblDocVerificationSearchField](
	[KeyId] [int] IDENTITY(1,1) NOT NULL,	
	[FieldId] [int] NULL,
	[FieldLabel] [nvarchar](50) NULL,
	[EntryOrder] [int] NULL,
	[IsEnabled] [bit] NOT NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL	
 CONSTRAINT [PK_tblDocVerificationSearchField] PRIMARY KEY CLUSTERED 
(
	[KeyId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblDocVerificationSearchField] ADD CONSTRAINT [DF_tblDocVerificationSearchField_IsEnabled] DEFAULT ((0)) FOR [IsEnabled]
GO

ALTER TABLE [dbo].[tblDocVerificationSearchField]  WITH CHECK ADD  CONSTRAINT [FK_tblDocVerificationSearchField_tblGSField] FOREIGN KEY([FieldId])
REFERENCES [dbo].[tblGSField] ([FieldId])
GO

ALTER TABLE [dbo].[tblDocVerificationSearchField] CHECK CONSTRAINT [FK_tblDocVerificationSearchField_tblGSField]
GO

--PATENT
INSERT INTO tblDocVerificationSearchField (FieldId, FieldLabel, EntryOrder, IsEnabled, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
SELECT f.FieldId, REPLACE(REPLACE(f.FieldLabelLong, 'App ', ''), 'App-Inv ', ''), 
ROW_NUMBER() OVER (ORDER BY f.EntryOrder) AS EntryOrder, 1,
'tnguyen', 'tnguyen', GETDATE(), GETDATE()
FROM tblGSField AS f
INNER JOIN tblGSTable AS t ON f.TableId = t.TableId
INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId 
WHERE s.SystemType = 'P' AND s.ScreenCode = 'CA'
AND f.FieldName IN ('CaseNumber', 'AppTitle', 'FamilyNumber', 'ClientRef', 'AgentRef', 'AppNumber', 'PriNumber', 'PubNumber', 'PatNumber', 'RegNumber')
GO
--PATENT



--TRADEMARK
INSERT INTO tblDocVerificationSearchField (FieldId, FieldLabel, EntryOrder, IsEnabled, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
SELECT f.FieldId, REPLACE(f.FieldLabelLong, 'Tmk ', ''), 
ROW_NUMBER() OVER (ORDER BY f.EntryOrder) AS EntryOrder, 1,
'tnguyen', 'tnguyen', GETDATE(), GETDATE()
FROM tblGSField AS f
INNER JOIN tblGSTable AS t ON f.TableId = t.TableId
INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId 
WHERE s.SystemType = 'T' AND s.ScreenCode = 'Tmk'
AND f.FieldName IN ('CaseNumber', 'TrademarkName', 'ClientRef', 'AgentRef', 'AppNumber', 'PubNumber', 'RegNumber')
GO
--TRADEMARK



--GENERALMATTER
INSERT INTO tblDocVerificationSearchField (FieldId, FieldLabel, EntryOrder, IsEnabled, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
SELECT f.FieldId, REPLACE(f.FieldLabelLong, 'Gen Matter ', ''), 
ROW_NUMBER() OVER (ORDER BY f.EntryOrder) AS EntryOrder, 1,
'tnguyen', 'tnguyen', GETDATE(), GETDATE()
FROM tblGSField AS f
INNER JOIN tblGSTable AS t ON f.TableId = t.TableId
INNER JOIN tblGSScreen AS s ON t.ScreenId = s.ScreenId 
WHERE s.SystemType = 'G' AND s.ScreenCode = 'GM'
AND f.FieldName IN ('CaseNumber', 'MatterTitle', 'ClientRef', 'ReferenceNumber')
GO
--GENERALMATTER



IF NOT EXISTS (SELECT 1 FROM tblCPiSettings WHERE [Name] = 'DocVerificationSearch')
BEGIN 
	INSERT INTO tblCPiSettings ([Name], [Policy])
	VALUES ('DocVerificationSearch', '*')
END
GO



/****** Object:  StoredProcedure [dbo].[procGS_Search]    Script Date: 10/4/2023 9:52:59 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----------------------------------------------------------------------------------------------------
-- global search with simple and advanced search
-- 4-nov-2021 - add more screen filters (ex. client, clientname) - generalized so more can be added later
----------------------------------------------------------------------------------------------------
ALTER       PROCEDURE [dbo].[procGS_Search](
	@SearchMode varchar(1),						-- b = basic, a = advanced
	@SysScreenTypes varchar(1000) = Null,		-- |system-screen| types
	@SearchTerm nvarchar(1000),					-- search term (simple search)
	@TVPFilterFields TVP_GSSearch readonly,		
	@TVPAndFilters TVP_GSCriteria readonly,		-- additional criteria, ANDed to search criteria: clientcode, clientname
	@UserName nvarchar(256),					-- for entity & RO filters
	@HasRespOfficeOn bit,
	@HasEntityFilterOn bit
) 
AS BEGIN
	Set NoCount On
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Declare @BASIC_Search varchar(1) = 'b'
	Declare @Delim nvarchar(5) = N'|'

	Declare @EntityROFilterSuffix varchar(50), @EntityFilterSuffix varchar(50)
	Declare @EntityROFilter varchar(50), @EntityFilterTypes varchar(50)
	Declare @EntityFilterType varchar(20) = '',@EntityFilter varchar(max)
	
	Declare @FieldNameMarkerStart varchar(5) = '<i>', @FieldNameMarkerEnd varchar(5) = '</i>'
	Declare @SearchTermMarkerStart varchar(15) = '<mark><b>', @SearchTermMarkerEnd varchar(15) = '</b></mark>'

 	Declare @SQuote varchar(5) = '''', @SQuoteEsc varchar(5) = ''''''

	Declare @ScreenId int, @TableId int
	Declare @TableName varchar(1000), @TableAlias varchar(20), @TableOrder int
	Declare @KeyField varchar(20), @FieldName varchar(50), @FieldLabel nvarchar(50)
	Declare @SQLFunction nvarchar(max), @SQLWhere nvarchar(max)
	Declare @IsInResultLabel bit, @IsInWhere bit

	Declare @ParentKey varchar(50), @ParentKeyField varchar(20)
	Declare @OldScreenId int = 0, @OldTableId int = 0	--, @OldSearchTerm nvarchar(1000) = ''

	Declare @ScreenSQL nvarchar(max) = '', @ScreenSQLSelect nvarchar(max) = '', @ScreenSQLFrom nvarchar(max) = '', @MoreFrom nvarchar(max) 
	Declare @ScreenSQLWhere nvarchar(max) = '', @MoreWhere nvarchar(max) 
	Declare @AllSQL nvarchar(max) = N''

	Declare @Id int
	Declare @MoreFilterCount int 
	Declare @tmpSearchFields TABLE (OrderEntry int, LogicalOperator varchar(10), LeftParen varchar(10), FieldId int, 
									SearchTerm nvarchar(1000), RightParen varchar(10), ScreenId int, IsProcessed bit)			-- we need the screenid

	Declare @tempScreenSQLSelect nvarchar(max)='',@tempScreenMainTableSQLFrom nvarchar(max)='',@tempScreenSQLFrom nvarchar(max)='',@tempScreenParentKey nvarchar(max)='',@tempScreenMatchedIds nvarchar(max)='',@tempParentKey varchar(50)
	Declare @AllCustomSQL nvarchar(max) = N''
	Declare @UseCustomSQL bit = 0
	If Exists (Select 1 From @TVPAndFilters Where FieldName LIKE 'customsql%' and FieldValue <> '' and FieldValue Is Not Null)
		Set @UseCustomSQL = 1


	Select @MoreFilterCount = Count(*) From @TVPAndFilters				-- count 'more' filters

	-- set entity/RO filters, just in case it was not set in the front-end
	If @HasEntityFilterOn = 1 Or @HasRespOfficeOn = 1 Begin
		-- set entityfilter/respoffice session variables for the queries
		Exec procSysSetSession @UserName = @UserName, @HasRespOfficeOn = @HasRespOfficeOn, @HasEntityFilterOn = @HasEntityFilterOn

		---- get the entityfilter suffix to append to the original query name
		If @HasEntityFilterOn = 1 Begin
			Set @EntityFilterType = IsNull(Cast(SESSION_CONTEXT(N'EntityFilterType') as varchar), '') 
			Set @EntityFilter = IsNull(Cast(SESSION_CONTEXT(N'EntityFilter') as varchar(max)), '')
			Set @EntityFilterSuffix = 
				Case @EntityFilterType When '1' Then '_client' When '2' Then '_agent' When '3' Then '_owner' When '4' Then '_attorney' When '5' Then '_inventor'
					Else ''
				End
		End
	End

	--DMS FILTER -START
	--DMS Inventor CAN also be Reviewer
	--DMS Reviewer CANNOT also be Inventor
	--Reviewer CAN be setup from Client OR Owner
	--UserType=1=INVENTOR
	--UserType=2=CONTACTPERSON
	--tblDMSEntityReviewer: EntityType = 1(Client)/3(Owner); ReviewerType = 5(Inventor)/6(ContactPerson)
	Declare @UserType int, @IsDMSReviewer int = 0
	Select @UserType = UserType From tblCPiUsers Where UserName = @UserName

	If Exists (Select 1 From tblCPiUserClaims cl Inner Join tblCPiUsers usr On cl.UserId = usr.Id Where UserName = @UserName And cl.ClaimValue = 'DMSReviewer')
	Begin
	 Set @IsDMSReviewer = 1 
	End

	-- compute DMS record filter
	If Object_Id('tempdb..#DMSIds') Is Not Null
		Drop Table #DMSIds
		
	Create Table #DMSIds (
		Id int Identity, DMSId int
	)	

	If Object_Id('tempdb..#DMSScreenIds') Is Not Null
		Drop Table #DMSScreenIds
		
	Create Table #DMSScreenIds (
		Id int Identity, ScreenId int
	)	

	Insert Into #DMSScreenIds (ScreenId)
	Select ScreenId From tblGSScreen Where SystemType = 'D' and IsEnabled = 1

	--Get DMSIds for Inventor
	If (@UserType = 1 And @EntityFilterType = 5) Begin
		Insert Into #DMSIds(DMSId)
			Select Distinct dmsInvtr.DMSId 
				From dbo.tblDMSInventor dmsInvtr  
				Left Join #DMSIds t ON dmsInvtr.DMSId = t.Id
				Where t.Id IS NULL AND (@EntityFilter Like '%|' + cast(dmsInvtr.InventorID as varchar) + '|%')		
	End	
	--Get DMSIds for Reviewer
	If (@IsDMSReviewer = 1) Begin
		--Reviewer is setup on Client table
		Insert Into #DMSIds(DMSId)
			Select Distinct disc.DMSId
				From dbo.tblDMSEntityReviewer rev Inner Join 
					 dbo.tblDMSDisclosure disc ON disc.ClientID = rev.EntityId Left Join 
					 #DMSIds t ON disc.DMSId = t.Id
				Where t.Id IS NULL AND rev.EntityType = 1 AND ReviewerType = @EntityFilterType
				AND (@EntityFilter Like '%|' + cast(rev.ReviewerId as varchar) + '|%')		
				
		--Reviewer is setup on Owner table
		Insert Into #DMSIds(DMSId)
			Select Distinct disc.DMSId
				From dbo.tblDMSEntityReviewer rev Inner Join 
					 dbo.tblDMSDisclosure disc ON disc.OwnerID = rev.EntityId Left Join 
					 #DMSIds t ON disc.DMSId = t.Id
				Where t.Id IS NULL AND rev.EntityType = 3 AND ReviewerType = @EntityFilterType
				AND (@EntityFilter Like '%|' + cast(rev.ReviewerId as varchar) + '|%')	
	End
	--DMS FILTER -END

	--DEBUG
	--Select @UserType AS UserType, @EntityFilterType AS EntityFilterType, @EntityFilter AS EntityFilter, @IsDMSReviewer AS IsDMSReviewer
	--select * from #DMSIds

	-- translate simple search to advanced search
	If @SearchMode = @BASIC_Search Begin
		Insert Into @tmpSearchFields ( FieldId, SearchTerm, ScreenId )
			Select fld.FieldId, @SearchTerm, fld.ScreenId
				From tblGSField fld With(NoLock) Inner Join tblGSScreen scr With(NoLock) On fld.ScreenId = scr.ScreenId
				Where (fld.IsEnabled = 1) And (scr.IsEnabled =1) And (@SysScreenTypes Is Null Or @SysScreenTypes Like '%|' + scr.SystemType + '-' + scr.ScreenCode + '|%')
	End
	Else Begin
		--Insert Into @tmpSearchFields ( FieldId, SearchTerm, ScreenId )
		--	Select tmp.FieldId, tmp.SearchTerm , fld.ScreenId
		--		From @TVPFilterFields tmp INNER JOIN tblGSField fld With(NoLock) On tmp.FieldId = fld.FieldId
		--		Where (fld.IsEnabled = 1)
		Insert Into @tmpSearchFields ( FieldId, ScreenId, IsProcessed, OrderEntry )
			Select Distinct tmp.FieldId, fld.ScreenId, 0, tmp.OrderEntry
				From @TVPFilterFields tmp INNER JOIN tblGSField fld With(NoLock) On tmp.FieldId = fld.FieldId
				Where (fld.IsEnabled = 1)
		-- consider duplicate field entries with different search terms
		While Exists(Select 1 From @tmpSearchFields Where IsProcessed = 0) Begin
			Set @SearchTerm = ''
			If (@UseCustomSQL = 1) 
				Begin
					Select Top 1 @Id = OrderEntry From @tmpSearchFields Where IsProcessed = 0
					Select @SearchTerm = Case When @SearchTerm = '' Then SearchTerm 
											  When CHARINDEX(SearchTerm, @SearchTerm) > 0 Then @SearchTerm  
											  Else @SearchTerm End
							From @TVPFilterFields Where OrderEntry = @Id
					Update @tmpSearchFields Set SearchTerm = @SearchTerm, IsProcessed = 1 Where OrderEntry = @Id
				End
			Else 
				Begin
					Select Top 1 @Id = FieldId From @tmpSearchFields Where IsProcessed = 0
					Select @SearchTerm = Case When @SearchTerm = '' Then SearchTerm 
											  When CHARINDEX(SearchTerm, @SearchTerm) > 0 Then @SearchTerm  
											  Else @SearchTerm  + @Delim + SearchTerm End
							From @TVPFilterFields Where FieldId = @Id
					Update @tmpSearchFields Set SearchTerm = @SearchTerm, IsProcessed = 1 Where FieldId = @Id
				End
			
		End
	End 

	--DEBUG
	--select * from @TVPFilterFields
	--select * from @tmpSearchFields

	-- temp work table 
	Declare @tmpWorkTable TABLE (	Id int Identity, ScreenId int, TableId int, FieldId int, KeyField varchar(20), 
								TableName varchar(1000), TableAlias varchar(20), EntityROFilter varchar(50), EntityFilterTypes varchar(50), TableOrder int, 
								FieldName varchar(50), FieldLabel nvarchar(50), SQLFunction nvarchar(max), SQLWhere nvarchar(max),
								IsInResultLabel bit, IsInWhere bit, SearchTerm nvarchar(1000),
								IsProcessed bit, IsROEnabled bit, ParentKeyField varchar(20)
								)
	-- dump all fields to work table
	Insert Into @tmpWorkTable ( ScreenId, TableId, FieldId, KeyField, TableName, TableAlias, 
							EntityROFilter, EntityFilterTypes, TableOrder, FieldName, 
							FieldLabel, SQLFunction, SQLWhere, IsInResultLabel, IsProcessed, IsInWhere, SearchTerm, IsROEnabled, ParentKeyField )
		SELECT scr.ScreenId, tbl.TableId, fld.FieldId, tbl.KeyField, tbl.TableName, tbl.TableAlias, 
					tbl.EntityROFilter, IsNull(tbl.EntityFilterTypes,''), IsNull(tbl.EntryOrder,1), tbl.TableAlias + '.' + fld.FieldName, 
					fld.FieldLabel, fld.SQLFunction, fld.SQLWhere, fld.IsInResultLabel, 0, 0, '', IsROEnabled, IsNull(tbl.ParentKeyField, '')
			From dbo.tblCPiSystems AS cpiSys INNER JOIN 
				 dbo.tblGSSystem AS sys With(NoLock) ON cpiSys.SystemType = sys.SystemType INNER JOIN 
                 dbo.tblGSScreen AS scr With(NoLock) ON sys.SystemType = scr.SystemType INNER JOIN
                 dbo.tblGSTable AS tbl With(NoLock) ON scr.ScreenId = tbl.ScreenId INNER JOIN
                 dbo.tblGSField AS fld With(NoLock) ON tbl.TableId = fld.TableId Inner Join
				 (Select Distinct ScreenId From @tmpSearchFields) As tmp On fld.ScreenId = tmp.ScreenId
			WHERE (sys.IsEnabled = 1) AND (cpiSys.IsEnabled = 1) AND (scr.IsEnabled = 1) AND (tbl.IsEnabled = 1) AND (tbl.IsDocContent = 0) AND (fld.IsEnabled = 1)
			Order By scr.ScreenId, tbl.TableId, fld.EntryOrder

	-- mark fields in the Where clause
	Update wrk Set IsInWhere = 1, SearchTerm = tmp.SearchTerm
		From @tmpWorkTable wrk Inner Join @tmpSearchFields tmp On wrk.FieldId = tmp.FieldId

	-- remove fields that are not in the label/select or where clause
	Delete From @tmpWorkTable Where IsInResultLabel = 0 And IsInWhere = 0

	-- sentinel record
	Insert Into @tmpWorkTable ( ScreenId, TableId, SearchTerm, IsProcessed ) Values ( -1, -1, 'x', 0 )			

	-- TEST ONLY -overrides for entity/RO filters
	--Set @HasEntityFilterOn = 1						-- for testing entity/RO filter
	--Set @EntityFilterType = '1'						-- for testing entity/RO filter
	--Set @EntityFilterSuffix = '_client'				-- for testing entity/RO filter
	-- TEST ONLY

	--DEBUG
	--SELECT * FROM @tmpWorkTable

	--Prepare queries and dump into @tempData
	Declare @tempData TABLE (Id int Identity, ScreenId int, TableId int, ParentKey nvarchar(max), TableOrder int, ScreenSQLFrom nvarchar(max), ScreenSQLWhere nvarchar(max),  ScreenSQLSelect nvarchar(max), IsProcessed int, MoreFrom nvarchar(max), MoreWhere nvarchar(max))
	Declare @TableParentSQLFrom nvarchar(max)='',@TableSQLFrom nvarchar(max)='',@TableSQLWhere nvarchar(max)='',@TableSQLSelect nvarchar(max)=''
	Declare @IsROEnabled int
	Declare @TableParentKeyField varchar(20)
	Declare @ParentTableAlias varchar(20)

	While Exists(Select 1 From @tmpWorkTable Where IsProcessed = 0) Begin
		Select Top 1 @Id = Id, @ScreenId = ScreenId, @TableId = TableId, @KeyField = IsNull(KeyField,''), 
							@TableName = TableName, @TableAlias = TableAlias,
							@EntityROFilter = EntityROFilter, @EntityFilterTypes = IsNull(EntityFilterTypes, ''), @TableOrder = TableOrder, 
							@FieldName = FieldName, @FieldLabel = FieldLabel, 
							@SQLFunction = IsNull(SQLFunction,''), @SQLWhere = IsNull(SQLWhere,''), 
							@IsInResultLabel = IsInResultLabel, @IsInWhere = IsInWhere, @SearchTerm = SearchTerm,
							@IsROEnabled = IsROEnabled,
							@TableParentKeyField = IsNull(ParentKeyField, '')
			From @tmpWorkTable Where IsProcessed = 0 Order By Id
		
		Update @tmpWorkTable Set IsProcessed = 1 Where Id = @Id

		If (@ScreenId <> @OldScreenId) Begin
			-- add additional filters such as clientcode, clientname, etc.
			If (@MoreFilterCount > 0) Begin
				Select Top 1 @MoreFrom = FromExpr, @MoreWhere = WhereExpr
					From dbo.fnGS_GetANDCriteria (@OldScreenId, @TVPAndFilters)
				If IsNull(@MoreFrom,'') <> '' Begin						
					Update @tempData
					Set MoreFrom = @MoreFrom, 
						MoreWhere = @MoreWhere
					Where ScreenId = @OldScreenId

					Set @MoreFrom=''
					Set @MoreWhere=''
				End
			End	
			Set @OldScreenId = @ScreenId		
		End
		
		If (@TableId <> @OldTableId) Begin
			-- control break - new table; add table to From expr of screen
			If (@TableOrder = 1) Begin
				-- parent table
				Set @TableParentSQLFrom = ''				
				Set @TableParentSQLFrom = @TableName + ' ' + @TableAlias
				Set @ParentKeyField = @KeyField
				Set @ParentKey = @TableAlias + '.' + @ParentKeyField	
				Set @ParentTableAlias = @TableAlias
				-- short-circuit JOIN with filter queries, if there are entity/RO filters
				If @HasEntityFilterOn = 1 Or @HasRespOfficeOn = 1 Begin
					Set @EntityROFilterSuffix = ''
					-- check if entity filter applies to this table (If '1|2|3|4|5' Like '%1%' Print 'filter' Else Print 'no filter')
					If (@HasEntityFilterOn = 1 And @EntityFilterTypes > '' And @EntityFilterTypes Like '%' + @EntityFilterType + '%') Begin
						Set @EntityROFilterSuffix = @EntityFilterSuffix
					End

					If (@HasRespOfficeOn = 1 AND @IsROEnabled = 1) Set @EntityROFilterSuffix += '_RO'

					If (@EntityROFilterSuffix > '') Begin
						Set @TableParentSQLFrom = @TableParentSQLFrom + ' INNER JOIN ' + @EntityROFilter + @EntityROFilterSuffix + ' f ' +
													'On ' + @ParentKey + ' = f.' + @KeyField
					End
				End	
				
				-- add DMS filter (adapted from original global search logic)			
				IF (@ScreenId IN (Select ScreenId From #DMSScreenIds) AND @UserType IN (1,2)) Begin				
					Set @TableParentSQLFrom = @TableParentSQLFrom + ' INNER JOIN #DMSIds t ON ' + @TableAlias + '.DMSId = t.DMSId '									
				End	
			End
			Else Begin
				-- child table
				If @KeyField = '' Set @KeyField = @ParentKeyField				
				--Set @TableSQLFrom = ' LEFT JOIN ' + @TableName + ' ' + @TableAlias + ' On ' + @ParentKey + ' = ' + @TableAlias + '.' + @KeyField

				-- child table is parent table
				If @TableParentKeyField > ''
				Begin
					Set @TableSQLFrom = ' INNER JOIN ' + @TableName + ' ' + @TableAlias + ' On ' + @ParentTableAlias + '.' + @TableParentKeyField + ' = ' + @TableAlias + '.' + @TableParentKeyField
				End
				Else 
				Begin
					Set @TableSQLFrom = ' LEFT JOIN ' + @TableName + ' ' + @TableAlias + ' On ' + @ParentKey + ' = ' + @TableAlias + '.' + @KeyField
				End
			End			
			
			INSERT INTO @tempData(ScreenId, TableId, TableOrder, ParentKey, ScreenSQLFrom, ScreenSQLWhere, ScreenSQLSelect, IsProcessed)
			VALUES (@OldScreenId, @TableId, @TableOrder, @ParentKey, @TableParentSQLFrom + ' ' + @TableSQLFrom, SUBSTRING(@TableSQLWhere, CHARINDEX('OR', @TableSQLWhere)+2, LEN(@TableSQLWhere)), @TableSQLSelect, 0)	
			
			UPDATE @tempData
			SET ScreenSQLWhere = SUBSTRING(@TableSQLWhere, CHARINDEX('OR', @TableSQLWhere)+2, LEN(@TableSQLWhere)),
			ScreenSQLSelect = @TableSQLSelect
			WHERE TableId = @OldTableId

			Set @TableSQLWhere=''
			Set @TableSQLSelect=''
			Set @TableSQLFrom = ''

			Set @OldTableId = @TableId
		End
			
		-- skip sentinel record
		If @ScreenId < 0 Continue		

		-- escape single quote in search term
		Set @SearchTerm = Replace(@SearchTerm, @SQuote, @SQuoteEsc)		

		-- select field
		If @IsInResultLabel = 1 Begin			
			Set @TableSQLSelect = @TableSQLSelect + '+'', ''+''' + @FieldNameMarkerStart + '' + @FieldLabel + '' + @FieldNameMarkerEnd + '' 
							+ ': ''+ dbo.fnGS_MarkSearchTerm(ISNULL(' + 
								Case When @SQLFunction = '' 
									Then @FieldName 
									Else Replace(@SQLFunction, '@Param1000', @SQuote + @SearchTerm + @SQuote) 
								End
							+ ',''''),''' + @SearchTerm + ''', ''' + @SearchTermMarkerStart + ''', ''' + @SearchTermMarkerEnd +  ''', ''' + @Delim + ''')'
		End

		-- where expr
		If (@IsInWhere = 1) Begin
			If IsNull(@SQLWhere,'') = '' Begin				
				Select @SearchTerm = IsNull(STRING_AGG('(' + @FieldName + ' Like N''%' + value + '%'')', ' OR '), '""') From STRING_SPLIT(@SearchTerm, '|');				
				Set @TableSQLWhere = @TableSQLWhere + ' OR ' + @SearchTerm	
			End
			Else Begin				
				Select @SearchTerm = IsNull(STRING_AGG('"' + value + '*"', ' OR '), '""') From STRING_SPLIT(@SearchTerm, '|');
				Set @SQLWhere = Replace(@SQLWhere, '@Param2000', @SQuote + @SearchTerm + @SQuote)				
				Set @TableSQLWhere = @TableSQLWhere + ' OR (' + @SQLWhere + ')'	
			End
		End

		
	End

	--DEBUG
	--SELECT * FROM @tempData
	--SELECT * FROM @TVPAndFilters
	--SELECT * FROM @tmpSearchFields
	
	--PREPARE QUERIES TO GET MATCHED IDs -START
	--USE CUSTOM SQL
	IF (@UseCustomSQL = 1)
		BEGIN				
			Declare @tempCustomSQLWhere nvarchar(max) = ''	
			Declare @CustomParamDeclares nvarchar(max) = ''
			Declare @CustomParamList nvarchar(max) = ''
			Declare @CustomParamAssign nvarchar(max) = ''
			Declare @CustomFieldId int = 0, @CustomFieldEntryOrder int = 0, @CustomFieldStr nvarchar(max) = '', @CustomFieldDeclare nvarchar(max) = '', @CustomFieldParam nvarchar(50) = '', @tempMoreWhere nvarchar(max) = '', @tempMoreFrom nvarchar(max) = ''				
			Declare @tempCustomSQL TABLE (OrderEntry int, LogicalOperator varchar(10), LeftParen varchar(10), FieldId int, 
									SearchTerm nvarchar(1000), RightParen varchar(10), ScreenId int, IsProcessed bit, SQLWhere nvarchar(max))

			Select Top 1 @OldScreenId = ScreenId From @tempData Where IsProcessed = 0 Order By Id			
			While Exists(Select 1 From @tempData Where IsProcessed = 0) Begin
				Select Top 1 @Id = Id, 
				@ScreenSQLFrom = ScreenSQLFrom, @ScreenSQLWhere = ScreenSQLWhere, 
				@TableOrder = TableOrder, @ParentKey = ParentKey,
				@ScreenId = ScreenId, 
				@MoreFrom=MoreFrom,@MoreWhere=MoreWhere
				From @tempData Where IsProcessed = 0 Order By Id

				Update @tempData SET IsProcessed = 1 WHERE Id = @Id		
				
				If (@ScreenId <> @OldScreenId) 
				Begin
					Set @CustomFieldParam = ''
					Set @CustomFieldDeclare = ''						
					Set @CustomParamDeclares = ''
					Set @CustomParamList = ''
					Set @CustomParamAssign = ''					

					Insert Into @tempCustomSQL 
					Select tmp.OrderEntry, tmp.LogicalOperator, tmp.LeftParen, tmp.FieldId, tmp.SearchTerm, tmp.RightParen, tmp.ScreenId, tmp.IsProcessed, f.SQLWhere 
					From @tmpSearchFields tmp 
					left join tblGSField f on tmp.FieldId = f.FieldId 
					Where tmp.ScreenId = @OldScreenId
					
					While (Select Count(*) From @tempCustomSQL) > 0
					Begin
						Select Top 1 @CustomFieldId = FieldId, @CustomFieldEntryOrder = OrderEntry, @CustomFieldStr = SearchTerm, @SQLWhere = SQLWhere From @tempCustomSQL

						Set @CustomFieldParam = REPLACE(REPLACE('@Param_I_O', 'O', @CustomFieldEntryOrder), 'I', @CustomFieldId)
						
						Set @CustomFieldDeclare = 'DECLARE ' + @CustomFieldParam + ' nvarchar(4000) = '
						If IsNull(@SQLWhere,'') = '' Begin		
							Set @CustomFieldDeclare += 'N''%' + Replace(@CustomFieldStr, @SQuote, @SQuoteEsc) + '%'';'
						End
						Else Begin		
							Set @CustomFieldDeclare += 'N''"' + Replace(@CustomFieldStr, @SQuote, @SQuoteEsc) + '*"'';'							
						End
						
						Set @CustomParamDeclares += @CustomFieldDeclare
						Set @CustomParamList += @CustomFieldParam + ' nvarchar(4000),'
						Set @CustomParamAssign += @CustomFieldParam + '=' + @CustomFieldParam + ','

						Delete @tempCustomSQL Where OrderEntry = @CustomFieldEntryOrder AND FieldId = @CustomFieldId
					End 

					Select @tempCustomSQLWhere = FieldValue From @TVPAndFilters Where FieldName = 'customsql_' + CAST(@OldScreenId AS nvarchar)

					Set @ScreenSQL = 'INSERT Into #tempGSMatchedIds (ScreenId, KeyId) ' + 
									+ 'Select Distinct ' + CAST(@OldScreenId AS nvarchar) + ',' + @tempParentKey 
									+ ' FROM ' + @tempScreenSQLFrom 
									+ Case When ISNULL(@tempMoreFrom, '') > ''
										Then ' ' + @tempMoreFrom
										Else '' End
									+ ' WHERE (' + @tempCustomSQLWhere + ')'
									+ Case When ISNULL(@tempMoreWhere, '') > ''
										Then ' AND (' + Replace(@tempMoreWhere, @SQuote, @SQuoteEsc) + ')'
										Else '' End
									+ ';'
					
					Set @ScreenSQL = @CustomParamDeclares + N'SET @TempSQL = N''' 
									+ @ScreenSQL + ''';EXEC sp_executesql @TempSQL,N''' 
									+ SUBSTRING(@CustomParamList,0,LEN(@CustomParamList)) + ''',' 
									+ SUBSTRING(@CustomParamAssign,0,LEN(@CustomParamAssign)) + ';'
					
					Set @AllSQL += @ScreenSQL 
					Set @OldScreenId = @ScreenId					
					Set @tempScreenSQLFrom = ''
					Set @tempParentKey = ''
					Set @tempMoreWhere = ''
					Set @tempMoreFrom = ''
				End		

				If (@TableOrder = 1) Begin 					
					Set @tempScreenMainTableSQLFrom = @ScreenSQLFrom
					Set @tempScreenSQLFrom = @tempScreenMainTableSQLFrom 
					Set @tempParentKey = @ParentKey
					Set @tempMoreWhere = @MoreWhere
					Set @tempMoreFrom = @MoreFrom
				End
				Else Begin 
					If (@ScreenSQLWhere <> '' AND @ScreenSQLWhere Is Not Null)
					Begin
						Set @tempScreenSQLFrom += REPLACE(@ScreenSQLFrom, @tempScreenMainTableSQLFrom, '') 
					End
				End				
			End			
			
		END
	--NOT USING CUSTOM SQL
	ELSE 
		BEGIN			
			DELETE FROM @tempData WHERE ScreenId < 1

			While Exists(Select 1 From @tempData Where IsProcessed = 0) Begin
				Select Top 1 @Id = Id, @ScreenSQLFrom = ScreenSQLFrom, @ScreenSQLWhere = ScreenSQLWhere, @ParentKey = ParentKey, @ScreenId = ScreenId, @MoreFrom=MoreFrom,@MoreWhere=MoreWhere
				From @tempData Where IsProcessed = 0 Order By Id

				Update @tempData SET IsProcessed = 1 WHERE Id = @Id		
				
				If (@ScreenSQLWhere <> '' AND @ScreenSQLWhere Is Not Null)
				Begin
					Set @ScreenSQL = 'INSERT Into #tempGSMatchedIds (ScreenId, KeyId) ' + 
												+ 'Select Distinct ' + CAST(@ScreenId AS nvarchar) + ',' + @ParentKey 
												+ ' FROM ' + @ScreenSQLFrom 
												+ Case When ISNULL(@MoreFrom, '') > ''
													Then ' ' + @MoreFrom
													Else '' End
												+ ' WHERE (' + @ScreenSQLWhere + ')'
												+ Case When ISNULL(@MoreWhere, '') > ''
													Then ' AND (' + @MoreWhere + ')'
													Else '' End
												+ ';'			

					Set @AllSQL += @ScreenSQL 	
				End
			End
		END
	--PREPARE QUERIES TO GET MATCHED IDs -END

	If (@UseCustomSQL = 1)
		Set @AllSQL = 'DECLARE @TempSQL nvarchar(max)=N'''';' + @AllSQL

	--DEBUG	
	--Select @AllSQL
	

	--EXEC QUERIES TO FIND IDs -START
	If Object_Id('tempdb..#tempGSMatchedIds') Is Not Null
		Drop Table #tempGSMatchedIds
		
	Create Table #tempGSMatchedIds (
		Id int Identity, ScreenId int, KeyId int
	)

	Begin Try
		Exec sp_executesql @AllSQL	  
	End Try  
	Begin Catch
		Throw
	End Catch  	

	Set @AllSQL = N''
	--EXEC QUERIES TO FIND IDs -END	

	--DEBUG
	--SELECT * FROM #tempGSMatchedIds
		

	--PREAPRE QUERIES TO GET DISPLAY DATA FROM MATCHED IDs -START	
	--SENTINEL RECORD
	INSERT INTO @tempData (ScreenId, TableId, ParentKey, TableOrder, ScreenSQLFrom, ScreenSQLWhere, ScreenSQLSelect, IsProcessed)
	VALUES (0, 0, '', 0, '', '', 'ScreenSQLSelect', 0)
	
	Select Top 1 @OldScreenId = ScreenId
		From @tempData 
		Where ScreenSQLSelect <> '' And (ScreenId in (Select Distinct ScreenId From #tempGSMatchedIds) OR ScreenId = 0) 
		Order By Id

	While Exists(Select 1 From @tempData Where ScreenSQLSelect <> '' And (ScreenId in (Select Distinct ScreenId From #tempGSMatchedIds) OR ScreenId = 0)) Begin
		Select Top 1 @Id = Id, 
		@ScreenSQLFrom = ScreenSQLFrom, @ScreenSQLWhere = ScreenSQLWhere, @ScreenSQLSelect = ScreenSQLSelect, 		
		@TableOrder = TableOrder,
		@ParentKey = ParentKey, @ScreenId = ScreenId
		From @tempData Where ScreenSQLSelect <> '' And (ScreenId in (Select Distinct ScreenId From #tempGSMatchedIds) OR ScreenId = 0)
		Order By Id		

		Update @tempData
		Set ScreenSQLSelect = ''
		Where Id = @Id
				
		If (@ScreenId <> @OldScreenId) 
		Begin
			If (@tempScreenSQLSelect > '') 
			Begin
				SELECT @tempScreenMatchedIds = STUFF((SELECT DISTINCT ',' + CAST(KeyId AS nvarchar)
														FROM #tempGSMatchedIds
														WHERE ScreenId = a.ScreenId 
														FOR XML PATH (''))
														  , 1, 1, '')
												FROM #tempGSMatchedIds AS a
												WHERE ScreenId = @OldScreenId
												GROUP BY ScreenId

				Set @ScreenSQL = 'INSERT Into #tmpGSSearch (ScreenId, KeyField, FieldValues) ' + 
											'SELECT Distinct ' + cast(@OldScreenId as varchar) +', ' + @tempScreenParentKey + + ', ' + SubString(@tempScreenSQLSelect,7,Len(@tempScreenSQLSelect)-6) +  ' ' +
												'FROM ' + @tempScreenSQLFrom + ' ' +
											'WHERE ' + @tempScreenParentKey + ' IN (' + @tempScreenMatchedIds + ');'											

				Set @AllSQL += @ScreenSQL
				Set @OldScreenId = @ScreenId
				Set @tempScreenSQLSelect = ''
				Set @tempScreenSQLFrom = ''
			End
		End		

		If (@TableOrder = 1) Begin 
			Set @tempScreenParentKey = @ParentKey
			Set @tempScreenMainTableSQLFrom = @ScreenSQLFrom
			Set @tempScreenSQLFrom = @tempScreenMainTableSQLFrom 
		End
		Else Begin 
			Set @tempScreenSQLFrom += REPLACE(@ScreenSQLFrom, @tempScreenMainTableSQLFrom, '') 
		End

		If (@ScreenId = @OldScreenId) Begin
			Set @tempScreenSQLSelect += @ScreenSQLSelect
		End

	End
	--PREAPRE QUERIES TO GET DISPLAY DATA FROM MATCHED IDs -END	

	--DEBUG
	--SELECT @AllSQL
		   	 
	--EXEC QUERIES TO GET DISPLAY DATA FROM MATCHED IDs AND RETURN -START
	If Object_Id('tempdb..#tmpGSSearch') Is Not Null
		Drop Table #tmpGSSearch
	
	Create Table #tmpGSSearch (
		ScreenId int,
		KeyField int,
		FieldValues nvarchar(max) 
	)
	Exec sp_executesql @AllSQL

	Select Replace(scr.ViewRoute,N'{KeyId}',tmp.KeyField) As Link, scr.ScreenName,  [sys].SystemName, tmp.FieldValues
		From #tmpGSSearch tmp Inner Join 
				tblGSScreen scr With(NoLock) On tmp.ScreenId = scr.ScreenId Inner Join 
				tblGSSystem [sys] With(NoLock) On scr.SystemType = [sys].SystemType
	--EXEC QUERIES TO GET DISPLAY DATA FROM MATCHED IDs AND RETURN -END
End

GO




/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationDocView]    Script Date: 10/4/2023 9:54:00 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER     PROCEDURE [dbo].[procSysDocumentVerificationDocView]
(@SortCol varchar(100) = null, @SortOrder varchar(5) = '')
AS	
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	--Default sortCol
	If (IsNull(@SortCol, '') = '')
		SET @SortCol = 'UploadedDate'

	-- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, DocId int null )
	    If @SortCol In ( 'DueDate', 'BaseDate', 'UploadedDate', 'FilDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], DocId )
					Select [System], DocId 
						From #tmpDV Order By SortColumnDate Desc,[System]
			Else
				Insert Into @tmpSort ( [System], DocId )
					Select [System], DocId 
						From #tmpDV Order By SortColumnDate,[System]
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], DocId )
					Select [System], DocId 
						From #tmpDV Order By SortColumnText Desc,[System] 
			Else
				Insert Into @tmpSort ( [System], DocId )
					Select [System], DocId 
						From #tmpDV Order By SortColumnText,[System]	
	
 		-- return select
		Select [VerifyId], [ActionTypeID], [DocId], [System], [DocName], [DocFileName], [ParentId], [UploadedDate],
			[ActionType], [CaseNumber], [Country], [SubCase], [CaseType], [Title], [AppNumber], [FilDate], [Status], [Attorneys], [Responsible]
			From 
			(	-- Patent --
				Select 
					ISNULL(vef.VerifyId, 0) AS [VerifyId],
				    ISNULL(act.ActionTypeID, 0) AS [ActionTypeID], 						
					doc.DocId, 
					tmp.[System], 
					doc.DocName,
					f.DocFileName, 
					folder.DataKeyValue AS ParentId,
					f.DateCreated AS UploadedDate,
					ISNULL(act.ActionType, '') AS [ActionType], 
					app.CaseNumber, 
					app.Country, 
					app.SubCase, 
					app.CaseType,
					app.AppTitle AS Title,
					app.AppNumber AS AppNumber,
					app.FilDate AS FilDate,
					app.ApplicationStatus AS [Status],
					ISNULL(Stuff(Case When IsNull(inv.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(inv.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(inv.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(inv.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(inv.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End							
									, 1, 1, ''), '') AS Attorneys,
					[Responsible] = Case When IsNull(doc.UserId, '') <> '' Then IsNull(usr.FirstName, '') + ' ' + IsNull(usr.LastName, '')
										 When IsNull(doc.GroupId, 0) > 0 Then grp.[Name] Else '' End
				From @tmpSort tmp
					INNER JOIN tblDocDocument doc On tmp.DocId = doc.DocId
					LEFT Join tblDocVerification vef On doc.DocId = vef.DocId 				
					Inner Join tblDocFile f on doc.FileId = f.FileId
					Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'CA' and folder.DataKey = 'AppId'	
					LEFT JOIN tblPatActionType act on vef.ActionTypeID = act.ActionTypeID
					INNER JOIN tblPatCountryApplication app on app.AppId = folder.DataKeyValue
					INNER JOIN tblPatInvention inv on app.InvId = inv.InvId
					LEFT JOIN tblAttorney a1 on inv.Attorney1ID = a1.AttorneyID
					LEFT JOIN tblAttorney a2 on inv.Attorney2ID = a2.AttorneyID
					LEFT JOIN tblAttorney a3 on inv.Attorney3ID = a3.AttorneyID
					LEFT JOIN tblAttorney a4 on inv.Attorney4ID = a4.AttorneyID
					LEFT JOIN tblAttorney a5 on inv.Attorney5ID = a5.AttorneyID
					LEFT JOIN tblCPiUsers usr on doc.UserId = usr.Id
					LEFT JOIN tblCPiGroups grp on doc.GroupId = grp.Id
				Where tmp.[System] = 'P' 
					AND (vef.DocId IS NULL OR (vef.ActionTypeID > 0))
				Union
				
				-- Trademark
				Select  
					ISNULL(vef.VerifyId, 0) AS [VerifyId],
				    ISNULL(act.ActionTypeID, 0) AS [ActionTypeID], 						
					doc.DocId, 
					tmp.[System], 
					doc.DocName, 					
					f.DocFileName, 
					folder.DataKeyValue AS ParentId,
					f.DateCreated AS UploadedDate,
					ISNULL(act.ActionType, '') AS [ActionType], 
					tmk.CaseNumber, 
					tmk.Country, 
					tmk.SubCase, 
					tmk.CaseType, 
					tmk.TrademarkName AS Title,
					tmk.AppNumber AS AppNumber,
					tmk.FilDate AS FilDate,
					tmk.TrademarkStatus AS [Status],
					ISNULL(Stuff(Case When IsNull(tmk.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(tmk.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(tmk.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(tmk.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(tmk.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End							
									, 1, 1, ''), '') AS Attorneys,
					[Responsible] = Case When IsNull(doc.UserId, '') <> '' Then IsNull(usr.FirstName, '') + ' ' + IsNull(usr.LastName, '')
										 When IsNull(doc.GroupId, 0) > 0 Then grp.[Name] Else '' End
				From @tmpSort tmp
					INNER JOIN tblDocDocument doc On tmp.DocId = doc.DocId
					LEFT Join tblDocVerification vef On doc.DocId = vef.DocId
					Inner Join tblDocFile f on doc.FileId = f.FileId
					Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'Tmk' and folder.DataKey = 'TmkId'	
					LEFT JOIN tblTmkActionType act on vef.ActionTypeID = act.ActionTypeID
					INNER JOIN tblTmkTrademark tmk on tmk.TmkId = folder.DataKeyValue					
					LEFT JOIN tblAttorney a1 on tmk.Attorney1ID = a1.AttorneyID
					LEFT JOIN tblAttorney a2 on tmk.Attorney2ID = a2.AttorneyID
					LEFT JOIN tblAttorney a3 on tmk.Attorney3ID = a3.AttorneyID
					LEFT JOIN tblAttorney a4 on tmk.Attorney4ID = a4.AttorneyID
					LEFT JOIN tblAttorney a5 on tmk.Attorney5ID = a5.AttorneyID
					LEFT JOIN tblCPiUsers usr on doc.UserId = usr.Id
					LEFT JOIN tblCPiGroups grp on doc.GroupId = grp.Id
				Where tmp.[System] = 'T' 
					AND (vef.DocId IS NULL OR (vef.ActionTypeID > 0))
				Union
				
				---- General Matters
				Select  
					ISNULL(vef.VerifyId, 0) AS [VerifyId],
				    ISNULL(act.ActionTypeID, 0) AS [ActionTypeID], 						
					doc.DocId, 
					tmp.[System], 
					doc.DocName, 					
					f.DocFileName, 
					folder.DataKeyValue AS ParentId,
					f.DateCreated AS UploadedDate,
					ISNULL(act.ActionType, '') AS [ActionType], 
					mat.CaseNumber, 
					'' AS Country, 
					mat.SubCase, 
					mat.MatterType AS CaseType, 
					mat.MatterTitle AS Title,
					'' AS AppNumber,
					mat.EffectiveOpenDate AS FilDate,
					mat.MatterStatus AS [Status],
					ISNULL(Stuff(Case When IsNull(matatty.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(matatty.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(matatty.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(matatty.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(matatty.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End							
									, 1, 1, ''), '') AS Attorneys,
					[Responsible] = Case When IsNull(doc.UserId, '') <> '' Then IsNull(usr.FirstName, '') + ' ' + IsNull(usr.LastName, '')
										 When IsNull(doc.GroupId, 0) > 0 Then grp.[Name] Else '' End
				From @tmpSort tmp
					INNER JOIN tblDocDocument doc On tmp.DocId = doc.DocId
					LEFT Join tblDocVerification vef On doc.DocId = vef.DocId
					Inner Join tblDocFile f on doc.FileId = f.FileId
					Inner Join tblDocFolder folder on doc.FolderId = folder.FolderId and folder.ScreenCode LIKE 'GM' and folder.DataKey = 'MatId'	
					LEFT JOIN tblGMActionType act on vef.ActionTypeID = act.ActionTypeID
					INNER JOIN tblGMMatter mat on mat.MatId = folder.DataKeyValue
					Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id,[4] as Attorney4Id,[5] as Attorney5Id   from 
										(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
										Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
							on matatty.MatId=mat.MatId
					Left Join tblAttorney a1 With (NoLock) ON matatty.Attorney1ID = a1.AttorneyID
					Left Join tblAttorney a2 With (NoLock) ON matatty.Attorney2ID = a2.AttorneyID
					Left Join tblAttorney a3 With (NoLock) ON matatty.Attorney3ID = a3.AttorneyID
					Left Join tblAttorney a4 With (NoLock) ON matatty.Attorney4ID = a4.AttorneyID
					Left Join tblAttorney a5 With (NoLock) ON matatty.Attorney5ID = a5.AttorneyID
					LEFT JOIN tblCPiUsers usr on doc.UserId = usr.Id
					LEFT JOIN tblCPiGroups grp on doc.GroupId = grp.Id
				Where tmp.[System] = 'G' 
					AND (vef.DocId IS NULL OR (vef.ActionTypeID > 0))	
			) As tmp 
END
GO




/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActView]    Script Date: 10/4/2023 9:54:33 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER     PROCEDURE [dbo].[procSysDocumentVerificationActView]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null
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
				doc.DocName + Case When IsNull(doc.UserId, '') > '' Then ' (' + usr.FirstName + ' ' + usr.LastName + ')'
									When IsNull(doc.GroupId, 0) > 0 Then ' (' + grp.[Name] + ')'
									Else '' End AS DocName, 					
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
				LEFT JOIN tblCPiUsers usr on doc.UserId = usr.Id
				LEFT JOIN tblCPiGroups grp on doc.GroupId = grp.Id
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + Case When IsNull(doc.UserId, '') > '' Then ' (' + usr.FirstName + ' ' + usr.LastName + ')'
									When IsNull(doc.GroupId, 0) > 0 Then ' (' + grp.[Name] + ')'
									Else '' End AS DocName,					 
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				'' AS VerifiedBy,
				null AS VerifiedDate,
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
				LEFT JOIN tblCPiUsers usr on doc.UserId = usr.Id
				LEFT JOIN tblCPiGroups grp on doc.GroupId = grp.Id
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + Case When IsNull(doc.UserId, '') > '' Then ' (' + usr.FirstName + ' ' + usr.LastName + ')'
									When IsNull(doc.GroupId, 0) > 0 Then ' (' + grp.[Name] + ')'
									Else '' End AS DocName,					
				f.DocFileName, 
				folder.DataKeyValue AS ParentId,					
				tmp.[System] + CAST(act.ActId AS varchar) AS [FamilyId],
				tmp.[System] + '-' + CAST(act.ActId AS varchar) + '-' + CAST(dd.DDId AS varchar) AS [UId],
				ISNULL(act.ActionType, '') AS [ActionType], 
				act.BaseDate,
				'' AS VerifiedBy,
				null AS VerifiedDate,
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
				LEFT JOIN tblCPiUsers usr on doc.UserId = usr.Id
				LEFT JOIN tblCPiGroups grp on doc.GroupId = grp.Id
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
	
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
		ORDER BY sorted.xRowNo
	END

END
GO




/****** Object:  StoredProcedure [dbo].[procSysDocumentVerification]    Script Date: 10/4/2023 9:55:03 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[procSysDocumentVerification]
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
				--And (@IsVerified IS NULL OR (@IsVerified = 1 AND vef.VerifiedDate IS NOT NULL) OR (@IsVerified = 0 AND vef.VerifiedDate IS NULL))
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
				--And (@IsVerified IS NULL OR (@IsVerified = 1 AND vef.VerifiedDate IS NOT NULL) OR (@IsVerified = 0 AND vef.VerifiedDate IS NULL))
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
		exec procSysDocumentVerificationActView @SortCol=@SortCol,@SortOrder=@SortOrder,@UserName=@UserName
	End

END
GO



/****** Object:  StoredProcedure [dbo].[procDoc_TV_V2]    Script Date: 10/4/2023 9:50:37 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----------------------------------------------------
-- R10 DocMgt Tree view 
-- logic tightly coupled with KendoUI treeview
-- this sproc will return the children of a node
-- tree return data: Id, Text, HasChildren, Expanded, IsReadOnly, IconClass
----------------------------------------------------
ALTER    PROC [dbo].[procDoc_TV_V2] (
		@Id varchar(100)			-- pipe-delimited
									-- (1) SystemType	- P,T,G, etc.
									-- (2) ScreenCode	- Inv, CA, Tmk, etc.
									-- (3) DataKey		- 'InvId', 'AppId', 'TmkId', etc.
									-- (4) DataKeyValue	- actual value of InvId, AppId, TmkId, etc.
									-- (5) DocSource	- fixed (F, like logs,qe,efs,etc.), user (U, user-defined ), all (A) 
									-- (6) NodeType		- folder (F), document (D), root (R); or (??) possibly CPI child record (XX/RR) such as ctryapp, action, etc.
									-- (7) ParentId		- parent folderId; or (??) id of parent 
									-- (8) NodeId		- FolderId/DocId or possibly, CPi Id like InvId, AppId, TmkId, etc.

) 
As 
Begin
	Set NoCount On

	Declare @PatDocVerificationOn varchar(50), @TmkDocVerificationOn varchar(50), @GnmDocVerificationOn varchar(50)

	Select @PatDocVerificationOn = OptionValue FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey = 'IsDocumentVerificationOn'
	Select @TmkDocVerificationOn = OptionValue FROM tblPubOptions WHERE OptionKey='TMS' AND OptionSubKey = 'IsDocumentVerificationOn'
	Select @GnmDocVerificationOn = OptionValue FROM tblPubOptions WHERE OptionKey='GMS' AND OptionSubKey = 'IsDocumentVerificationOn'

	Declare @sqlView varchar(100), @sql varchar(max), @GroupScreenCodes varchar(255)
	Declare @detailFolderAction varchar(50), @detailDocumentAction varchar(50)
	Declare @True bit = 1, @False bit = 0

	-- temp tables vars	
	Declare @FolderId int, @Flag bit
	Declare @tmpTable as Table (Id varchar(100), DataKeyValue int, DataValue nvarchar(500))
	Declare @tmpGroup as Table (SystemType varchar(5), ScreenCode varchar(20), DataKey varchar(20), RootSQLView varchar(50), RootGroupSQLView varchar(50),GroupDisplayOrder int)
	Declare @tmpFixed as Table (FolderId int, DocName nvarchar(50), SqlView varchar(100), HasChildren bit, DetailAction varchar(50), IsProcessed bit)
	Declare @tmpUser  as Table (FolderId int, DocName nvarchar(50), HasChildren bit, DetailAction varchar(50), IsProcessed bit)
	Declare @tmpFlag as Table (FolderId int)
	Declare @tmpTree as Table (id varchar(100), [text] nvarchar(500), hasChildren bit, expanded bit, isReadOnly bit, detailAction varchar(50), fileIcon varchar(10))

	-- parameter vars
	Declare @SystemType varchar(5), @ScreenCode varchar(20)
	Declare @DataKey varchar(20), @DataKeyValue int
	Declare @DocSource varchar(10), @NodeType varchar(10)
	Declare @ParentId int
	Declare @NodeId int, @NodeIdstr varchar(50)
	Declare @IconClass varchar(50) = '',@RootSQLView varchar(50), @RootGroupSQLView varchar(50)

	-- extract parameter content to individual variables
	Exec procDoc_SplitTreeId @Id = @Id, @SystemType = @SystemType Output, @ScreenCode = @ScreenCode Output, @DataKey = @DataKey Output, @DataKeyValue = @DataKeyValue Output, 
							 @DocSource = @DocSource Output, @NodeType = @NodeType Output, @ParentId = @ParentId Output, @NodeId = @NodeId Output, @NodeIdstr = @NodeIdstr Output

	-- still empty tree, return root node
	If (@NodeType = '') Begin
		Select Top 1 @IconClass = IconClass From tblDocIcon Where FileExt = 'root'

		Select Top 1 @sqlView = RootSqlView, @GroupScreenCodes = GroupScreenCodes
			From tblDocControlMatterTree Where SystemType = @SystemType And ScreenCode = @ScreenCode
		If @sqlView = '' Or @sqlView Is Null Begin
			Select '-1' As id, 'Missing RootSqlView in Matter Tree' As [text], @False As hasChildren, @False As expanded, @True As isReadOnly, '' As detailAction, '' As fileIcon, @IconClass As iconClass
			Return
		End

		Set @NodeType = 'root'		-- root node
		Set @DocSource = 'all'		-- pull all doc source, when expanded				

		If @GroupScreenCodes > '' 
		Begin
		   Insert Into @tmpGroup(SystemType,ScreenCode,DataKey,RootSQLView,RootGroupSQLView,GroupDisplayOrder)
		   Select SystemType,ScreenCode,DataKey,RootSQLView,RootGroupSQLView,GroupDisplayOrder From tblDocControlMatterTree Where SystemType=@SystemType and @GroupScreenCodes Like '%|' + ScreenCode + '|%' Order By GroupDisplayOrder

		  Declare rst Cursor For
		  Select SystemType,ScreenCode,DataKey,RootSQLView, RootGroupSQLView From @tmpGroup Order by GroupDisplayOrder

		  Open rst 
		  Fetch Next From rst Into @SystemType,@ScreenCode,@DataKey,@RootSQLView,@RootGroupSQLView
		  While @@FETCH_STATUS = 0
		  Begin
		     Set @Id = @SystemType + '|' + @ScreenCode + '|' + @DataKey + '|{DataKeyValue}|' + @DocSource + '|' + @NodeType + '|0|0'

			 if @RootGroupSQLView is null or @RootGroupSQLView=''
			    Set @sql = 'Select ''' + @Id +  ''', [DataKeyValue], [Text] From ' + @RootSQLView + ' Where DataKeyValue = ' + cast(@DataKeyValue as varchar)
             Else
			    Set @sql = 'Select ''' + @Id +  ''', [DataKeyValue], [Text] From ' + @RootGroupSQLView + ' Where GroupId = ' + cast(@DataKeyValue as varchar)
			 
		     Insert Into @tmpTable(Id,DataKeyValue,DataValue) Exec (@sql)
			 
			Fetch Next From rst Into @SystemType,@ScreenCode,@DataKey,@RootSQLView,@RootGroupSQLView
		  End
		  Close rst
		  DeAllocate rst
		  Update @tmpTable Set Id=replace(Id,'{DataKeyValue}',DataKeyValue)

		End
		Else
		Begin
             Set @Id = @SystemType + '|' + @ScreenCode + '|' + @DataKey + '|' +  cast(@DataKeyValue as varchar) + '|' + @DocSource + '|' + @NodeType + '|0|0'
		
		     -- append record description to temptable
		     Set @sql = 'Select ''' + @Id +  ''', [Text] From ' + @sqlView + ' Where DataKeyValue = ' + cast(@DataKeyValue as varchar)
		     Insert Into @tmpTable(Id,DataValue) Exec (@sql)

			 -- include main record (ctryapp/tmk/gnm) for Document Verification module
			 If @ScreenCode = 'Act' AND ((@SystemType = 'P' AND @PatDocVerificationOn = 'yes') OR (@SystemType = 'T' AND @TmkDocVerificationOn = 'yes') OR (@SystemType = 'G' AND @GnmDocVerificationOn = 'yes')) Begin			 
				Set @Id = @SystemType + '|' 
						+ CASE WHEN @SystemType = 'P' Then 'CA|AppId' 
							WHEN @SystemType = 'T' Then 'Tmk|TmkId'
							WHEN @SystemType = 'G' Then 'GM|MatId' ELSE '' END						
						+ '|{DataKeyValue}|' + @DocSource + '|' + @NodeType + '|0|0'

				Set @sql = 'Select ''' + @Id +  ''', [DataKeyValue], [Text] From ' + @sqlView + '_docverification Where GroupId = ' + cast(@DataKeyValue as varchar)
				
				Insert Into @tmpTable(Id,DataKeyValue,DataValue) Exec (@sql)
				Update @tmpTable Set Id=replace(Id,'{DataKeyValue}',DataKeyValue) Where DataKeyValue IS NOT NULL
			 End			 
		End
		Select Id, DataValue As [text], @True As hasChildren, @True As expanded, @False As isReadOnly, '' as DetailAction, @IconClass As iconClass
			From @tmpTable tmp

		Return
	End	
	
	-- expand folder node
	If (@NodeType In ('root', 'folder')) Begin

		-- get user-defined folders
		If (@DocSource = 'all' Or @DocSource = 'user') Begin
			-- 1) process all child folders

				Insert Into @tmpUser (FolderId, DocName, HasChildren, IsProcessed)
					Select FolderId, FolderName, 0,  0
						From tblDocFolder
						Where (SystemType = @SystemType) And (DataKey = @DataKey) And (DataKeyValue = @DataKeyValue) And (IsNull(ParentFolderId, 0) = @NodeId)
	
				While Exists(Select * From @tmpUser Where IsProcessed = @False) Begin
					Select Top 1 @FolderId = FolderId
						From @tmpUser Where IsProcessed = @False
			
					Set @Flag = @False
					If Exists(Select * From tblDocFolder Where ParentFolderId = @FolderId)				-- are there sub-folders?
						Set @Flag = @True
					Else If Exists(Select * From tblDocDocument Where FolderId = @FolderId)			-- are there files in this folder?
						Set @Flag = @True
					
					Update @tmpUser Set HasChildren = @Flag, IsProcessed = @True Where FolderId = @FolderId 
				End


				-- insert to tmp tree
				Insert Into @tmpTree (Id, [Text], HasChildren, Expanded, IsReadOnly, FileIcon)
					Select @SystemType + '|' + @ScreenCode + '|'  + @DataKey + '|' + cast(@DataKeyValue as varchar) + '|user|folder|' + @NodeIdstr + '|' + cast(FolderId as varchar)  As Id, 
							DocName As [Text], HasChildren, @False, @False, 'userfolder'
						From @tmpUser
			
			-- 2) process documents in folder's content (in tblDocDocument)
			
				Insert Into @tmpTree (Id, [Text], HasChildren, Expanded, IsReadOnly, FileIcon)
					Select  @SystemType + '|' + @ScreenCode + '|'  + @DataKey + '|' + cast(@DataKeyValue as varchar) + '|user|doc|' + @NodeIdstr + '|' + cast(DocId as varchar)  As Id, 
							folderDoc.DocName As [Text], @False, @False, @False, docFile.FileExt
					  From tblDocDocument AS folderDoc Left Outer Join
							tblDocFile AS docFile ON folderDoc.FileId = docFile.FileId
						Where folderDoc.FolderId = @NodeId 
							And folderDoc.FolderId <> 0	--exclude new documents from verification (not linked to any records)
		End
		
		Select Top 1 @IconClass = IconClass From tblDocIcon Where FileExt = 'filedefault'

		Select id, [text], hasChildren, expanded, isReadOnly, Case When IsNull(ico.IconClass,'') = '' Then @IconClass Else ico.IconClass End As iconClass,DetailAction 
			From @tmpTree tmp Left Outer Join tblDocIcon ico on tmp.fileIcon = ico.FileExt
		--Return
	End

End
GO




IF NOT EXISTS (SELECT 1 FROM tblCPiMenuPages WHERE Controller = 'DocumentVerification')
BEGIN
	INSERT INTO tblCPiMenuPages ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES ('Document Verification', 'DocumentVerification', 'Patent', '{"area":"Shared"}', 'CanAccessPatentDocumentVerification')

	INSERT INTO tblCPiMenuItems([ParentId], [Title], [PageId], [Url], [SortOrder], [IsEnabled], [Policy], [OpenInNewWindow], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
	VALUES ((SELECT Id FROM tblCPiMenuItems WHERE ParentId = 'Patent' AND Title = 'Documents'), 'Document Verification', (SELECT Id FROM tblCPiMenuPages WHERE Controller = 'DocumentVerification' AND [Action] = 'Patent'), null, 0, 1, 'CanAccessPatentDocumentVerification', null, null, null, GETDATE(), GETDATE())
END
GO

/* ty 20231004 */

/* jay 10/5/2023 begin */
/****** Object:  Table [dbo].[tblPatActionDueWebSvc]    Script Date: 10/4/2023 10:04:56 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatActionDueWebSvc]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[tblPatActionDueWebSvc](
	[EntityId] [int] IDENTITY(1,1) NOT NULL,
	[LogId] [int] NOT NULL,
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NOT NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[Attorney] [nvarchar](5) NULL,

 CONSTRAINT [PK_tblPatActionDueWebSvc] PRIMARY KEY CLUSTERED 
(
	[EntityId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO

/****** Object:  Table [dbo].[tblPatDueDateWebSvc]    Script Date: 10/4/2023 10:04:56 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatDueDateWebSvc]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[tblPatDueDateWebSvc](
	[EntityId] [int] IDENTITY(1,1) NOT NULL,
	[LogId] [int] NOT NULL,
	[ParentId] [int] NOT NULL,
	[ActionDue] [nvarchar](60) NOT NULL,
	[DueDate] [datetime2](7) NOT NULL,
	[Indicator] [nvarchar](20) NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[Attorney] [nvarchar](5) NULL,

 CONSTRAINT [PK_tblPatDueDateWebSvc] PRIMARY KEY CLUSTERED 
(
	[EntityId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO
/* jay 10/5/2023 end */

/* ty 20231005 */

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DriveItemId'
          AND Object_ID = Object_ID(N'dbo.tblDocVerification'))
BEGIN
    ALTER TABLE tblDocVerification
	ADD [DriveItemId] [nvarchar](250) NULL

	ALTER TABLE tblDocVerification
	ALTER COLUMN [DocId] [int] NULL
END
GO

IF EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS WHERE CONSTRAINT_NAME='IX_tblDocVerification_Unique')
BEGIN
	/****** Object:  Index [IX_tblDocVerification_Unique]    Script Date: 10/5/2023 3:21:20 PM ******/
	ALTER TABLE [dbo].[tblDocVerification] DROP CONSTRAINT [IX_tblDocVerification_Unique] WITH ( ONLINE = OFF )
END
GO

/****** Object:  Index [IX_tblDocVerification_Unique]    Script Date: 10/5/2023 3:21:21 PM ******/
ALTER TABLE [dbo].[tblDocVerification] ADD  CONSTRAINT [IX_tblDocVerification_Unique] UNIQUE CLUSTERED 
(
	[DriveItemId] ASC,
	[DocId] ASC,
	[ActionTypeID] ASC,
	[ActId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/* ty 20231005 */

/* ronald 20231006*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'NewDueDate' AND Object_ID = Object_ID(N'dbo.tblPatDueDateExtension'))
BEGIN
    ALTER TABLE tblPatDueDateExtension
	ADD  NewDueDate [datetime2](7),
	  LastDueDate [datetime2](7),
	  NextRunDate [datetime2](7),
	  LastRunDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'NewDueDate' AND Object_ID = Object_ID(N'dbo.tblTmkDueDateExtension'))
BEGIN
    ALTER TABLE tblTmkDueDateExtension
	ADD  NewDueDate [datetime2](7),
	  LastDueDate [datetime2](7),
	  NextRunDate [datetime2](7),
	  LastRunDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'NewDueDate' AND Object_ID = Object_ID(N'dbo.tblGMDueDateExtension'))
BEGIN
    ALTER TABLE tblGMDueDateExtension
	ADD  NewDueDate [datetime2](7),
	  LastDueDate [datetime2](7),
	  NextRunDate [datetime2](7),
	  LastRunDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'NewDueDate' AND Object_ID = Object_ID(N'dbo.tblDMSDueDateExtension'))
BEGIN
    ALTER TABLE tblDMSDueDateExtension
	ADD  NewDueDate [datetime2](7),
	  LastDueDate [datetime2](7),
	  NextRunDate [datetime2](7),
	  LastRunDate [datetime2](7)
END
go


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'StartDate' AND Object_ID = Object_ID(N'dbo.tblPatDueDateExtension'))
BEGIN
    ALTER TABLE tblPatDueDateExtension
	ADD  StartDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'StartDate' AND Object_ID = Object_ID(N'dbo.tblTmkDueDateExtension'))
BEGIN
    ALTER TABLE tblTmkDueDateExtension
	ADD  StartDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'StartDate' AND Object_ID = Object_ID(N'dbo.tblGMDueDateExtension'))
BEGIN
    ALTER TABLE tblGMDueDateExtension
	ADD  StartDate [datetime2](7)
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'StartDate' AND Object_ID = Object_ID(N'dbo.tblDMSDueDateExtension'))
BEGIN
    ALTER TABLE tblDMSDueDateExtension
	ADD  StartDate [datetime2](7)
END
go


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IsEnabled' AND Object_ID = Object_ID(N'dbo.tblPatDueDateExtension'))
BEGIN
    ALTER TABLE tblPatDueDateExtension
	ADD  IsEnabled bit default 1
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IsEnabled' AND Object_ID = Object_ID(N'dbo.tblTmkDueDateExtension'))
BEGIN
    ALTER TABLE tblTmkDueDateExtension
	ADD  IsEnabled bit default 1
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IsEnabled' AND Object_ID = Object_ID(N'dbo.tblGMDueDateExtension'))
BEGIN
    ALTER TABLE tblGMDueDateExtension
	ADD  IsEnabled bit default 1
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IsEnabled' AND Object_ID = Object_ID(N'dbo.tblDMSDueDateExtension'))
BEGIN
    ALTER TABLE tblDMSDueDateExtension
	ADD  IsEnabled bit default 1
END
go

update tblPatDueDateExtension set isenabled=1
update tblTmkDueDateExtension set isenabled=1
update tblGMDueDateExtension set isenabled=1
update tblDMSDueDateExtension set isenabled=1
go

/* ronald 20231006 end*/


DECLARE @ReleaseDate varchar(10) = '2023-10-06'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO