/* ty 20240424 */
/****** Object:  Table [dbo].[tblDMSClientReviewer_delete]    Script Date: 4/24/2024 9:12:35 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDMSClientReviewer_delete]') AND type in (N'U'))
DROP TABLE [dbo].[tblDMSClientReviewer_delete]
GO

UPDATE tblCPiWidgets
SET [Settings] = '{"ShowClient":true}'
WHERE ViewName = '_PatExpirationPatents' AND RepositoryMethodName = 'ExpiredPatentsWithActiveStatus'
GO
/* ty 20240424 end */

/*ronald 20240426*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procSysEFSPrint]		
		(	@Action int = 0, 
			@SystemType varchar(100) = null, @Country varchar(5) = null, 
			@DocType varchar(100) = null, @SubType varchar(100) = null, 
			@Signatory varchar(10) = null,
			@RecId int = 0, @PageNo int = 0, @NoOfPages int = 0,
			@UserId nvarchar(450)=null
		)
AS

	Set NoCount On
	
	Declare @EfsDocId int, @RecLimit varchar(50)
	Declare @MaxRec1 int, @MaxRec2 int, @MaxRec3 int
	Declare @FinalTimeZone varchar(100)
    Declare @CurrentDate datetime

	--If (CURRENT_TIMEZONE() Like '%(UTC)%' and @@SERVERNAME Like '%US%')
	If (@@SERVERNAME Like '%US%')
	Begin
	   Set @FinalTimeZone = 'Eastern Standard Time'
	   Set @CurrentDate = CONVERT(DATETIME,GETDATE() AT TIME ZONE 'UTC' AT TIME ZONE @FinalTimeZone)
	End
	Else
	   Set @CurrentDate=GETDATE()

	--**********************************
	--** return list of docs and pages
	--**********************************
	If (@Action = 0) Begin
	    Declare @CaseType varchar(3)
		Declare @tmpDoc Table ( EfsDocId int, DocType varchar(10), SubType varchar(10), RecLimit varchar(50), 
									   MaxRec1 int, MaxRec2 int, MaxRec3 int, NoOfPages int, IsProcessed bit )
		
		If @SystemType='Patent'
		   Select @CaseType=CaseType from tblPatCountryApplication Where AppId=@RecId

		Insert Into @tmpDoc ( EfsDocId, DocType, SubType, RecLimit, NoOfPages, IsProcessed)
			Select EfsDocId, DocType, SubType, RecLimit, 1, Case When RecLimit = '1' Or IsNull(RecLimit,'') = '' Then 1 Else 0 End
				From tblEFS With(NoLock) 
				Where  (IsNull(@SystemType,'') = '' Or SystemType = @SystemType) 
					And (IsNull(@DocType,'') = '' Or @DocType Like '%|' + DocType +'|%')
					And (IsNull(@SubType,'') = '' Or SubType = @SubType)
					And (IsNull(@Country,'') = '' Or Country = @Country Or (Country='' And SubType Like @CaseType + '%'))
					
	
		While (Select Count(*) From @tmpDoc Where IsProcessed = 0) > 0 Begin
			Select Top 1 @EfsDocId = EfsDocId, @DocType = DocType, @SubType = SubType, @RecLimit = RecLimit
				From @tmpDoc Where IsProcessed = 0

			-- IDS has special handling
			If @DocType = 'PatIDS' Begin
				-- split reclimit, now only used by IDS
				Set @MaxRec1 = cast (dbo.fnGetTaggedSubstr(@RecLimit, 'limit1=',',') as int)
				Set @MaxRec2 = cast (dbo.fnGetTaggedSubstr(@RecLimit, 'limit2=',',') as int)
				Set @MaxRec3 = cast (dbo.fnGetTaggedSubstr(@RecLimit, 'limit3=',',') as int)

				Exec procPatIDSPrint @Action = 0, @FormType = @SubType, @AppId = @RecId, @Signatory = @Signatory,
												@MaxRec1 = @MaxRec1, @MaxRec2 = @MaxRec2, @MaxRec3 = @MaxRec3, 
												@NoOfPages = @NoOfPages Output
			End
			Else 
				Set @NoOfPages = 0
				
			Update @tmpDoc 
				Set NoOfPages = @NoOfPages, IsProcessed = 1
				Where EfsDocId = @EfsDocId
		End		
		
		-- create the pages for detail
		Declare @tmpDocPages Table ( EfsDocId int, PageNo int )
		Declare @i int
		
		Update @tmpDoc Set IsProcessed = 0
		While (Select Count(*) From @tmpDoc Where IsProcessed = 0) > 0 Begin
			Select Top 1 @EfsDocId = EfsDocId, @NoOfPages = NoOfPages
				From @tmpDoc Where IsProcessed = 0

			Set @i = 0 
			While @i < @NoOfPages Begin
				Set @i = @i + 1
				Insert Into @tmpDocPages ( EfsDocId, PageNo ) 
					Values ( @EfsDocId, @i )
			End
		
			Update @tmpDoc 
				Set NoOfPages = @NoOfPages, IsProcessed = 1, MaxRec1 = @MaxRec1, MaxRec2 = @MaxRec2, MaxRec3 = @MaxRec3
				Where EfsDocId = @EfsDocId
		End		

		DECLARE @efs TABLE (GroupDesc nvarchar(500), MaxDisplayOrder int)

		INSERT INTO @efs
		SELECT GroupDesc, MAX(DisplayOrder)
		FROM tblEFS
		GROUP BY GroupDesc

		INSERT INTO @efs
		SELECT DOCXCatDesc, (SELECT MAX(DisplayOrder) FROM tblEFS) FROM tblDOCXMain docx
		INNER JOIN tblDOCXCategory cat ON docx.DOCXCatId = cat.DOCXCatId
		WHERE DOCXCatDesc NOT IN (SELECT GroupDesc FROM @efs)
		AND @Country = 'US'
		
		-- select 
		SELECT * FROM (
			Select efs.GroupDesc, efs.DisplayOrder, t0.EfsDocId, t0.DocType, t0.SubType, @RecId as RecId, efs.DocDesc, efs.DocPath, efs.MapFile, 
					 t1.PageNo, t0.NoOfPages, efs.SourceTables, NULL AS DOCXId
				From @tmpDoc t0 Inner Join @tmpDocPages t1 On t0.EfsDocId = t1.EfsDocId
						Inner Join tblEFS efs On t0.EfsDocId = efs.EfsDocId 
						--OUTER  APPLY (SELECT DOCXId FROM tblDOCXMain m
						--			 INNER JOIN tblDOCXCategory c ON m.DOCXCatId = c.DOCXCatId AND c.EfsDocId = efs.EfsDocId AND m.ScreenId = (SELECT ScreenId FROM tblSysScreen WITH (NOLOCK) WHERE ScreenName = 'Country Application' AND FeatureType = 'DOCX')
						--) AS docx -- get docx generation
				Where IsNull(t0.NoOfPages,0) > 0 

			UNION

			SELECT DISTINCT GroupDesc, MaxDisplayOrder + DOCXId, 0, NULL, NULL, @RecId, DOCXName, NULL, NULL, 1, 1, '', DOCXId 
			FROM tblDOCXMain docx
			INNER JOIN tblDOCXCategory cat ON docx.DOCXCatId = cat.DOCXCatId
			LEFT JOIN @efs efs ON cat.DOCXCatDesc = efs.GroupDesc
			WHERE @Country = 'US'
		) efs
		Order by DisplayOrder

	End
	
	--**********************************
	--** return actual data sources
	--**********************************
	Else If (@Action = 1) Begin
	   Declare @RestrictInventorInfo bit=0

	   If Exists(Select 1 From tblCPiUserSettings s WITH (NOLOCK) cross apply openjson(s.Settings)
					  With(RestrictInventorInfo bit '$.RestrictInventorInfo') as RestrictInventorInfo Where UserId=@UserId and RestrictInventorInfo=1)
          Set @RestrictInventorInfo=1

		If @DocType = 'PatIDS' Begin
			-- split reclimit, now only used by IDS
			Select Top 1 @RecLimit = RecLimit From tblEFS With(NoLock) Where DocType = @DocType And SubType = @SubType
				
			Set @MaxRec1 = cast (dbo.fnGetTaggedSubstr(@RecLimit, 'limit1=',',') as int)
			Set @MaxRec2 = cast (dbo.fnGetTaggedSubstr(@RecLimit, 'limit2=',',') as int)
			Set @MaxRec3 = cast (dbo.fnGetTaggedSubstr(@RecLimit, 'limit3=',',') as int)
			Exec procPatIDSPrint @Action = 1, @FormType = @SubType, @AppId = @RecId, @Signatory = @Signatory,
											@MaxRec1 = @MaxRec1, @MaxRec2 = @MaxRec2, @MaxRec3 = @MaxRec3, 
											@PageNo = @PageNo, @NoOfPages = @NoOfPages Output
		End
		Else If @DocType = 'PatEFS' Begin
			-- get signatory info
			Declare @SignatoryId int, @SignatoryName nvarchar(200) = '', @SignatoryFirst nvarchar(100) = '', @SignatoryLast nvarchar(100) = '', 
					  @SignatoryAddress nvarchar(500) = '', @SignatoryCity nvarchar(100) = '', @SignatoryState nvarchar(100) = '', @SignatoryZipCode nvarchar(50) = '', 
					  @SignatoryCountry nvarchar(100) = '', 
					  @SignatoryPhoneNumber nvarchar(50) = '', @SignatoryEmail nvarchar(100) = '',@RegistrationNumber nvarchar(15)=''
			Declare @nPos int
			
			If IsNull(@Signatory,'') <> '' Begin
				Select @SignatoryId = 
							Case 
								When @Signatory = 'Attorney1' Then Attorney1ID
								When @Signatory = 'Attorney2' Then Attorney2ID
								When @Signatory = 'Attorney3' Then Attorney3ID
								When @Signatory = 'Attorney4' Then Attorney4ID
								When @Signatory = 'Attorney5' Then Attorney5ID
							End 
					From tblPatInvention inv With (NoLock) Inner Join tblPatCountryApplication ca With (NoLock)
							on inv.InvId = ca.InvId
					Where ca.AppId = @RecId

				If @SignatoryId > 0 Begin
					Select @SignatoryName = atty.AttorneyName, 
							 @SignatoryAddress = LTRIM(LTRIM(ISNULL(atty.Address1, '') + ' ' + ISNULL(atty.Address2, '') + ' ' + ISNULL(atty.Address3, '') + ' ' + ISNULL(atty.Address4, ''))),
							 @SignatoryCity = atty.City, @SignatoryState = atty.State, @SignatoryZipCode = atty.ZipCode, @SignatoryCountry = ctry.CountryName, 
							 @SignatoryPhoneNumber = atty.PhoneNumber, @SignatoryEmail = atty.EMail, @RegistrationNumber=atty.RegistrationNumber
						From tblAttorney atty With (NoLock) Left Join tblPatCountry ctry With (NoLock) On atty.Country = ctry.Country
						Where atty.AttorneyID = @SignatoryId
					Set @nPos = CharIndex(' ', @SignatoryName)
					If @nPos > 0 Begin
						Set @SignatoryFirst = SubString(@SignatoryName, 1, @nPos-1)
						Set @SignatoryLast = SubString(@SignatoryName, @nPos+1, Len(@SignatoryName)-@nPos)
					End
					Else
						Set @SignatoryFirst = @SignatoryName
				End
			End		

			If @SubType = 'Rce' Begin
				Select caseInfo.GroupArtUnit, caseInfo.Examiner, caseInfo.AttorneyDocketNo, ca.AppNumber, ca.FilDate, 
						 dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor 
					From tblPatIDSRelatedCasesInfo AS caseInfo With(NoLock) RIGHT OUTER JOIN
                    tblPatCountryApplication AS ca With(NoLock) ON caseInfo.AppId = ca.AppId
               Where ca.AppId = @RecId
               
            -- get signatory
				Select @SignatoryName as AttorneyName, @SignatoryFirst As AttorneyFirst, @SignatoryLast as AttorneyLast, 
						 @SignatoryAddress as Address, @SignatoryCity as City, @SignatoryState as State, @SignatoryZipCode as ZipCode, 
						 @SignatoryCountry as Country, @SignatoryPhoneNumber as PhoneNumber, @SignatoryEmail as Email, 
						 CAST(GETDATE() As date )as CurrentDate@, @RegistrationNumber as RegistrationNumber
						
			End
			Else If @SubType = 'Pro' Begin
          
            -- get country app
				Select ca.AppTitle, caseInfo.CustomerNo, caseInfo.AttorneyDocketNo, ca.AppNumber, ca.FilDate
					From tblPatCountryApplication AS ca With(NoLock) LEFT OUTER JOIN
							  tblPatIDSRelatedCasesInfo AS caseInfo With(NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
				
				-- get inventors
				if @RestrictInventorInfo=0
					Select appInvtr.AppId, invtr.LastName, invtr.FirstName, invtr.MiddleInitial, invtr.City, invtr.state, invtr.Country, 
								invtr.Address1, invtr.Address2, invtr.ZipCode
						From tblPatInventorApp AS appInvtr With(NoLock) INNER JOIN
								tblPatInventor AS invtr With(NoLock) ON appInvtr.InventorID = invtr.InventorID
						Where appInvtr.AppId = @RecId
						Order By appInvtr.OrderOfEntry	
				Else
					Select appInvtr.AppId, invtr.LastName, invtr.FirstName, invtr.MiddleInitial, '' as City, '' as state, '' as Country, 
								'' as Address1, '' as Address2, '' as ZipCode
						From tblPatInventorApp AS appInvtr With(NoLock) INNER JOIN
								tblPatInventor AS invtr With(NoLock) ON appInvtr.InventorID = invtr.InventorID
						Where appInvtr.AppId = @RecId
						Order By appInvtr.OrderOfEntry	
						
				-- get applicant/firm info		
				Select caseInfo.CustomerNo, Case When ca.TaxSchedule = 'SE' Then 1 Else 2 End As TaxSchedule		-- radio button: 1/2
					From tblPatCountryApplication AS ca With(NoLock) LEFT OUTER JOIN
							  tblPatIDSRelatedCasesInfo AS caseInfo With(NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
						
            -- get signatory
				Select @SignatoryName as AttorneyName, @SignatoryFirst As AttorneyFirst, @SignatoryLast as AttorneyLast, 
						 @SignatoryAddress as Address, @SignatoryCity as City, @SignatoryState as State, @SignatoryZipCode as ZipCode, 
						 @SignatoryCountry as Country, @SignatoryPhoneNumber as PhoneNumber, @SignatoryEmail as Email, 
						 CAST(GETDATE() As date )as CurrentDate, @RegistrationNumber as RegistrationNumber
				
			End
			Else If @SubType = 'App' Begin
				-- get Country App
			    Select ca.AppTitle, caseInfo.CustomerNo, caseInfo.AttorneyDocketNo, ca.AppNumber, convert(varchar, ca.FilDate, 23) as FilDate
					From tblPatCountryApplication AS ca With(NoLock) LEFT OUTER JOIN
							  tblPatIDSRelatedCasesInfo AS caseInfo With(NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
			
				-- get inventors
				if @RestrictInventorInfo=0
				   Select appInvtr.AppId, isnull(invtr.LastName,'') as LastName , isnull(invtr.FirstName,'') as FirstName, isnull(invtr.MiddleInitial,'') as MiddleInitial, 
				            case when invtr.Country='US' then isnull(invtr.City,'') else '' end as USCity, 
							case when invtr.Country='US' then isnull(invtr.State,'') else '' end as USState, 
							case when invtr.Country='US' then isnull(invtr.Country,'') else '' end as USCountry, 
							case when invtr.Country <> 'US' then isnull(invtr.City,'') else '' end as NonUSCity, 
							case when invtr.Country <> 'US' then isnull(invtr.Country,'') else '' end as  NonUSCountry, 
							isnull(invtr.City,'')  as City, 
							isnull(invtr.State,'') as [State], 
							isnull(invtr.Country,'') as Country, 
							isnull(invtr.Address1,'') as Address1, isnull(invtr.Address2,'') as Address2, isnull(invtr.ZipCode,'') as ZipCode,
							case When IsNull(invtr.Country,'') = 'US' Then 'us-residency' Else 'non-us-residency' End As ResidencyFlag,
							Row_Number() Over (Order by (Select 1)) as AppSeq
					From tblPatInventorApp AS appInvtr With(NoLock) INNER JOIN 
							tblPatInventor AS invtr With(NoLock) ON appInvtr.InventorID = invtr.InventorID
					Where appInvtr.AppId = @RecId
					Order By appInvtr.OrderOfEntry	
			    else
				   Select appInvtr.AppId, isnull(invtr.LastName,'') as LastName , isnull(invtr.FirstName,'') as FirstName, isnull(invtr.MiddleInitial,'') as MiddleInitial, 
				            '' as USCity, '' as USState, '' as USCountry, '' as NonUSCity, '' as  NonUSCountry, 
							''  as City,  ''  as [State], '' as Country, '' as Address1, '' as Address2, '' as ZipCode,
							'' As ResidencyFlag,
							Row_Number() Over (Order by (Select 1)) as AppSeq
					From tblPatInventorApp AS appInvtr With(NoLock) INNER JOIN 
							tblPatInventor AS invtr With(NoLock) ON appInvtr.InventorID = invtr.InventorID
					Where appInvtr.AppId = @RecId
					Order By appInvtr.OrderOfEntry	

				-- get applicant/firm info		
				Select Case When TaxSchedule='SE' Then 1 Else 0 End AS TaxSchedule,					-- checkbox: 0/1
							Case When CaseType='PRO' Then 'PROVSNL' 
								  Else 'REGULAR' End AS ApplicationType, 		
							Case When CaseType='PLT' Then 'PLT' 
								  When CaseType='DES' Then 'DES'
								  Else 'UTL' End AS USSubmissionType,
                    caseInfo.CustomerNo								  
					From tblPatCountryApplication ca With(NoLock) 
					LEFT OUTER JOIN tblPatIDSRelatedCasesInfo AS caseInfo With(NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
					
				-- get signatory
				Select @SignatoryName as AttorneyName, @SignatoryFirst As AttorneyFirst, @SignatoryLast as AttorneyLast, 
						 @SignatoryAddress as Address, @SignatoryCity as City, @SignatoryState as State, @SignatoryZipCode as ZipCode, 
						 @SignatoryCountry as Country, @SignatoryPhoneNumber as PhoneNumber, @SignatoryEmail as Email, 
			 		     convert(varchar,getdate(),23) as CurrentDate, @RegistrationNumber as RegistrationNumber,--'/' + @SignatoryName + '/' as AttorneySignature
						 '' as AttorneySignature
                
				select AppNumber as PrioNumber, Country As PrioCountry, convert(varchar, FilDate, 23) as PrioDate,AccessCode as PrioAccessCode 
					From tblPatPriority prio With (NoLock) 
					Where Exists (Select InvId From tblPatCountryApplication ca
										 Where ca.InvId = prio.InvId And ca.AppId = @RecId)
							And IsNull(prio.Country,'') <> 'US'
			End
			----------------------------------------------------------------
			-- EFS form for manual filing - US Fee Transmittal - PTO/SB/17
			----------------------------------------------------------------
			-- Manual Form - US Fee Transmittal (added by fsn: 29-dec-2017)
			Else If @SubType = 'TFee' Begin
				-- get Country App
				Select ca.AppNumber, convert(varchar,ca.FilDate,101) As FilDate, 
						Case When IsNull(ca.TaxSchedule,'') = 'SE' Then 'On' Else '' End As SmallEntity, 
						Case When IsNull(ca.TaxSchedule,'') = 'ME' Then 'On' Else '' End As MicroEntity, 
						dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor, 
						caseInfo.Examiner, caseInfo.GroupArtUnit, caseInfo.AttorneyDocketNo,
						@SignatoryName as AttorneyName, convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber,@SignatoryPhoneNumber as PhoneNumber
					From tblPatCountryApplication AS ca WITH (NoLock) LEFT OUTER JOIN
                      dbo.tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
			End
			----------------------------------------------------------------
			-- EFS form for manual filing - US Utility Patent Application Transmittal - PTO/AIA/15
			----------------------------------------------------------------
			-- Manual Form - US Utility Patent Application Transmittal (added by fsn: 29-dec-2017)
			Else If @SubType = 'TApp' Begin
				-- get Country App
				Select caseInfo.AttorneyDocketNo, 
						dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor,
						ca.AppTitle as Title,
						Case When IsNull(ca.TaxSchedule,'') = 'SE' Then 'Yes' Else '' End As SmallEntity, 
						Case When IsNull(ca.TaxSchedule,'') = 'ME' Then 'Yes' Else '' End As MicroEntity, 
						@SignatoryName as AttorneyName, 
						@SignatoryAddress AS Address,
                  @SignatoryCity As City, @SignatoryState As State, @SignatoryZipCode As ZipCode, @SignatoryCountry as Country, @SignatoryPhoneNumber as PhoneNumber, 
                  @SignatoryEmail As EMail,
						convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
					From tblPatCountryApplication AS ca WITH (NoLock) LEFT OUTER JOIN
                      dbo.tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
			End
			----------------------------------------------------------------
			-- EFS form for manual filing - Transmittal Letter to the U.S. Designated/Elected Office (DO/EO/US) - PTO-1390
			----------------------------------------------------------------
			-- Manual Form - Transmittal Letter to the U.S. Designated/Elected Office (added by fsn: 29-dec-2017)
			Else If @SubType = 'TLtr' Begin
				-- get Country App
				Select caseInfo.AttorneyDocketNo, ca.AppNumber,
						convert(varchar,(Select Top 1 prio.FilDate
									From tblPatPriority prio With(NoLock) Inner Join tblPatCountryApplication app With(NoLock) On prio.InvId = app.InvId
									Where app.AppId = @RecId Order By prio.FilDate),101) As PriDate,
						ca.PCTNumber, convert(varchar, ca.PCTDate, 101) As PCTDate,
						ca.AppTitle as Title,
						dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor,
						--Case 
						--	When IsNull(ca.TaxSchedule,'') = 'SE' Then 'Applicant asserts small entity status. See 37 CFR 1.27. Fees above are reduced by half.' 
						--	When IsNull(ca.TaxSchedule,'') = 'ME' Then 'Applicant certifies micro entity status. See 37 CFR 1.29. Fees above are reduced by three quarters.' 
						--	Else '' 
						--End As EntityStatus, 
						Case When IsNull(ca.TaxSchedule,'') = 'SE' Then 'On' Else '' End As SmallEntity, 
						Case When IsNull(ca.TaxSchedule,'') = 'ME' Then 'On' Else '' End As MicroEntity, 
						@SignatoryName as AttorneyName, 
						@SignatoryAddress AS Address,
                  @SignatoryCity As City, @SignatoryState As State, @SignatoryZipCode As ZipCode, @SignatoryCountry as Country, @SignatoryPhoneNumber as PhoneNumber, 
                  @SignatoryEmail As EMail,
						convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
					From tblPatCountryApplication AS ca WITH (NoLock) INNER JOIN
                      dbo.tblPatInvention AS inv WITH (NoLock) ON ca.CaseNumber = inv.CaseNumber LEFT OUTER JOIN
                      dbo.tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
			End
			----------------------------------------------------------------
			-- EFS form for manual filing - Design Patent Application Transmittal - AIA/18
			----------------------------------------------------------------
			-- Manual Form - Design Patent Application Transmittal - AIA/18 (added by fsn: 4-jan-2018)
			Else If @SubType = 'TDes' Begin
				-- get Country App
				Select caseInfo.AttorneyDocketNo, ca.AppTitle as Title,
						dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor,
						Case 
							When IsNull(ca.TaxSchedule,'') = 'SE' Then 'Yes' 
							Else '' 
						End As SmallEntity, 
						Case 
							When IsNull(ca.TaxSchedule,'') = 'ME' Then 'Yes' 
							Else '' 
						End As MicroEntity, 
						@SignatoryName as AttorneyName, 
						@SignatoryAddress AS Address,
                  @SignatoryCity As City, @SignatoryState As State, @SignatoryZipCode As ZipCode, @SignatoryCountry as Country, @SignatoryPhoneNumber as PhoneNumber, 
                  @SignatoryEmail As EMail,
						convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
					From tblPatCountryApplication AS ca WITH (NoLock) LEFT OUTER JOIN
                      dbo.tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
					Where ca.AppId = @RecId
			End
			----------------------------------------------------------------
			-- EFS form for manual filing - Certification & Request for Prioritized Exam under 37 CFR 1.102(e) - AIA/424
			----------------------------------------------------------------
			-- Manual Form - Certification & Request for Prioritized Exam under 37 CFR 1.102(e) - AIA/424 (added by fsn: 4-jan-2018)
			Else If @SubType = 'Prio' Begin
				-- get Country App
				Select caseInfo.AttorneyDocketNo, ca.AppNumber, convert(varchar, ca.FilDate, 101) As FilDate, 
						 dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor, ca.AppTitle As Title,
						 @SignatoryName as AttorneyName,
						 convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
				From tblPatCountryApplication ca With(NoLock) LEFT OUTER JOIN
                      dbo.tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
				Where ca.AppId = @RecId
			End
			----------------------------------------------------------------
			-- EFS form for manual filing - Petition for Extension of Time Under 37 CFR 1.136(a) - AIA/22
			----------------------------------------------------------------
			-- Manual Form - Petition for Extension of Time Under 37 CFR 1.136(a) - AIA/22 (added by fsn: 5-jan-2018)
			Else If @SubType = 'PExt' Begin
				-- get Country App
				Select caseInfo.AttorneyDocketNo, ca.AppNumber, convert(varchar, ca.FilDate, 101) As FilDate, 
						 ca.AppTitle As Title, caseInfo.GroupArtUnit, caseInfo.Examiner,
						 Case 
							When IsNull(ca.TaxSchedule,'') = 'SE' Then 'Yes' 
							Else '' 
						End As SmallEntity, 
						Case 
							When IsNull(ca.TaxSchedule,'') = 'ME' Then 'Yes' 
							Else '' 
						End As MicroEntity, 
						 @SignatoryName as AttorneyName, @SignatoryPhoneNumber as PhoneNumber,
						 convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
				From tblPatCountryApplication ca With(NoLock) LEFT OUTER JOIN
                      dbo.tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
				Where ca.AppId = @RecId
			End

			----------------------------------------------------------------
			-- EFS form for manual filing - Transmittal for Power of Attorney to One or More Registered Practitioners
			----------------------------------------------------------------
			-- Manual Form - PTO/AIA/82A (07-13) 
			Else If @SubType = 'TPoa' Begin
				-- applicant name - can be inventor or owner - adjust accordingly
				Declare @ApplicantName varchar(100) = ''
				Select @ApplicantName = ow.OwnerName 
						From tblOwner ow With (NoLock) Inner Join 
                    (Select AppID, OwnerId, Row_Number() Over (Partition By AppId Order By OwnerAppId) as TopMost From tblPatOwnerApp  With(NoLock)) oa 
						On  oa.OwnerId=ow.OwnerId Where oa.AppId = @RecId And oa.Topmost=1
				
				Select ca.AppNumber, convert(varchar, ca.FilDate, 101) As FilDate, dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor, 
						Case 
							When IsNull(ca.AppTitle,'') = '' Then inv.InvTitle
							Else ca.AppTitle
						End  As PatentTitle, 
						caseInfo.GroupArtUnit, caseInfo.Examiner, caseInfo.AttorneyDocketNo, caseInfo.CustomerNo,
						 @SignatoryName as SignatoryName, 'Attorney' As SignatoryTitle, @SignatoryAddress as SignatoryAddress, @SignatoryCity as SignatoryCity,
						 @SignatoryState as SignatoryState, @SignatoryZipCode as SignatoryZipCode, @SignatoryCountry as SignatoryCountry,
						 @SignatoryPhoneNumber as SignatoryPhoneNumber, @SignatoryEmail as SignatoryEmail, 
						 @ApplicantName As ApplicantName, convert(varchar,getdate(),101) as CurrentDate,
						 atty1.AttorneyName as Attorney1Name, atty2.AttorneyName as Attorney2Name, atty3.AttorneyName as Attorney3Name, 
						 atty4.AttorneyName as Attorney4Name, atty5.AttorneyName as Attorney5Name, 
						 atty1.RegistrationNumber as Attorney1RegNumber, atty2.RegistrationNumber as Attorney2RegNumber, atty3.RegistrationNumber as Attorney3RegNumber, 
						 atty4.RegistrationNumber as Attorney4RegNumber, atty5.RegistrationNumber as Attorney5RegNumber, 
						 @RegistrationNumber as RegistrationNumber
				From tblPatInvention inv With (NoLock) 
						Left Join tblAttorney as atty1 With (NoLock) On inv.Attorney1Id = atty1.AttorneyId
						Left Join tblAttorney as atty2 With (NoLock) On inv.Attorney2Id = atty2.AttorneyId
						Left Join tblAttorney as atty3 With (NoLock) On inv.Attorney3Id = atty3.AttorneyId
						Left Join tblAttorney as atty4 With (NoLock) On inv.Attorney4Id = atty4.AttorneyId
						Left Join tblAttorney as atty5 With (NoLock) On inv.Attorney5Id = atty5.AttorneyId
					    Inner Join tblPatCountryApplication ca With(NoLock) On inv.InvId = ca.InvId Left JOIN
                      tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
				Where ca.AppId = @RecId
			End
			
			----------------------------------------------------------------
			-- EFS form for manual filing - Part B - Fee(s) Transmittal - PTOL/85B (08-18)
			----------------------------------------------------------------
			-- Manual Form - PTOL/85B (08-18) 
			Else If @SubType = 'TFeePartB' Begin
				Declare @ClientAddress varchar(500) = ''
				Declare @AssigneeName varchar(100) = '', @AssigneeResidence varchar(500) = ''
				
				Select @ClientAddress = OptionValue From tblPubOptions Where OptionKey = 'General' And OptionSubKey = 'ClientAddress'

				Select @AssigneeName = OwnerName,
					   @AssigneeResidence = IsNull(City,'') + 
							Case When IsNull(ow.City,'') = '' Or IsNull(ow.State,'') = '' Then '' Else ', ' End + IsNull(ow.State,'') + 
							Case When (IsNull(ow.City,'')  +  IsNull(ow.State,'')) = '' Or IsNull(ctry.CountryName,'') = '' Then '' Else ', ' End + IsNull(ctry.CountryName,'') 
					From tblOwner ow With (NoLock) Inner Join
					(Select AppID, OwnerId, Row_Number() Over (Partition By AppId Order By OwnerAppId) as TopMost From tblPatOwnerApp  With(NoLock)) oa 
						On  oa.OwnerId=ow.OwnerId 
							Left Join tblPatCountry ctry With(NoLock) on ow.Country = ctry.Country
						Where oa.AppId = @RecId And oa.Topmost=1
				
				Select @ClientAddress as ClientAddress, ca.AppNumber, convert(varchar, ca.FilDate, 101) As FilDate,dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor, 
						caseInfo.AttorneyDocketNo, ca.ConfirmationNumber, ca.CaseType, ca.TaxSchedule, 
						atty1.AttorneyName as Attorney1Name, atty2.AttorneyName as Attorney2Name, atty3.AttorneyName as Attorney3Name,
						atty4.AttorneyName as Attorney4Name,atty5.AttorneyName as Attorney5Name,
						@AssigneeName As AssigneeName, @AssigneeResidence as AssigneeResidence, @SignatoryName as SignatoryName,
						convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
						 
				From tblPatInvention inv With (NoLock) 
						Left Join tblAttorney as atty1 With (NoLock) On inv.Attorney1Id = atty1.AttorneyId
						Left Join tblAttorney as atty2 With (NoLock) On inv.Attorney2Id = atty2.AttorneyId
						Left Join tblAttorney as atty3 With (NoLock) On inv.Attorney3Id = atty3.AttorneyId
						Left Join tblAttorney as atty4 With (NoLock) On inv.Attorney4Id = atty4.AttorneyId
						Left Join tblAttorney as atty5 With (NoLock) On inv.Attorney5Id = atty5.AttorneyId
					    Inner Join tblPatCountryApplication ca With(NoLock) On inv.InvId = ca.InvId 
						Left Join tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
				Where ca.AppId = @RecId

			End

			----------------------------------------------------------------
			-- EFS form for manual filing - For Design Applications Only: Continue Prosecution Application (CPA) Request Transmittal (For Design Applications Only)
			----------------------------------------------------------------
			-- Manual Form - PTO/SB/29 (11-17)
			Else If @SubType = 'TCpa' Begin
				-- get parent info, if available -- fsn (10-jan-2020) corrections re: parent info
				Declare @ParentAppNo varchar(20) = '', @ParentFilDate datetime, 
						  @ParentTitle nvarchar(255) = ''

				Select @ParentAppNo = IsNull(ParentAppNumber,''), @ParentFilDate = ParentFilDate
					From tblPatCountryApplication ca With(NoLock) 
					Where ca.AppId = @RecId

				If @ParentAppNo <> '' Or @ParentFilDate Is Not Null Begin
					Select Top 1 @ParentTitle = IsNull(ca.AppTitle, '')
						From tblPatCountryApplication ca
						Where ((@ParentAppNo <> '' And  @ParentFilDate Is Not Null And ca.AppNumber = @ParentAppNo And ca.FilDate = @ParentFilDate) Or
								(@ParentAppNo = '' And  @ParentFilDate Is Not Null And ca.FilDate = @ParentFilDate) Or
								(@ParentAppNo <> '' And  @ParentFilDate Is Null And ca.AppNumber= @ParentAppNo))
								And ca.Country = 'US'
				End


				-- get Country App 
				Select caseInfo.AttorneyDocketNo, dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor, caseInfo.Examiner, caseInfo.GroupArtUnit, 
						ca.ParentAppNumber as AppNumber, convert(varchar, ca.ParentFilDate, 101) As FilDate, 
						@ParentTitle As PatentTitle,
						Case ca.CaseType When 'CON' Then 'Yes' Else '' End as IsContinuation,
						Case ca.CaseType When 'DIV' Then 'Yes' Else '' End as IsDivisional,
						Case 
							When IsNull(ca.TaxSchedule,'') = 'SE' Then 'Yes' 
							Else '' 
						End As SmallEntity, 
						
						 @SignatoryName as SignatoryName, @SignatoryPhoneNumber as SignatoryPhoneNumber,
						 convert(varchar,getdate(),101) as CurrentDate, @RegistrationNumber as RegistrationNumber
				From tblPatInvention inv With (NoLock) Inner Join 
					  tblPatCountryApplication ca With(NoLock) On inv.InvId = ca.InvId Left JOIN
                      tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
				Where ca.AppId = @RecId
			End

			-- Manual Form - DECLARATION (37 CFR 1.63) FOR UTILITY OR DESIGN APPLICATION USING AN APPLICATION DATA SHEET (37 CFR 1.76)
			Else If @SubType = 'Decl' Begin
			   Select ca.AppNumber, convert(varchar, ca.FilDate, 101) As FilDate, 
						 Inventor as Inventor, ca.AppTitle As Title,
						 convert(varchar,getdate(),101) as CurrentDate
						 From tblPatCountryApplication ca With(NoLock) 
						 INNER JOIN tblPatInventorApp ia ON ia.AppId = ca.AppId
						 Inner Join tblPatInventor invtr on invtr.InventorId=ia.InventorId
						 Where ca.AppId = @RecId

			End

			-- Manual Form - EP Notice of Opposition 
			Else If @SubType = 'EpOpp' Begin
			  Select ca.AppNumber, ca.PatNumber,cast(day(ca.IssDate) as varchar) + ' ' + FORMAT(ca.IssDate, 'MMMM') + ' ' + cast(year(ca.IssDate) as varchar) as IssDate,
				ca.AppTitle,ownr.OwnerName,
				cast(day(getdate()) as varchar) + ' ' + FORMAT(getdate(), 'MMMM') + ' ' + cast(year(getdate()) as varchar) as CurrentDate
				From tblPatCountryApplication ca With(NoLock) 
				Left Join			
				(Select AppID, OwnerName From 
				(Select AppID, OwnerName, Row_Number() Over (Partition By AppId Order By OrderOfEntry) as TopMost From tblPatOwnerApp oa  With(NoLock)
					Inner Join tblOwner ow With (NoLock) On  oa.OwnerId=ow.OwnerId) t1 Where t1.TopMost=1) ownr
					on ca.AppId=ownr.AppId 
				Where ca.AppId = @RecId
			End
			
			Else If @SubType = 'PClaim' Begin
			   Select dbo.fnPatGetFirstNamedInventor(ca.AppId, 0) as FirstNamedInventor, ca.AppNumber, convert(varchar, ca.FilDate, 101) As FilDate, 
						 ca.AppTitle As Title,caseInfo.Examiner, caseInfo.GroupArtUnit, 
						  @SignatoryName as SignatoryName, @SignatoryPhoneNumber as SignatoryPhoneNumber,
						 convert(varchar,@CurrentDate,101) as CurrentDate, @RegistrationNumber as RegistrationNumber,@SignatoryAddress as SignatoryAddress1,
						 @SignatoryCity +  case when @SignatoryCity > '' and @SignatoryState > '' then ', ' + @SignatoryState else '' end +  ' ' + @SignatoryZipCode as SignatoryAddress2
						 From tblPatCountryApplication ca With(NoLock) Left Join
						 tblPatIDSRelatedCasesInfo AS caseInfo WITH (NoLock) ON caseInfo.AppId = ca.AppId
						 Where ca.AppId = @RecId
			End

			--PCT Demand
			Else If @SubType = 'PCTDemand' Or @SubType = 'PCTRequest' Begin
				Declare @Applicants as table(Country varchar(5),PCTNo nvarchar(20),AgentRef nvarchar(20),PCTDate varchar(15),PrioDate varchar(15),AppTitle nvarchar(255),
				Agent nvarchar(500), AgentAddress nvarchar(500), AgentPhoneNumber nvarchar(100),AgentFaxNumber nvarchar(100),AgentEmail nvarchar(200),AgentNationality nvarchar(5),AgentCountry nvarchar(5),
				EmailBox varchar(5),
				Applicant1 nvarchar(500), ApplicantAddress1 nvarchar(500),PhoneNumber1 nvarchar(100),FaxNumber1 nvarchar(100),Email1 nvarchar(200),Nationality1 nvarchar(5),Country1 nvarchar(5),
				Applicant2 nvarchar(500), ApplicantAddress2 nvarchar(500),PhoneNumber2 nvarchar(100),FaxNumber2 nvarchar(100),Email2 nvarchar(200),Nationality2 nvarchar(5),Country2 nvarchar(5),
				Applicant3 nvarchar(500), ApplicantAddress3 nvarchar(500),PhoneNumber3 nvarchar(100),FaxNumber3 nvarchar(100),Email3 nvarchar(200),Nationality3 nvarchar(5),Country3 nvarchar(5),
				Applicant4 nvarchar(500), ApplicantAddress4 nvarchar(500),PhoneNumber4 nvarchar(100),FaxNumber4 nvarchar(100),Email4 nvarchar(200),Nationality4 nvarchar(5),Country4 nvarchar(5),
				Applicant5 nvarchar(500), ApplicantAddress5 nvarchar(500),PhoneNumber5 nvarchar(100),FaxNumber5 nvarchar(100),Email5 nvarchar(200),Nationality5 nvarchar(5),Country5 nvarchar(5),
				Applicant6 nvarchar(500), ApplicantAddress6 nvarchar(500),PhoneNumber6 nvarchar(100),FaxNumber6 nvarchar(100),Email6 nvarchar(200),Nationality6 nvarchar(5),Country6 nvarchar(5)
				)

				Insert Into @Applicants(Country,PCTNo,PCTDate,PrioDate,AgentRef, AppTitle,
				Agent, AgentAddress, AgentPhoneNumber,AgentFaxNumber,AgentEmail,AgentNationality,AgentCountry,EmailBox)
				Select ca.Country,ca.PCTNumber,Convert(varchar, ca.PCTDate, 103),Convert(varchar, p.PrioDate, 103),ca.AgentRef, ca.AppTitle,
				ag.AgentName, 
				LTRIM(LTRIM(ISNULL(ag.Address1, '') + ' ' + ISNULL(ag.Address2, '') + ' ' + ISNULL(ag.Address3, '') + ' ' + ISNULL(ag.Address4, ''))) +
				ISNULL(ag.City,'') + ' ' + ISNULL(ag.State,'') + ' ' + ISNULL(ag.ZipCode,'') + ' ' + ISNULL(c.CountryName,'') AS AgentAddress,
				ag.PhoneNumber,ag.FaxNumber,ag.Email,ag.Country AS AgentNationality,Case When ag.POCountry is null or ag.POCountry='' then ag.Country else ag.POCountry end as AgentCountry,
				'Yes' as EmailBox
				From tblPatCountryApplication ca 
				Left Join (Select InvId,Min(FilDate) as PrioDate From tblPatPriority Group By InvId) p on p.InvId=ca.InvId
				Left Join tblAgent ag on Ag.AgentId=ca.AgentId
				Left Join tblPatCountry c on c.Country=ag.Country
				Where ca.AppId=@RecId

				Select Top 6 *,Row_Number() Over (Order By OrderOfEntry) as AppSeq Into #Applicants From
				(Select o.OwnerName as Applicant, LTRIM(LTRIM(ISNULL(o.Address1, '') + ' ' + ISNULL(o.Address2, '') + ' ' + ISNULL(o.Address3, '') + ' ' + ISNULL(o.Address4, ''))) +
				ISNULL(o.City,'') + ' ' + ISNULL(o.State,'') + ' ' + ISNULL(o.ZipCode,'') + ' ' + ISNULL(c.CountryName,'') AS ApplicantAddress, 
				o.PhoneNumber,o.FaxNumber,o.Email,o.Country AS Nationality,Case When o.POCountry is null or o.POCountry='' then o.Country else o.POCountry end as Country,a.OrderOfEntry
				from tblPatOwnerApp a Inner Join tblOwner o On o.OwnerId=a.OwnerId
				Left Join tblPatCountry c on c.Country=o.Country
				where IsAppLicant=1 and Appid=@RecId 
				Union
				Select i.Inventor as Applicant, LTRIM(LTRIM(ISNULL(i.Address1, '') + ' ' + ISNULL(i.Address2, '') + ' ' + ISNULL(i.Address3, '') + ' ' + ISNULL(i.Address4, ''))) +
				ISNULL(i.City,'') + ' ' + ISNULL(i.State,'') + ' ' + ISNULL(i.ZipCode,'') + ' ' + ISNULL(c.CountryName,'') AS ApplicantAddress, 
				i.PhoneNumber,i.FaxNumber,i.Email,i.Country AS Nationality,Case When i.POCountry is null or i.POCountry='' then i.Country else i.POCountry end as Country,a.OrderOfEntry
				from tblPatInventorApp a Inner Join tblPatInventor i On i.InventorId=a.InventorId
				Left Join tblPatCountry c on c.Country=i.Country
				where IsAppLicant=1 and Appid=@RecId 
				) as Applicants 

				Update d  Set d.Applicant1=s.Applicant, d.ApplicantAddress1=s.ApplicantAddress,d.PhoneNumber1=s.PhoneNumber,d.FaxNumber1=s.FaxNumber,d.Email1=s.Email,d.Nationality1=s.Nationality,d.Country1=s.Country
				From @Applicants d cross apply  #Applicants s Where s.AppSeq=1
				Update d  Set d.Applicant2=s.Applicant, d.ApplicantAddress2=s.ApplicantAddress,d.PhoneNumber2=s.PhoneNumber,d.FaxNumber2=s.FaxNumber,d.Email2=s.Email,d.Nationality2=s.Nationality,d.Country2=s.Country
				From @Applicants d cross apply  #Applicants s Where s.AppSeq=2
				Update d  Set d.Applicant3=s.Applicant, d.ApplicantAddress3=s.ApplicantAddress,d.PhoneNumber3=s.PhoneNumber,d.FaxNumber3=s.FaxNumber,d.Email3=s.Email,d.Nationality3=s.Nationality,d.Country3=s.Country
				From @Applicants d cross apply  #Applicants s Where s.AppSeq=3
				Update d  Set d.Applicant4=s.Applicant, d.ApplicantAddress4=s.ApplicantAddress,d.PhoneNumber4=s.PhoneNumber,d.FaxNumber4=s.FaxNumber,d.Email4=s.Email,d.Nationality4=s.Nationality,d.Country4=s.Country
				From @Applicants d cross apply  #Applicants s Where s.AppSeq=4
				Update d  Set d.Applicant5=s.Applicant, d.ApplicantAddress5=s.ApplicantAddress,d.PhoneNumber5=s.PhoneNumber,d.FaxNumber5=s.FaxNumber,d.Email5=s.Email,d.Nationality5=s.Nationality,d.Country5=s.Country
				From @Applicants d cross apply  #Applicants s Where s.AppSeq=5
				Update d  Set d.Applicant6=s.Applicant, d.ApplicantAddress6=s.ApplicantAddress,d.PhoneNumber6=s.PhoneNumber,d.FaxNumber6=s.FaxNumber,d.Email6=s.Email,d.Nationality6=s.Nationality,d.Country6=s.Country
				From @Applicants d cross apply  #Applicants s Where s.AppSeq=6
				
				Select Country,PCTNo,AgentRef,PCTDate,PrioDate,AppTitle,
				Agent + ' ' +  AgentAddress + ' ' as Agent,AgentPhoneNumber, AgentFaxNumber,AgentEmail,
				Applicant1 + ' ' +  ApplicantAddress1 + ' ' as Applicant1,PhoneNumber1 as ApplicantPhoneNumber, FaxNumber1 as ApplicantFaxNumber,Email1 as ApplicantEmail,Nationality1,Country1,
				Applicant2 + ' ' +  ApplicantAddress2 + ' ' as Applicant2,Nationality2,Country2,
				Applicant3 + ' ' +  ApplicantAddress3 + ' ' as Applicant3,Nationality3,Country3,
				Applicant4 + ' ' +  ApplicantAddress4 + ' ' as Applicant4,Nationality4,Country4,
				Applicant5 + ' ' +  ApplicantAddress5 + ' ' as Applicant5,Nationality5,Country5,
				Applicant6 + ' ' +  ApplicantAddress6 + ' ' as Applicant6,Nationality6,Country6,
				EmailBox From @Applicants


			End

		End
	End

	--**********************************
	--** Signatory lookup
	--**********************************
	Else If (@Action = 2) Begin
		Declare @SignatoryList as table(AttorneyName nvarchar(60), AttorneyType varchar(10))

		Insert Into @SignatoryList(AttorneyName,AttorneyType)
		select atty1.AttorneyName as [Text],'Attorney1' as [Value] 
		From  [dbo].[tblPatCountryApplication] ca WITH (Nolock) INNER JOIN
					tblPatInvention i WITH (Nolock) ON i.InvId = ca.InvId INNER JOIN
					tblAttorney atty1 WITH (Nolock) ON atty1.AttorneyID = i.Attorney1ID 
		Where ca.AppId=@RecId

		Insert Into @SignatoryList(AttorneyName,AttorneyType)
		select atty2.AttorneyName as [Text],'Attorney2' as [Value] 
		From [dbo].[tblPatCountryApplication] ca WITH (Nolock) INNER JOIN
				   tblPatInvention i WITH (Nolock) ON i.InvId = ca.InvId INNER JOIN
				   tblAttorney atty2 WITH (Nolock) ON atty2.AttorneyID = i.Attorney2ID 
		Where ca.AppId=@RecId and  not Exists(Select 1 From @SignatoryList Where AttorneyName=atty2.AttorneyName)

		Insert Into @SignatoryList(AttorneyName,AttorneyType)
		select atty3.AttorneyName as [Text],'Attorney3' as [Value] 
		From  [dbo].[tblPatCountryApplication] ca WITH (Nolock) INNER JOIN
					tblPatInvention i WITH (Nolock) ON i.InvId = ca.InvId INNER JOIN
					tblAttorney atty3 WITH (Nolock) ON atty3.AttorneyID = i.Attorney3ID 
		Where ca.AppId=@RecId and  not Exists(Select 1 From @SignatoryList Where AttorneyName=atty3.AttorneyName)

		Insert Into @SignatoryList(AttorneyName,AttorneyType)
		select atty4.AttorneyName as [Text],'Attorney4' as [Value] 
		From  [dbo].[tblPatCountryApplication] ca WITH (Nolock) INNER JOIN
					tblPatInvention i WITH (Nolock) ON i.InvId = ca.InvId INNER JOIN
					tblAttorney atty4 WITH (Nolock) ON atty4.AttorneyID = i.Attorney4ID 
		Where ca.AppId=@RecId and  not Exists(Select 1 From @SignatoryList Where AttorneyName=atty4.AttorneyName)

		Insert Into @SignatoryList(AttorneyName,AttorneyType)
		select atty5.AttorneyName as [Text],'Attorney5' as [Value] 
		From  [dbo].[tblPatCountryApplication] ca WITH (Nolock) INNER JOIN
					tblPatInvention i WITH (Nolock) ON i.InvId = ca.InvId INNER JOIN
					tblAttorney atty5 WITH (Nolock) ON atty5.AttorneyID = i.Attorney5ID 
		Where ca.AppId=@RecId and  not Exists(Select 1 From @SignatoryList Where AttorneyName=atty5.AttorneyName)

		If Exists(Select 1 From @SignatoryList) 
		  Select AttorneyName as [Text],AttorneyType as [Value] From @SignatoryList
		Else
		  Select '' as [Text],'Attorney1' as [Value]
	
	End
go
/*ronald 20240426 end*/

/* jay 04/26/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-04-26'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 04/26/2024 end */