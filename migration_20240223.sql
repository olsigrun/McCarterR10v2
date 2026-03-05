/* ty 20240219 */
/****** Object:  Table [dbo].[tblSysGenSearchField]    Script Date: 2/19/2024 10:24:38 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblSysGenSearchField]') AND type in (N'U'))
DROP TABLE [dbo].[tblSysGenSearchField]
GO

/****** Object:  Table [dbo].[tblSysGenSearchScreen]    Script Date: 2/19/2024 10:24:41 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblSysGenSearchScreen]') AND type in (N'U'))
DROP TABLE [dbo].[tblSysGenSearchScreen]
GO

/****** Object:  StoredProcedure [dbo].[procWebSysGenSearch]    Script Date: 2/19/2024 10:24:45 AM ******/
IF EXISTS (SELECT 1 FROM sys.procedures WHERE Name = 'procWebSysGenSearch')
BEGIN
    DROP PROCEDURE [dbo].[procWebSysGenSearch]
END
GO

/****** Object:  StoredProcedure [dbo].[procDMSCopyImageList]    Script Date: 2/19/2024 10:13:02 AM ******/
IF EXISTS (SELECT 1 FROM sys.procedures WHERE Name = 'procDMSCopyImageList')
BEGIN
    DROP PROCEDURE [dbo].[procDMSCopyImageList]
END
GO

/****** Object:  Table [dbo].[tblDMSImage]    Script Date: 2/19/2024 10:12:37 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDMSImage]') AND type in (N'U'))
DROP TABLE [dbo].[tblDMSImage]
GO

/****** Object:  Table [dbo].[tblDMSImageAct]    Script Date: 2/19/2024 10:12:40 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDMSImageAct]') AND type in (N'U'))
DROP TABLE [dbo].[tblDMSImageAct]
GO

/****** Object:  Table [dbo].[tblPacImage]    Script Date: 2/19/2024 10:19:31 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPacImage]') AND type in (N'U'))
DROP TABLE [dbo].[tblPacImage]
GO

/****** Object:  StoredProcedure [dbo].[procPacCopyImageList]    Script Date: 2/19/2024 10:13:02 AM ******/
IF EXISTS (SELECT 1 FROM sys.procedures WHERE Name = 'procPacCopyImageList')
BEGIN
    DROP PROCEDURE [dbo].[procPacCopyImageList]
END
GO

/****** Object:  Table [dbo].[tblTmcImage]    Script Date: 2/19/2024 10:21:07 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblTmcImage]') AND type in (N'U'))
DROP TABLE [dbo].[tblTmcImage]
GO

/****** Object:  StoredProcedure [dbo].[procTmcCopyImageList]    Script Date: 2/19/2024 10:13:02 AM ******/
IF EXISTS (SELECT 1 FROM sys.procedures WHERE Name = 'procTmcCopyImageList')
BEGIN
    DROP PROCEDURE [dbo].[procTmcCopyImageList]
END
GO
/* ty 20240219 end*/

/* jay 02/19/2024 begin */
UPDATE tblPubOptions
SET OptionValue = 'yes'
WHERE OptionKey='AMS' AND OptionSubKey='HasReminderPreview'

GO
/* jay 02/19/2024 end */

/* ronald 02202024*/

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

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
	
	Create Table #tmpQD (RowID int IDENTITY, [System] nvarchar(2), DDId int, SortColumnDate datetime, SortColumnText nvarchar(50))
	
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


        If Exists(Select 1 from tblPubOptions Where Optionkey='PMS' and OptionSubKey='IsInventionActionOn' And OptionValue in('yes','true','1'))
		Begin
			Insert Into #tmpQD ([System], DDId, SortColumnDate, SortColumnText )
			Select Distinct 'PI', dd.DDId,
				Case @SortCol 
					When 'DueDate' Then dd.DueDate 
					When 'FilDate' Then null
					When 'IssRegDate' Then null
					When 'FilIssDate' Then null
					When 'FinalDate' Then dbo.fnSysGetFinalDate([ad].[ActId], 'P')
				End,
				Case @SortCol 
						When 'CaseNumber' Then i.CaseNumber 
						When 'Country' Then ''
						When 'Client' Then c.Client 
						When 'Status' Then ''
						When 'Attorney1' Then a1.Attorney
						When 'Attorney2' Then a2.Attorney 
						When 'Attorney3' Then a3.Attorney
						When 'Attorney4' Then a4.Attorney
						When 'Attorney5' Then a5.Attorney
						When 'Responsible' Then ra.Attorney
						When 'DueDateAtty' Then dda.Attorney
						When 'AppNumber' Then ''
						When 'System' Then 'P'
						When 'Indicator' Then dd.Indicator
						When 'ActionDue' Then dd.ActionDue
						When 'Owner' Then ow.Owner
						When 'CaseType' Then ''
						When 'ClientRef' Then ''
						When 'PatRegNumber' Then ''
						When 'RespOffice' Then i.RespOffice
						When 'AppPatNo' Then ''
						Else Null					
				End

				From tblPatDueDateInv dd  
							Inner Join tblPatActionDueInv ad  ON dd.ActId = ad.ActId
							Left Join tblAttorney ra  ON ad.ResponsibleID = ra.AttorneyID
							Inner Join tblPatInvention i  ON ad.InvId = i.InvId
							Left Join (Select InvID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
								 Inner Join tblPatOwnerInv oa on oa.OwnerId=o.OwnerId Group By InvId) ow 
								ON i.InvId = ow.InvId
							Left Join tblAttorney a1  ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2  ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3  ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4  ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5  ON i.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
							Left Join tblClient c  ON i.ClientID = c.ClientID
				Where 
					(dd.DateTaken IS NULL)					  
					And (@RespOffice Is Null or @RespOffice Like '%|' + i.RespOffice + '|%') 			
					--And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
					--		Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
					--		Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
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
					And (@ClientIDs is null or @ClientIDs Like '%|' + cast([i].[ClientID] as varchar) + '|%')
					And (@OwnerID = 0 Or Exists(Select 1 From tblPatOwnerInv oi Where oi.OwnerId=@OwnerId and oi.InvId=i.InvId) )
					And (@Title Is Null Or (@PatTitleOnCtryApp = 0 And i.InvTitle Like @Title))					
					And (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + i.RespOffice + '|%')  		
					And (@EntityFilterType is null 
							  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
							  or  (@EntityFilterType = '3' and  Exists(Select 1 From tblPatOwnerInv ownerFilter Where ownerFilter.InvId=i.InvId))
							  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
								   or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
								   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 					  or  (@EntityFilterType = '5' and Exists(Select 1 From tblPatInventorInv invtrFilter Where invtrFilter.InvId=i.InvId)))
					)

		End

			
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


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procSysQuickDocketListView]
(@SortCol varchar(100) = null, @SortOrder varchar(5) = '')
AS	
	-- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, DDId int null )
	    If @SortCol In ( 'DueDate', 'FilDate', 'IssRegDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], DDId )
					Select [System], DDId 
						From #tmpQD Order By SortColumnDate Desc,[System],DDId
			Else
				Insert Into @tmpSort ( [System], DDId )
					Select [System], DDId 
						From #tmpQD Order By SortColumnDate,[System],DDId
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], DDId )
					Select [System], DDId 
						From #tmpQD Order By SortColumnText Desc,[System],DDId 
			Else
				Insert Into @tmpSort ( [System], DDId )
					Select [System], DDId 
						From #tmpQD Order By SortColumnText,[System],DDId	

        Declare @GraceEndDate as date = dbo.fnAddWorkingDays(NULL, 2)	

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

 		-- return select
		Select  [System], ActId, DDId, DueDate, ActionDue, Indicator, Responsible,DueDateAtty, 
				 CaseNumber, Country, SubCase, CaseType, [Status], 
				 Client, ClientRef, [Owner], Attorney1, Attorney2, Attorney3,Attorney4,Attorney5, Attorneys,
				 AppNumber, FilDate, PatRegNumber, IssRegDate, 
				 Title, DueDateRemarks, ActionDueRemarks, RespOffice,
				 -- report fields below
				 CaseNumber + ' ' + isnull([Country], '') + ' ' + isnull([SubCase], '') As CaseNumberCountrySubCase,
				 IndicatorColor,
				 ActionType, tStamp,
				 isnull(DeDocketId,0) as DeDocketId, Instruction, isnull(DeDocketRemarks,'') as DeDocketRemarks, InstructedBy, InstructionDate, InstructionCompleted,ddktStamp,
				 Delegated,AppPatNo,FilIssDate,FinalDate,ddtStamp
			From 
			(	-- Patent --
				Select  
				         x.xRowNo, x.System, ad.ActId, dd.DDId, dd.DueDate, ad.ActionType, dd.ActionDue, dd.Indicator, ra.Attorney AS Responsible,dda.Attorney as DueDateAtty,
						 i.CaseNumber, ca.Country, ca.SubCase, ca.CaseType, ca.ApplicationStatus As [Status],
						 c.Client, ca.AppClientRef As ClientRef, 
						 ow.Owner,
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3, a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							+ Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
							+ Case When IsNull(dd.AttorneyID, '') = '' Then '' Else ', ' + dda.Attorney End
									, 1, 1, '') AS Attorneys,
						 ca.AppNumber, ca.FilDate, ca.PatNumber As PatRegNumber, ca.IssDate As IssRegDate, 
						 ca.AppTitle As Title, ca.RespOffice,dd.Remarks As DueDateRemarks,ad.Remarks as ActionDueRemarks, ad.tStamp,
						 ddk.DeDocketId,ddk.Instruction, ddk.Remarks as DeDocketRemarks, ddk.InstructedBy, ddk.InstructionDate, ddk.InstructionCompleted,ddk.ddktStamp,
						 cast(case when dg.DDId is null then 0 else 1 end as bit) as Delegated,
						 case when ca.PatNumber > '' then ca.PatNumber else ca.AppNumber end as AppPatNo,case when ca.IssDate is not null then ca.IssDate else ca.FilDate end as FilIssDate,
						 ISNULL(ic.value, '#ffffff') AS IndicatorColor, dbo.fnSysGetFinalDate([ad].[ActId], 'P') As FinalDate,dd.tStamp as ddTStamp
					From @tmpSort x 
							Inner Join tblPatDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblPatActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblPatCountryApplication ca With (NoLock) on ad.AppId = ca.AppId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = ca.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
							LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
							Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON ca.AppId = ow.AppId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
							Outer apply (
							  Select Top 1 DeDocketId, Instruction, Remarks, InstructionCompleted, InstructedBy, InstructionDate,tStamp as ddktStamp
							  From tblPatDueDateDeDocket Where DDId = dd.DDId and InstructionCompleted = 0	Order by InstructionDate Desc
						   ) ddk
 							Left Join (Select Distinct DdId from tblPatDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId

					Where x.System = 'P' 
                Union
				
				-- Patent Invention level --
				Select  
				         x.xRowNo, 'P' as System, ad.ActId, dd.DDId, dd.DueDate, ad.ActionType, dd.ActionDue, dd.Indicator, ra.Attorney AS Responsible,dda.Attorney as DueDateAtty,
						 i.CaseNumber, '' as Country, '' as SubCase, '' as CaseType, '' as  [Status],
						 c.Client, '' as  ClientRef, 
						 ow.Owner,
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3, a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							+ Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
							+ Case When IsNull(dd.AttorneyID, '') = '' Then '' Else ', ' + dda.Attorney End
									, 1, 1, '') AS Attorneys,
						 '' as AppNumber, null as FilDate, '' as PatRegNumber, null as IssRegDate, 
						 '' as Title, i.RespOffice,dd.Remarks As DueDateRemarks,ad.Remarks as ActionDueRemarks, ad.tStamp,
						 null as DeDocketId,null as Instruction, null as DeDocketRemarks, null as InstructedBy, null as InstructionDate, 
						 null as InstructionCompleted,null as ddktStamp,
						 cast(0 as bit) as Delegated,
						 '' as AppPatNo, null as FilIssDate,
						 ISNULL(ic.value, '#ffffff') AS IndicatorColor, dbo.fnSysGetFinalDate([ad].[ActId], 'PI') As FinalDate,dd.tStamp as ddTStamp
					From @tmpSort x 
							Inner Join tblPatDueDateInv dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblPatActionDueInv ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = ad.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
							LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
							Left Join (Select InvID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerInv oa on oa.OwnerId=o.OwnerId Group By InvId) ow 
						    ON i.InvId = ow.InvId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
					Where x.System = 'PI' 

				Union
				---- PL
				Select  
				         x.xRowNo, x.System, dd.ActId, dd.DDId, dd.DueDate, dd.ActionType, dd.ActionDue, dd.Indicator, '' AS Responsible, '' as DueDateAtty,
						 i.CaseNumber, ca.Country, ca.SubCase, ca.CaseType, ca.ApplicationStatus As [Status],
						 c.Client, ca.AppClientRef As ClientRef, 
						 ow.Owner,
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
									, 1, 1, '') AS Attorneys,
						 ca.AppNumber, ca.FilDate, ca.PatNumber As PatRegNumber, ca.IssDate As IssRegDate, 
						 ca.AppTitle As Title, ca.RespOffice,'' As DueDateRemarks, '' as ActionDueRemarks, null as tStamp,
						 0 as DeDocketId, '' as Instruction, '' as DeDocketRemarks, '' as InstructedBy, null as InstructionDate, cast(0 as bit) as InstructionCompleted, null as ddktStamp,
						 cast(0 as bit) as Delegated,
						 case when ca.PatNumber > '' then ca.PatNumber else ca.AppNumber end as AppPatNo,case when ca.IssDate is not null then ca.IssDate else ca.FilDate end as FilIssDate,
						 ISNULL(ic.value, '#ffffff') AS IndicatorColor, null As FinalDate,null as ddtStamp
					From @tmpSort x 
					Inner Join
					(Select t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, t3.PMSAppId AS ActId, 
						SearchAction AS ActionType, SearchAction AS ActionDue, 
						BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
						From tblPLSearchAction t1 Inner Join tblPLSearch t3 on t3.PLAppId=t1.PLAppId
						Where Not Exists(Select 1 From tblPLMapActionDue t2 Where t2.MapSearchAction=t1.SearchAction)
						Union
						Select  pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
									PLActId as DDID,PLActId as ActId,	pto.ActionType,	pto.ActionDue,	pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,'' as DateTaken
						From vwPLActionPTO_duedate pto
									Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
										AND (pto.ActionType = PMS.ActionType) 
										AND (pto.ActionDue = PMS.ActionDue)
										AND (pto.BaseDate = PMS.BaseDate)
						Where PMS.AppId Is Null	and pto.IncludeUpdate = 1 ) dd on dd.DDId=x.DDId
					Inner Join tblPatCountryApplication ca With (NoLock) on dd.AppId = ca.AppId
					Inner Join tblPatInvention i With (NoLock) on i.InvId = ca.InvId
					Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
					Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
					Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
					Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
					Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
					LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
					Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON ca.AppId = ow.AppId
					Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
					Where x.System = 'L' 


				Union
				-- Trademark
				Select x.xRowNo, x.System, ad.ActId, dd.DDId, dd.DueDate, ad.ActionType, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,dda.Attorney as DueDateAtty,
						 t.CaseNumber, t.Country, t.SubCase, t.CaseType, t.TrademarkStatus As [Status],
						 c.Client, t.ClientRef, ow.Owner, a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,
						 a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(t.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(t.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(t.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(t.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(t.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							+ Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
							+ Case When IsNull(dd.AttorneyID, '') = '' Then '' Else ', ' + dda.Attorney End
									, 1, 1, '') AS Attorneys,
						 t.AppNumber, t.FilDate, t.RegNumber As PatRegNumber, t.RegDate As IssRegDate, 
						 t.TrademarkName As Title, t.RespOffice,dd.Remarks As DueDateRemarks, ad.Remarks as ActionDueRemarks, ad.tStamp,
						 ddk.DeDocketId,ddk.Instruction, ddk.Remarks as DeDocketRemarks, ddk.InstructedBy, ddk.InstructionDate, ddk.InstructionCompleted,ddk.ddktStamp,
						 cast(case when dg.DDId is null then 0 else 1 end as bit) as Delegated,
						 case when t.RegNumber > '' then t.RegNumber else t.AppNumber end as AppPatNo,case when t.RegDate is not null then t.RegDate else t.FilDate end as FilIssDate,
						  ISNULL(ic.value, '#ffffff') AS IndicatorColor, dbo.fnSysGetFinalDate([ad].[ActId], 'T') As FinalDate,dd.tStamp  as ddTStamp
					From @tmpSort x 
							Inner Join tblTmkDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblTmkActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblTmkTrademark t With (NoLock) on ad.TmkId = t.TmkId
							Left Join tblAttorney a1 With (NoLock) ON t.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON t.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON t.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON t.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON t.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
							LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
							Left Join (Select TmkId, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o Inner Join 
					          tblTmkOwner oa on oa.OwnerId=o.OwnerId Group By TmkId) ow 
						    ON t.TmkId = ow.TmkId
							Left Join tblClient c With (NoLock) ON t.ClientID = c.ClientID
							Outer apply (
							  Select Top 1 DeDocketId, Instruction, Remarks, InstructionCompleted, InstructedBy, InstructionDate,tStamp as ddktStamp
							  From tblTmkDueDateDeDocket Where DDId = dd.DDId and InstructionCompleted = 0	Order by InstructionDate Desc
						   ) ddk
						   Left Join (Select Distinct DdId from tblTmkDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId
					Where x.System = 'T' 
				Union
				---- TL
				Select x.xRowNo, x.System, dd.ActId, dd.DDId, dd.DueDate, dd.ActionType, dd.ActionDue, dd.Indicator, '' As Responsible, '' as DueDateAtty,
						 t.CaseNumber, t.Country, t.SubCase, t.CaseType, t.TrademarkStatus As [Status],
						 c.Client, t.ClientRef, ow.Owner, a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,
						 a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(t.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(t.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(t.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(t.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
						    + Case When IsNull(t.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							, 1, 1, '') AS Attorneys,
						 t.AppNumber, t.FilDate, t.RegNumber As PatRegNumber, t.RegDate As IssRegDate, 
						 t.TrademarkName As Title, t.RespOffice,'' As DueDateRemarks, '' as ActionDueRemarks, null as tStamp,
						 0 as DeDocketId,'' as Instruction, '' as DeDocketRemarks, '' as InstructedBy, null as InstructionDate, cast(0 as bit) as InstructionCompleted, null as ddktStamp,
						 cast(0 as bit) as Delegated,
						 case when t.RegNumber > '' then t.RegNumber else t.AppNumber end as AppPatNo,case when t.RegDate is not null then t.RegDate else t.FilDate end as FilIssDate,
						 ISNULL(ic.value, '#ffffff') AS IndicatorColor, null As FinalDate,null as ddtStamp
					From @tmpSort x Inner Join
							(Select t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, t3.TMSTmkId AS ActId, 
							SearchAction AS ActionType, SearchAction AS ActionDue, 
							BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
							From tblTLSearchAction t1 Inner Join tblTLSearch t3 on t3.TLTmkId=t1.TLTmkId
							Where Not Exists(Select 1 From tblTLMapActionDue t2 Where t2.MapSearchAction=t1.SearchAction)
							Union
							Select  pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
										TLActID as DDID,TLActID as ActId,	pto.ActionType,	pto.ActionDue,	pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
							From vwTLActionPTO_duedate pto
										Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
											AND (pto.ActionType = TMS.ActionType) 
											AND (pto.ActionDue = TMS.ActionDue)
											AND (pto.BaseDate = TMS.BaseDate)
							Where TMS.TMSTmkId Is Null	and pto.IncludeUpdate = 1) dd on dd.DDId=x.DDId
							Inner Join tblTmkTrademark t With (NoLock) on dd.TmkId = t.TmkId
							Left Join tblAttorney a1 With (NoLock) ON t.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON t.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON t.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON t.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON t.Attorney5ID = a5.AttorneyID
							LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
							Left Join (Select TmkId, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o Inner Join 
					          tblTmkOwner oa on oa.OwnerId=o.OwnerId Group By TmkId) ow 
						    ON t.TmkId = ow.TmkId
							Left Join tblClient c With (NoLock) ON t.ClientID = c.ClientID
							Outer apply (
							  Select Top 1 DeDocketId, Instruction, Remarks, InstructionCompleted, InstructedBy, InstructionDate,tStamp as ddktStamp
							  From tblTmkDueDateDeDocket Where DDId = dd.DDId and InstructionCompleted = 0	Order by InstructionDate Desc
						   ) ddk
					Where x.System = 'M' 
				Union

				---- General Matters
				Select x.xRowNo, x.System, ad.ActId, dd.DDId, dd.DueDate, ad.ActionType, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,dda.Attorney as DueDateAtty,
						 g.CaseNumber, '' As Country, g.SubCase, g.MatterType As CaseType, g.MatterStatus As [Status],
						 c.Client, g.ClientRef, '' As Owner, a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,
						 a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						  Stuff(Case When IsNull(matatty.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(matatty.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(matatty.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(matatty.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
	                        + Case When IsNull(matatty.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							+ Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
							+ Case When IsNull(dd.AttorneyID, '') = '' Then '' Else ', ' + dda.Attorney End
									, 1, 1, '') AS Attorneys,
						 '' As AppNumber, g.EffectiveOpenDate As FilDate, '' As PatRegNumber, g.TerminationEndDate As IssRegDate, 
						 g.MatterTitle As Title, g.RespOffice, dd.Remarks As DueDateRemarks, ad.Remarks as ActionDueRemarks, ad.tStamp,
						 ddk.DeDocketId,ddk.Instruction, ddk.Remarks as DeDocketRemarks, ddk.InstructedBy, ddk.InstructionDate, ddk.InstructionCompleted,ddk.ddktStamp,
						 cast(case when dg.DDId is null then 0 else 1 end as bit) as Delegated,
						 '' as AppPatNo,case when g.TerminationEndDate is not null then g.TerminationEndDate else g.EffectiveOpenDate end as FilIssDate,
						 ISNULL(ic.value, '#ffffff') AS IndicatorColor, dbo.fnSysGetFinalDate([ad].[ActId], 'G') As FinalDate,dd.tStamp  as ddTStamp
					From @tmpSort x 
							Inner Join tblGMDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblGMActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblGMMatter g With (NoLock) on ad.MatId = g.MatId
							Left Join tblClient c With (NoLock) ON g.ClientID = c.ClientID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id,[4] as Attorney4Id,[5] as Attorney5Id   from 
										(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
										Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
							on matatty.MatId=g.MatId
				           Left Join tblAttorney a1 With (NoLock) ON matatty.Attorney1ID = a1.AttorneyID
					       Left Join tblAttorney a2 With (NoLock) ON matatty.Attorney2ID = a2.AttorneyID
					       Left Join tblAttorney a3 With (NoLock) ON matatty.Attorney3ID = a3.AttorneyID
						   Left Join tblAttorney a4 With (NoLock) ON matatty.Attorney4ID = a4.AttorneyID
						   Left Join tblAttorney a5 With (NoLock) ON matatty.Attorney5ID = a5.AttorneyID
						   Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
						   LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
						   Outer apply (
							  Select Top 1 DeDocketId, Instruction, Remarks, InstructionCompleted, InstructedBy, InstructionDate,tStamp as ddktStamp
							  From tblGMDueDateDeDocket Where DDId = dd.DDId and InstructionCompleted = 0	Order by InstructionDate Desc
						   ) ddk
						   Left Join (Select Distinct DdId from tblGMDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId
					Where x.System = 'G' 
			    Union
				---- DMS
				Select x.xRowNo, x.System, ad.ActId, dd.DDId, dd.DueDate, ad.ActionType, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,dda.Attorney as DueDateAtty,
						 d.DisclosureNumber as CaseNumber, '' As Country, '' as SubCase, '' as  CaseType, d.DisclosureStatus As [Status],
						 c.Client, '' as ClientRef, ow.Owner, a1.Attorney As Attorney1, '' As Attorney2, '' As Attorney3,'' As Attorney4, '' As Attorney5,
						  Stuff(Case When IsNull(d.AttorneyID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
                            + Case When IsNull(dd.AttorneyID, '') = '' Then '' Else ', ' + dda.Attorney End
									, 1, 1, '') AS Attorneys,
						 '' As AppNumber, null As FilDate, '' As PatRegNumber, null As IssRegDate, 
						 d.DisclosureTitle As Title, d.RespOffice, dd.Remarks As DueDateRemarks,ad.Remarks as ActionDueRemarks, ad.tStamp,
						 0 as DeDocketId, '' as Instruction, '' as DeDocketRemarks, '' as InstructedBy, null as InstructionDate, cast(0 as bit)  as InstructionCompleted, null as ddktStamp,
						 cast(case when dg.DDId is null then 0 else 1 end as bit) as Delegated,
						 '' as AppPatNo, d.DisclosureDate as FilIssDate,
						 ISNULL(ic.value, '#ffffff') AS IndicatorColor, dbo.fnSysGetFinalDate([ad].[ActId], 'D') As FinalDate,dd.tStamp  as ddTStamp
					From @tmpSort x 
							Inner Join tblDMSDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblDMSActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblDMSDisclosure d  ON ad.DMSId = d.DMSId
							Left Join tblClient c With (NoLock) ON d.ClientID = c.ClientID
							Left Join tblOwner ow With (NoLock) ON d.OwnerID = ow.OwnerId
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
				           Left Join tblAttorney a1 With (NoLock) ON d.AttorneyID = a1.AttorneyID
						   Left Join tblAttorney dda With (NoLock) ON dd.AttorneyId = dda.AttorneyID
						   LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
						   Left Join (Select Distinct DdId from tblDMSDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId
					Where x.System = 'D' 

              Union
              ---- AMS

			  Select  
				         x.xRowNo, x.System, dd.DDId as ActId, dd.DDId, dd.DueDate, dd.ActionType, dd.ActionDue, dd.Indicator, '' AS Responsible, '' as DueDateAtty,
						 i.CaseNumber, dd.Country, dd.SubCase, dd.CaseType, dd.ApplicationStatus As [Status],
						 c.Client, dd.AppClientRef As ClientRef, 
						 ow.Owner,
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3, a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							+ Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							, 1, 1, '') AS Attorneys,
						 dd.AppNumber, dd.FilDate, dd.PatNumber As PatRegNumber, dd.IssDate As IssRegDate, 
						 dd.AppTitle As Title, dd.RespOffice,'' As DueDateRemarks, '' as ActionDueRemarks, null as tStamp,
						 0 as DeDocketId, '' as Instruction, '' as DeDocketRemarks, '' as InstructedBy, null as InstructionDate, cast(0 as bit)  as InstructionCompleted, null as ddktStamp,
						 cast(0 as bit) as Delegated,
						 case when dd.PatNumber > '' then dd.PatNumber else dd.AppNumber end as AppPatNo,case when dd.IssDate is not null then dd.IssDate else dd.FilDate end as FilIssDate,
						  '#ffffff' AS IndicatorColor, null As FinalDate, null as ddtStamp
					From @tmpSort x 
							Inner Join 
							(
								Select amsd.DueId as  DdId, 'Maintenance Fee Due' as ActionDue, amsd.AnnuityDueDate as DueDate,  'Due Date' as Indicator,'Maintenance Fee Due' as ActionType,
								 amsd.AnnuityDueDate as BaseDate, ca.AppId, ca.InvId, ca.FilDate, ca.IssDate, ca.ApplicationStatus, ca.CaseNumber,ca.Country, ca.SubCase, ca.AgentID, 
								 ca.RespOffice,	 ca.AppNumber, ca.CaseType, ca.AppClientRef, ca.PatNumber, ca.AppTitle, amsd.tStamp
								From tblAMSDue amsd Inner Join tblAMSMain amsm on amsd.AnnId=amsm.AnnId 
								Inner Join tblPatCountryApplication ca on ca.CaseNumber=amsm.CaseNumber and ca.Country=amsm.Country and ca.SubCase=amsm.SubCase
								Where    (amsd.PaymentType like 'ANN%' Or amsd.PaymentType='WORKING') And 
					          IsNull(amsd.IgnoreRecord, 0) = 0 And IsNull(amsd.CPIDeleteFlag, 0) = 0 
						  And (IsNull(amsm.EndClientHandles, 0) = 0 Or amsm.SendReminder = 1)
				          And dbo.fnAMSIsInstructable(amsm.Country, amsm.CPICaseType, amsm.CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1

							)
							dd on x.DDId = dd.DDId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = dd.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON dd.AppId = ow.AppId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
							
					Where x.System = 'A' 

	
			) As tmp  Order By xRowNo

go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER PROCEDURE [dbo].[procSysQuickDocketCalView]
AS	
    Declare @CurrentDate datetime
	Set @CurrentDate = getdate()

	Declare @GraceEndDate as date = dbo.fnAddWorkingDays(NULL, 2)	

	Select  [System],
			[OwnerID] = Case [System] When 'P' Then 1 When 'L' Then 2 When 'T' Then 3 When 'M' Then 4 When 'G' Then 5 When 'D' Then 6 When 'A' Then 7 End
			,DDId AS TaskID, ActId,
				 ActionDueSubject = ActionDue  + 
						' (' + CaseNumber +
							Case When Country = '' Then '' Else ', ' + Country End +
							Case When ISNULL(SubCase, '') = '' Then '' Else ', ' + SubCase End + ')',

                 [Title] = ActionDue  + 
						' (' + CaseNumber +
							Case When Country = '' Then '' Else ', ' + Country End +
							Case When ISNULL(SubCase, '') = '' Then '' Else ', ' + SubCase End + ')',				  
				 [Start] = 
						DateAdd (minute, 30 * 
									( Case When (Row_Number() Over(Partition By DueDate Order By SysRank, ActionDue)) > 47 THEN 47
											 Else (Row_Number() Over(Partition By DueDate Order By SysRank, ActionDue)) End ), DueDate),
				 [End] = 
						DateAdd (minute, 30 * 
									( Case When (Row_Number() Over(Partition By DueDate Order By SysRank, ActionDue)) > 47 THEN 47
											 Else (Row_Number() Over(Partition By DueDate Order By SysRank, ActionDue)) End ), DueDate),
				 [Description] = [ActionDue] + + '|' +
						' (' + [CaseNumber] +
							Case When [Country] = '' Then '' Else ', ' + [Country] + '|' End +
							Case When ISNULL([SubCase], '') = '' Then '' Else ', ' + [SubCase] + '|'End + ')' + 
			
						Char(13) +	
						Case  
							When [System] In ('T', 'M') Then 'Trademark'
							Else 'Title'
						End + ': ' +
						IsNull([Title], '') + '|' +
						
						Case  
							When [System] = 'G' Then '' 
							Else char(13) + 'App No: ' + ISNULL([AppNumber], '') + '|' 
						End +
						char(13) +	
						
						Case 
							When [System] = 'G' Then 'Effective Open'
							Else 'Filing'
						End + ' Date: ' + 
						replace(IsNull(Convert(varchar(12), [FilDate], 106), ''), ' ', '-') + 
						
						char(13) + 
						'Remarks: ' + ISNULL(ActionDueRemarks, '')
				, ActionDue, CaseNumber, Country, SubCase, ISNULL(AppNumber, '') AS AppNumber, FilDate, ISNULL(Title, '') AS RecordTitle, DueDate,
				'' AS StartTimeZone, '' AS EndTimezone, '' AS RecurrenceRule, '' AS RecurrenceException, Cast(1 AS BIT) AS ISAllDay,Cast(PastDue as bit) as IsPastDue
		From
			(
				-- Patent
				Select 1 As SysRank, x.System, ad.ActId, dd.DDId, dd.DueDate, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,
						 i.CaseNumber, ca.Country, ca.SubCase, ca.CaseType, ca.ApplicationStatus As [Status],
						 c.Client, ca.AppClientRef As ClientRef, ow.Owner, 
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3, a4.Attorney As Attorney4, a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							  + Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							  + Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							  + Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							  + Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							  + Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
									, 1, 1, '') AS Attorneys,
						 ca.AppNumber, ca.FilDate, ca.PatNumber As PatRegNumber, ca.IssDate As IssRegDate, 
						 ca.AppTitle As Title, dd.Remarks As DueDateRemarks,ad.Remarks as ActionDueRemarks,
						 ca.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
							Inner Join tblPatDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblPatActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblPatCountryApplication ca With (NoLock) on ad.AppId = ca.AppId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = ca.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join tblAgent ag With (NoLock) ON ca.AgentID = ag.AgentID
							Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON ca.AppId = ow.AppId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
					Where x.System = 'P' 
				Union
				-- Patent Invention
				Select 1 As SysRank, 'P' as System, ad.ActId, dd.DDId, dd.DueDate, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,
						 i.CaseNumber, '' as Country, '' as SubCase, '' as CaseType, '' As [Status],
						 c.Client, '' as ClientRef, ow.Owner, 
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3, a4.Attorney As Attorney4, a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							  + Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							  + Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							  + Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							  + Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							  + Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
									, 1, 1, '') AS Attorneys,
						 '' as AppNumber, null as FilDate, '' as PatRegNumber, null As IssRegDate, 
						 '' As Title, dd.Remarks As DueDateRemarks,ad.Remarks as ActionDueRemarks,
						 i.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
							Inner Join tblPatDueDateInv dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblPatActionDueInv ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = ad.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join (Select InvID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerInv oa on oa.OwnerId=o.OwnerId Group By InvId) ow 
						    ON i.InvId = ow.InvId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
					Where x.System = 'PI' 

				Union
				-- RTS
				Select 3 As SysRank, x.System, dd.ActId, dd.DDId, dd.DueDate, dd.ActionDue, dd.Indicator, '' As Responsible,
						 i.CaseNumber, ca.Country, ca.SubCase, ca.CaseType, ca.ApplicationStatus As [Status],
						 c.Client, ca.AppClientRef As ClientRef, ow.Owner, 
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							  + Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							  + Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							  + Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							  + Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
									, 1, 1, '') AS Attorneys,
						 ca.AppNumber, ca.FilDate, ca.PatNumber As PatRegNumber, ca.IssDate As IssRegDate, 
						 ca.AppTitle As Title, '' As DueDateRemarks, '' as ActionDueRemarks,
						 ca.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
					Inner Join
					(Select t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, t3.PMSAppId AS ActId, 
						SearchAction AS ActionType, SearchAction AS ActionDue, 
						BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
						From tblPLSearchAction t1 Inner Join tblPLSearch t3 on t3.PLAppId=t1.PLAppId
						Where Not Exists(Select 1 From tblPLMapActionDue t2 Where t2.MapSearchAction=t1.SearchAction)
						Union
						Select  pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
									PLActId as DDID,PLActId as ActId,	pto.ActionType,	pto.ActionDue,	pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,'' as DateTaken
						From vwPLActionPTO_duedate pto
									Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
										AND (pto.ActionType = PMS.ActionType) 
										AND (pto.ActionDue = PMS.ActionDue)
										AND (pto.BaseDate = PMS.BaseDate)
						Where PMS.AppId Is Null	and pto.IncludeUpdate = 1 ) dd on dd.DDId=x.DDId
							Inner Join tblPatCountryApplication ca With (NoLock) on dd.AppId = ca.AppId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = ca.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join tblAgent ag With (NoLock) ON ca.AgentID = ag.AgentID
							Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON ca.AppId = ow.AppId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
					Where x.System = 'L' 
				Union
				-- Trademark
				Select 4 As SysRank, x.System, ad.ActId, dd.DDId, dd.DueDate,
				dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,
						 t.CaseNumber, t.Country, t.SubCase, t.CaseType, t.TrademarkStatus As [Status],
						 c.Client, t.ClientRef, ow.Owner, 						 
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,
						 a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(t.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							  + Case When IsNull(t.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							  + Case When IsNull(t.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							  + Case When IsNull(t.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							  + Case When IsNull(t.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
						      + Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
									, 1, 1, '') AS Attorneys,
						 t.AppNumber, t.FilDate, t.RegNumber As PatRegNumber, t.RegDate As IssRegDate, 
						 t.TrademarkName As Title, '' As DueDateRemarks,'' as ActionDueRemarks,
						 t.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
							Inner Join tblTmkDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblTmkActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblTmkTrademark t With (NoLock) on ad.TmkId = t.TmkId
							Left Join tblAttorney a1 With (NoLock) ON t.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON t.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON t.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON t.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON t.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join tblAgent ag With (NoLock) ON t.AgentID = ag.AgentID
							Left Join (Select TmkId, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o Inner Join 
					          tblTmkOwner oa on oa.OwnerId=o.OwnerId Group By TmkId) ow 
						    ON t.TmkId = ow.TmkId
							Left Join tblClient c With (NoLock) ON t.ClientID = c.ClientID
					Where x.System = 'T' 
				Union
				-- TL
				Select 5 As SysRank, x.System, dd.ActId, dd.DDId, dd.DueDate,
				dd.ActionDue, dd.Indicator, '' As Responsible,
						 t.CaseNumber, t.Country, t.SubCase, t.CaseType, t.TrademarkStatus As [Status],
						 c.Client, t.ClientRef, ow.Owner, 						 
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(t.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							  + Case When IsNull(t.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							  + Case When IsNull(t.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							  + Case When IsNull(t.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							  + Case When IsNull(t.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
									, 1, 1, '') AS Attorneys,
						 t.AppNumber, t.FilDate, t.RegNumber As PatRegNumber, t.RegDate As IssRegDate, 
						 t.TrademarkName As Title, '' As DueDateRemarks, '' as ActionDueRemarks,
						 t.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
							Inner Join
							(Select t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, t3.TMSTmkId AS ActId, 
							SearchAction AS ActionType, SearchAction AS ActionDue, 
							BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
							From tblTLSearchAction t1 Inner Join tblTLSearch t3 on t3.TLTmkId=t1.TLTmkId
							Where Not Exists(Select 1 From tblTLMapActionDue t2 Where t2.MapSearchAction=t1.SearchAction)
							Union
							Select  pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
										TLActID as DDID,TLActID as ActId,	pto.ActionType,	pto.ActionDue,	pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
							From vwTLActionPTO_duedate pto
										Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
											AND (pto.ActionType = TMS.ActionType) 
											AND (pto.ActionDue = TMS.ActionDue)
											AND (pto.BaseDate = TMS.BaseDate)
							Where TMS.TMSTmkId Is Null	and pto.IncludeUpdate = 1) dd on dd.DDId=x.DDId
							Inner Join tblTmkTrademark t With (NoLock) on dd.TmkId = t.TmkId
							Left Join tblAttorney a1 With (NoLock) ON t.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON t.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON t.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON t.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON t.Attorney5ID = a5.AttorneyID
							Left Join tblAgent ag With (NoLock) ON t.AgentID = ag.AgentID
							Left Join (Select TmkId, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o Inner Join 
					          tblTmkOwner oa on oa.OwnerId=o.OwnerId Group By TmkId) ow 
						    ON t.TmkId = ow.TmkId
							Left Join tblClient c With (NoLock) ON t.ClientID = c.ClientID
					Where x.System = 'M' 
				Union
				-- General Matters
				Select 6 As SysRank, x.System, ad.ActId, dd.DDId, dd.DueDate, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,
						 g.CaseNumber, '' As Country, g.SubCase, g.MatterType As CaseType, g.MatterStatus As [Status],
						 c.Client, g.ClientRef, '' As Owner, a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,
						 a4.Attorney As Attorney4,a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(matatty.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							  + Case When IsNull(matatty.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							  + Case When IsNull(matatty.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							  + Case When IsNull(matatty.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
							  + Case When IsNull(matatty.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
						      + Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
									, 1, 1, '') AS Attorneys,
						 '' As AppNumber, g.EffectiveOpenDate As FilDate, '' As PatRegNumber, g.TerminationEndDate As IssRegDate, 
						 g.MatterTitle As Title, dd.Remarks As DueDateRemarks, ad.Remarks as ActionDueRemarks,
						 g.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x Inner Join tblGMDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblGMActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblGMMatter g With (NoLock) on ad.MatId = g.MatId
							Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id,[4] as Attorney4Id,[5] as Attorney5Id   from 
										(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
										Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
							on matatty.MatId=g.MatId
				            Left Join tblAttorney a1  ON matatty.Attorney1ID = a1.AttorneyID
					        Left Join tblAttorney a2  ON matatty.Attorney2ID = a2.AttorneyID
					        Left Join tblAttorney a3  ON matatty.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4  ON matatty.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5  ON matatty.Attorney5ID = a5.AttorneyID
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
							Left Join tblClient c With (NoLock) ON g.ClientID = c.ClientID
					Where x.System = 'G' 

                 Union
				 -- DMS
				 Select 7 As SysRank, x.System, ad.ActId, dd.DDId, dd.DueDate, dd.ActionDue, dd.Indicator, ra.Attorney As Responsible,
						 d.DisclosureNumber as CaseNumber, '' As Country, '' as SubCase, '' as  CaseType, d.DisclosureStatus As [Status],
						 						 c.Client, '' as ClientRef, ow.Owner, a1.Attorney As Attorney1, '' As Attorney2, '' As Attorney3,
												 '' As Attorney4, '' As Attorney5,
						  Stuff(Case When IsNull(d.AttorneyID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(ad.ResponsibleID, '') = '' Then '' Else ', ' + ra.Attorney End
									, 1, 1, '') AS Attorneys,
						 '' As AppNumber, null As FilDate, '' As PatRegNumber, null As IssRegDate, 

						 d.DisclosureTitle As Title, dd.Remarks As DueDateRemarks, ad.Remarks as ActionDueRemarks,
						 d.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
					        Inner Join tblDMSDueDate dd With (NoLock) on x.DDId = dd.DDId
							Inner Join tblDMSActionDue ad With (NoLock) on dd.ActId = ad.ActId
							Inner Join tblDMSDisclosure d  ON ad.DMSId = d.DMSId
							Left Join tblClient c With (NoLock) ON d.ClientID = c.ClientID
							Left Join tblOwner ow With (NoLock) ON d.OwnerID = ow.OwnerId
							Left Join tblAttorney ra With (NoLock) ON ad.ResponsibleID = ra.AttorneyID
				           Left Join tblAttorney a1 With (NoLock) ON d.AttorneyID = a1.AttorneyID
					Where x.System = 'D' 

                 Union
				 -- AMS
                 Select  8 As SysRank, x.System, dd.DDId as ActId, dd.DDId, dd.DueDate, dd.ActionDue, dd.Indicator, '' AS Responsible,
						 i.CaseNumber, dd.Country, dd.SubCase, dd.CaseType, dd.ApplicationStatus As [Status],
						 c.Client, dd.AppClientRef As ClientRef, ow.Owner,
						 a1.Attorney As Attorney1, a2.Attorney As Attorney2, a3.Attorney As Attorney3,
						 a4.Attorney As Attorney4, a5.Attorney As Attorney5,
						 Stuff(Case When IsNull(i.Attorney1ID, '') = '' Then '' Else ', ' + a1.Attorney End 
							+ Case When IsNull(i.Attorney2ID, '') = '' Then '' Else ', ' + a2.Attorney End 		
							+ Case When IsNull(i.Attorney3ID, '') = '' Then '' Else ', ' + a3.Attorney End
							+ Case When IsNull(i.Attorney4ID, '') = '' Then '' Else ', ' + a4.Attorney End
						    + Case When IsNull(i.Attorney5ID, '') = '' Then '' Else ', ' + a5.Attorney End
							, 1, 1, '') AS Attorneys,
						 dd.AppNumber, dd.FilDate, dd.PatNumber As PatRegNumber, dd.IssDate As IssRegDate, 
						 dd.AppTitle As Title, '' As DueDateRemarks, '' as ActionDueRemarks,
						 dd.RespOffice,Case When DateDiff(day,@CurrentDate,dd.DueDate) < 0 then 1 else 0 end As PastDue
					From #tmpQD x 
							Inner Join 
							(
								Select amsd.DueId as  DdId, 'Maintenance Fee Due' as ActionDue, amsd.AnnuityDueDate as DueDate,  'Due Date' as Indicator,'Maintenance Fee Due' as ActionType,
								 amsd.AnnuityDueDate as BaseDate, ca.AppId, ca.InvId, ca.FilDate, ca.IssDate, ca.ApplicationStatus, ca.CaseNumber,ca.Country, ca.SubCase, ca.AgentID, 
								 ca.RespOffice,	 ca.AppNumber, ca.CaseType, ca.AppClientRef, ca.PatNumber, ca.AppTitle, amsd.tStamp
								From tblAMSDue amsd Inner Join tblAMSMain amsm on amsd.AnnId=amsm.AnnId 
								Inner Join tblPatCountryApplication ca on ca.CaseNumber=amsm.CaseNumber and ca.Country=amsm.Country and ca.SubCase=amsm.SubCase
								Where    (amsd.PaymentType like 'ANN%' Or amsd.PaymentType='WORKING') And 
					          IsNull(amsd.IgnoreRecord, 0) = 0 And IsNull(amsd.CPIDeleteFlag, 0) = 0 
						      And (IsNull(amsm.EndClientHandles, 0) = 0 Or amsm.SendReminder = 1)
				              And dbo.fnAMSIsInstructable(amsm.Country, amsm.CPICaseType, amsm.CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1
							)
							dd on x.DDId = dd.DDId
							Inner Join tblPatInvention i With (NoLock) on i.InvId = dd.InvId
							Left Join tblAttorney a1 With (NoLock) ON i.Attorney1ID = a1.AttorneyID
							Left Join tblAttorney a2 With (NoLock) ON i.Attorney2ID = a2.AttorneyID
							Left Join tblAttorney a3 With (NoLock) ON i.Attorney3ID = a3.AttorneyID
							Left Join tblAttorney a4 With (NoLock) ON i.Attorney4ID = a4.AttorneyID
							Left Join tblAttorney a5 With (NoLock) ON i.Attorney5ID = a5.AttorneyID
							Left Join (Select AppID, STRING_AGG(o.[Owner], '; ') within group(order by OrderOfEntry) as [Owner] From tblOwner o 
						     Inner Join tblPatOwnerApp oa on oa.OwnerId=o.OwnerId Group By AppId) ow 
						    ON dd.AppId = ow.AppId
							Left Join tblClient c With (NoLock) ON i.ClientID = c.ClientID
							
					Where x.System = 'A' 




			) As tmp
		Order By DueDate

go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER      PROCEDURE [dbo].[procSysQuickDocketUpdate]
	(
		 @SystemTypes varchar(50) = null	
		, @ActiveSwitch varchar(1) = null			-- 1 Active, 0 Inactive, 2 All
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
		, @StatusOp varchar(2) = null
		, @Status nvarchar(15)=null
		, @FilterAtty nvarchar(50) = null	
		, @TargetData varchar(5)  = 'lst'
		, @InBehalfOf varchar(256)=null
		, @Delegated  bit = 0
		, @TrackOne  bit = 0
		, @PODocketed  bit = 0
		, @DateType char(1) = null
		, @SpecificDate datetime = null
		, @UpdatedBy nvarchar(20) = null
		
)
AS
	-- check systems
	Declare @IsPatent_On bit = 0
	Declare @IsTrademark_On bit = 0
	Declare @IsGenMatter_On bit = 0
	Declare @IsDMS_On bit = 0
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
		If Charindex('|D|', @SystemTypes) > 0 Set @IsDMS_On = 1 Else Set @IsDMS_On = 0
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
	
	Create Table #tmpQD (RowID int IDENTITY, [System] nvarchar(1), DDId int)
	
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


		Insert Into #tmpQD ([System], DDId)
		Select Distinct 'P', dd.DDId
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
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate
							From tblPatDueDateDeDocket Where DDId = dd.DDId Order by InstructionDate Desc
						   ) ddk
			            Left Join (Select Distinct DdId from tblPatDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId
			Where 
				(dd.DateTaken IS NULL)					  
				And (@RespOffice Is Null or @RespOffice Like '%|' + ca.RespOffice + '|%') 			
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
				And ((@DeDocketUninstructedOnly = 1 AND [ddk].[Instruction] IS  NULL) OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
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


		Insert Into #tmpQD ([System], DDId)
		Select Distinct 'T', dd.DDId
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
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate
							From tblTmkDueDateDeDocket Where DDId = dd.DDId Order by InstructionDate Desc
						   ) ddk
			        Left Join (Select Distinct DdId from tblTmkDueDateDelegation With (NoLock)) dg on dg.DdId=dd.DdId

			Where 
				(dd.DateTaken IS NULL)	and			
				(@RespOffice Is Null or @RespOffice Like '%|' + t.RespOffice + '|%')  		
				And (@ActiveSwitch Is Null Or @ActiveSwitch = '' Or @ActiveSwitch = '2'
						Or (@ActiveSwitch = '0' And s.ActiveSwitch =  0)
						Or (@ActiveSwitch = '1' And s.ActiveSwitch <> 0))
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
				And ((@DeDocketUninstructedOnly = 1 AND [ddk].[Instruction] IS  NULL) OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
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

		Insert Into #tmpQD ([System], DDId)
		Select Distinct 'G', dd.DDId
			From tblGMDueDate dd  
						Inner Join tblGMActionDue ad  ON dd.ActId = ad.ActId
						Left Join tblAttorney ra  ON ad.ResponsibleID = ra.AttorneyID
						Inner Join tblGMMatter g  ON ad.MatId = g.MatId
						Inner Join tblGMMatterStatus s  ON g.MatterStatus = s.MatterStatus
						Left Join tblClient c  ON g.ClientID = c.ClientID
						Left Join tblAgent ag  ON g.AgentID = ag.AgentID
						Left Join ( Select DDId, DateCreated From tblGMDueDate_Log Where @IsSearch_DueDateLog = 1 ) tmpLog On dd.DDId = tmpLog.DDId
						Outer apply (
							Select Top 1 Instruction, InstructedBy, InstructionCompleted, InstructionDate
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
				And ((@DeDocketUninstructedOnly = 1 AND [ddk].[Instruction] IS  NULL) OR (@DeDocketUninstructedOnly = 0) OR (@DeDocketUninstructedOnly is null))
				And (@Delegated IS NULL OR (@Delegated = 1 AND dg.DdId IS  NOT NULL) OR (@Delegated = 0 AND dg.DdId IS NULL))
				
	End

	If @IsDMS_On <> 0  
	Begin
		Set @RespOfficePat2Filter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
		if (@RespOfficePat2Filter='')
		   Set @RespOfficePat2Filter =  null

		Insert Into #tmpQD ([System], DDId)
		Select Distinct 'D', dd.DDId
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
    
	Update dd Set dd.DateTaken = @SpecificDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblPatDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='P' and (@DateType='1' or @DateType='3') 	 
	Update dd Set dd.DateTaken = dd.DueDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblPatDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='P' and @DateType='2'

	Update dd Set dd.DateTaken = @SpecificDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblTmkDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='T' and (@DateType='1' or @DateType='3') 	 
	Update dd Set dd.DateTaken = dd.DueDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblTmkDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='T' and @DateType='2'

	Update dd Set dd.DateTaken = @SpecificDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblGMDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='G' and (@DateType='1' or @DateType='3') 	 
	Update dd Set dd.DateTaken = dd.DueDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblGMDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='G' and @DateType='2'

	Update dd Set dd.DateTaken = @SpecificDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblDMSDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='D' and (@DateType='1' or @DateType='3') 	 
	Update dd Set dd.DateTaken = dd.DueDate,UpdatedBy=@UpdatedBy,LastUpdate=getdate()  From tblDMSDueDate dd Inner Join #tmpQD tmp on tmp.DDId=dd.DDId Where dd.DateTaken is null and tmp.System='D' and @DateType='2'

go
/* ronald 02202024 end*/

/* ty 20240222 */

UPDATE tblGSField
SET SQLFunction = '[dbo].[fnGS_GetValues](''TmkCost'', ''ImageTitle'', cost.CostTrackId, '';'', '''')'
WHERE ScreenId = 7 AND TableId = 39 AND FieldName = 'ImageTitle'
GO

IF NOT EXISTS (SELECT 1 FROM tblGSField WHERE FieldName = 'Tags')
BEGIN
	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Invention Document Tags', 31, '[dbo].[fnGS_GetValues](''Inv'', ''ImageTag'', inv.InvId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwPatImageInv'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'App Document Tags', 51, '[dbo].[fnGS_GetValues](''App'', ''ImageTag'', app.AppId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwPatImageApp'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Pat Action Document Tags', 11, '[dbo].[fnGS_GetValues](''PatAct'', ''ImageTag'', ad.ActId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwPatImageAct'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Pat Cost Document Tags', 11, '[dbo].[fnGS_GetValues](''PatCost'', ''ImageTag'', cost.CostTrackId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwPatImageCostTracking'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Tmk Document Tags', 51, '[dbo].[fnGS_GetValues](''Tmk'', ''ImageTag'', tmk.TmkId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwTmkImage'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Tmk Action Document Tags', 11, '[dbo].[fnGS_GetValues](''TmkAct'', ''ImageTag'', ad.ActId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwTmkImageAct'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Tmk Cost Document Tags', 11, '[dbo].[fnGS_GetValues](''TmkCost'', ''ImageTag'', cost.CostTrackId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwTmkImageCostTracking'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'Gen Matter Document Tags', 31, '[dbo].[fnGS_GetValues](''Gm'', ''ImageTag'', gm.MatId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwGMMatterImage'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'GM Action Document Tags', 11, '[dbo].[fnGS_GetValues](''GmAct'', ''ImageTag'', ad.ActId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwGMMatterImageAct'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'GM Cost Document Tags', 11, '[dbo].[fnGS_GetValues](''GmCost'', ''ImageTag'', cost.CostTrackId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwGMMatterImageCostTracking'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'DMS Document Tags', 11, '[dbo].[fnGS_GetValues](''Dms'', ''ImageTag'', disc.DMSId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwDMSImage'

	INSERT INTO tblGSField (ScreenId, TableId, FieldName, FieldLabel, FieldLabelLong, EntryOrder, SQLFunction, SQLWhere, IsInResultLabel, IsAutoSearch, IsEnabled, IsDefaultCriteria, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT ScreenId, TableId, 'Tags', 'Document Tags', 'DMS Action Document Tags', 11, '[dbo].[fnGS_GetValues](''DmsAct'', ''ImageTag'', ad.ActId, '';'', '''')', '', 0, 1, 1, 0, 'tnguyen', 'tnguyen', getdate(), getdate()
	FROM tblGSTable WHERE TableName = 'vwDMSImageAct'
END
GO

/****** Object:  UserDefinedFunction [dbo].[fnGS_GetValues]    Script Date: 2/22/2024 1:40:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


---------------------------------------------------------------
-- 11/4/2020 - Return values for Global Search display
-- 6/1/2021 - adapted from fnGenSearchGetValues with changes
--				for new logic
---------------------------------------------------------------
ALTER      FUNCTION [dbo].[fnGS_GetValues]  (	
		@System nvarchar(25),	
		@Field nvarchar(25),
		@Id int, 
		@delim nvarchar(5) = '',
		@SearchVal nvarchar(max) = ''
	 )
RETURNS nvarchar(max) 
AS BEGIN
	DECLARE @retVal nvarchar(max) = ''
	DECLARE @containVal nvarchar(1000)
	Declare @searchPos int

	IF ISNULL(@System, '') = '' OR ISNULL(@Field, '') = '' Return @retVal

	IF @SearchVal > '' 
		SET @containVal = '"' + @SearchVal + '*"'

	IF @Field = 'ImageTitle' Begin
		IF @System = 'Inv' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='InvId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='AppId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'PatAct' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='P' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'PatCost' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='P' and  f.DataKey='CostTrackId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'Tmk'	Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='TmkId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'TmkAct' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='T' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'TmkCost' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='T' and  f.DataKey='CostTrackId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'Gm' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='MatId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'GmAct' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='G' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'GmCost' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='G' and  f.DataKey='CostTrackId' and f.DataKeyValue=@Id
			Order By DocName
		End

		ELSE IF @System = 'Dms' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='DMSId' and f.DataKeyValue=@Id
			Order By DocName
		End
		
		ELSE IF @System = 'DiscAct' Begin
			Select @retVal = @retVal + @delim + ' ' + DocName
			From tblDocDocument doc Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='D' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By DocName
		End
	END

	ELSE IF @Field = 'ImageTag' BEGIN
		IF @System = 'Inv' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='InvId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End
		Else IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='AppId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End
		Else IF @System = 'PatAct' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.SystemType = 'P' and f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End
		Else IF @System = 'PatCost' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.SystemType = 'P' and f.DataKey='CostTrackId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End
		ELSE IF @System = 'Tmk'	Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='TmkId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End

		ELSE IF @System = 'TmkAct' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='T' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End

		ELSE IF @System = 'TmkCost' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='T' and  f.DataKey='CostTrackId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End

		ELSE IF @System = 'Gm' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='MatId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End

		ELSE IF @System = 'GmAct' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='G' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End

		ELSE IF @System = 'GmCost' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='G' and  f.DataKey='CostTrackId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End

		ELSE IF @System = 'Dms' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where f.DataKey='DMSId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End
		
		ELSE IF @System = 'DmsAct' Begin
			Select @retVal = @retVal + @delim + ' ' + tag.Tag
			From tblDocDocumentTag tag
			Inner Join tblDocDocument doc on tag.DocId = doc.DocId
			Inner Join tblDocFolder f on f.FolderId=doc.FolderId
            Where  f.SystemType='D' and  f.DataKey='ActId' and f.DataKeyValue=@Id
			Order By tag.Tag
		End
	END

	ELSE IF @Field = 'Licensee' BEGIN
		IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + Licensee 
				From dbo.tblPatLicensee
				Where AppId = @Id	
				Order By Licensee
		End
		ELSE IF @System = 'Tmk' Begin
			Select @retVal = @retVal + @delim + ' ' + Licensee 
				From dbo.tblTmkLicensee
				Where TmkId = @Id	
				Order By Licensee
		End
	END

	ELSE IF @Field = 'Licensor' BEGIN
		IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + Licensor 
				From dbo.tblPatLicensee
				Where AppId = @Id	
				Order By Licensee
		End
		ELSE IF @System = 'Tmk' Begin
			Select @retVal = @retVal + @delim + ' ' + Licensor 
				From dbo.tblTmkLicensee
				Where TmkId = @Id	
				Order By Licensee
		End
	END

	ELSE IF @Field = 'AssignmentFrom' BEGIN
		IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + AssignmentFrom 
				From dbo.tblPatAssignmentHistory
				Where AppId = @Id	
				Order By AssignmentFrom
		End
		ELSE IF @System = 'Tmk' Begin
			Select @retVal = @retVal + @delim + ' ' + AssignmentFrom 
				From dbo.tblTmkAssignmentHistory
				Where TmkId = @Id	
				Order By AssignmentFrom
		End
	END

	ELSE IF @Field = 'AssignmentTo' BEGIN
		IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + AssignmentTo 
				From dbo.tblPatAssignmentHistory
				Where AppId = @Id	
				Order By AssignmentFrom
		End
		ELSE IF @System = 'Tmk' Begin
			Select @retVal = @retVal + @delim + ' ' + AssignmentTo 
				From dbo.tblTmkAssignmentHistory
				Where TmkId = @Id	
				Order By AssignmentFrom
		End
	END

	ELSE IF @Field = 'Product' BEGIN
		IF @System = 'App' Begin
			Select @retVal = @retVal + @delim + ' ' + ProductName 
				From dbo.tblPatProduct p Inner Join tblPrdProduct pm on pm.ProductId=p.ProductId
				Where AppId = @Id	
				Order By ProductName
		End
		ELSE IF @System = 'Tmk' Begin
			Select @retVal = @retVal + @delim + ' ' + ProductName 
				From dbo.tblTmkProduct p Inner Join tblPrdProduct pm on pm.ProductId=p.ProductId
				Where TmkId = @Id	
				Order By ProductName
		End
	END

	ELSE IF @Field = 'LicenseeRemarks' BEGIN
		IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(Remarks, CASE WHEN CHARINDEX(@SearchVal, Remarks)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatLicensee 
				WHERE AppId = @Id AND Remarks IS NOT NULL AND CONTAINS(Remarks, @containVal)
		End
		ELSE IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(Remarks, CASE WHEN CHARINDEX(@SearchVal, Remarks)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, Remarks)-50 END, 100+LEN(@SearchVal)) 
					+ '...'
				FROM dbo.tblTmkLicensee 
				WHERE TmkId = @Id AND Remarks IS NOT NULL AND CONTAINS(Remarks, @containVal)
		End
	END
	
	ELSE IF @Field = 'AssignmentRemarks' BEGIN
		IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(Remarks, CASE WHEN CHARINDEX(@SearchVal, Remarks)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatAssignmentHistory 
				WHERE AppId = @Id AND Remarks IS NOT NULL AND CONTAINS(Remarks, @containVal)
		End
		ELSE IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(Remarks, CASE WHEN CHARINDEX(@SearchVal, Remarks)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblTmkAssignmentHistory 
				WHERE TmkId = @Id AND Remarks IS NOT NULL AND CONTAINS(Remarks, @containVal)
		End
	END

	ELSE IF @Field = 'NonPatLiterature' BEGIN
		IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, NonPatLiteratureInfo) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(NonPatLiteratureInfo, CASE WHEN CHARINDEX(@SearchVal, NonPatLiteratureInfo)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, NonPatLiteratureInfo)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatAppNonPatLiterature 
				WHERE AppId = @Id AND NonPatLiteratureInfo IS NOT NULL
		End
	END

	ELSE IF @Field = 'IDSRemarks' BEGIN
		IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(Remarks, CASE WHEN CHARINDEX(@SearchVal, Remarks)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatIDSRelatedCases rc
				WHERE AppId = @Id AND Remarks IS NOT NULL AND CONTAINS(rc.Remarks, @containVal)
		End
	END

	ELSE IF @Field = 'Goods'
	BEGIN
		IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' + GD.Class + ' ' + GD.ClassType
				+ CASE WHEN CHARINDEX(@SearchVal, CL.Goods) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(CL.Goods, CASE WHEN CHARINDEX(@SearchVal, CL.Goods)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, CL.Goods)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblTmkTrademarkClass CL
				INNER JOIN dbo.tblTmkStandardGood GD WITH(NOLOCK) ON CL.ClassId = GD.ClassId
				WHERE CL.TmkId = @Id AND CL.Goods IS NOT NULL AND CONTAINS(CL.Goods, @containVal)
		End
	END

	ELSE IF @Field = 'DDRemarks' BEGIN
		IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, dd.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(dd.Remarks, CASE WHEN CHARINDEX(@SearchVal, dd.Remarks)-50 <= 0 THEN 0 ELSE CHARINDEX(@SearchVal, dd.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatDueDate dd 
				WHERE dd.ActId = @Id AND dd.Remarks IS NOT NULL AND CONTAINS(dd.Remarks, @containVal)
		End
		ELSE IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, dd.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(dd.Remarks, CASE WHEN CHARINDEX(@SearchVal, dd.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, dd.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblTmkDueDate dd 
				WHERE dd.ActId = @Id AND dd.Remarks IS NOT NULL AND CONTAINS(dd.Remarks, @containVal)
		End
		ELSE IF @System = 'Gm' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, dd.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(dd.Remarks, CASE WHEN CHARINDEX(@SearchVal, dd.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, dd.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblGMDueDate dd 
				WHERE dd.ActId = @Id AND dd.Remarks IS NOT NULL AND CONTAINS(dd.Remarks, @containVal)
		End
		Else IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, dd.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(dd.Remarks, CASE WHEN CHARINDEX(@SearchVal, dd.Remarks)-50 <= 0 THEN 0 ELSE CHARINDEX(@SearchVal, dd.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSDueDate dd 
				WHERE dd.ActId = @Id AND dd.Remarks IS NOT NULL AND CONTAINS(dd.Remarks, @containVal)
		End
	END

	ELSE IF @Field = 'ActRemarks' BEGIN
		IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ad.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(ad.Remarks, CASE WHEN CHARINDEX(@SearchVal, ad.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ad.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatActionDue ad 
				WHERE ad.ActId = @Id AND ad.Remarks IS NOT NULL --AND CONTAINS(ad.Remarks, @containVal)
		End
		ELSE IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ad.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(ad.Remarks, CASE WHEN CHARINDEX(@SearchVal, ad.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ad.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblTmkActionDue ad 
				WHERE ad.ActId = @Id AND ad.Remarks IS NOT NULL --AND CONTAINS(ad.Remarks, @containVal)
		End
		ELSE IF @System = 'Gm' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ad.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(ad.Remarks, CASE WHEN CHARINDEX(@SearchVal, ad.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ad.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblGMActionDue ad 
				WHERE ad.ActId = @Id AND ad.Remarks IS NOT NULL --AND CONTAINS(ad.Remarks, @containVal)
		End
		Else IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ad.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(ad.Remarks, CASE WHEN CHARINDEX(@SearchVal, ad.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ad.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSActionDue ad 
				WHERE ad.ActId = @Id AND ad.Remarks IS NOT NULL --AND CONTAINS(ad.Remarks, @containVal)
		End
	END

	ELSE IF @Field = 'Remarks' BEGIN
		IF @System = 'Inv' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, inv.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(inv.Remarks, CASE WHEN CHARINDEX(@SearchVal, inv.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, inv.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatInvention inv 
				WHERE inv.InvId = @Id AND inv.Remarks IS NOT NULL --AND CONTAINS(inv.Remarks, @containVal)
		End
		ELSE IF @System = 'App' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, app.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(app.Remarks, CASE WHEN CHARINDEX(@SearchVal, app.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, app.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatCountryApplication app 
				WHERE app.AppId = @Id AND app.Remarks IS NOT NULL --AND CONTAINS(app.Remarks, @containVal)
		End
		ELSE IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, tmk.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(tmk.Remarks, CASE WHEN CHARINDEX(@SearchVal, tmk.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, tmk.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblTmkTrademark tmk 
				WHERE tmk.TmkId = @Id AND tmk.Remarks IS NOT NULL --AND CONTAINS(tmk.Remarks, @containVal)
		End
		ELSE IF @System = 'Gm' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, gm.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(gm.Remarks, CASE WHEN CHARINDEX(@SearchVal, gm.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, gm.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblGMMatter gm 
				WHERE gm.MatId = @Id AND gm.Remarks IS NOT NULL --AND CONTAINS(gm.Remarks, @containVal)
		End
		ELSE IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, disc.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(disc.Remarks, CASE WHEN CHARINDEX(@SearchVal, disc.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, disc.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSDisclosure disc 
				WHERE disc.DMSId = @Id AND disc.Remarks IS NOT NULL --AND CONTAINS(disc.Remarks, @containVal)
		End
		--Auxiliary
		ELSE IF @System = 'Agt' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ag.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(ag.Remarks, CASE WHEN CHARINDEX(@SearchVal, ag.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ag.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblAgent ag 
				WHERE ag.AgentID = @Id AND ag.Remarks IS NOT NULL --AND CONTAINS(tmk.Remarks, @containVal)
		End
		ELSE IF @System = 'Cl' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, cl.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(cl.Remarks, CASE WHEN CHARINDEX(@SearchVal, cl.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, cl.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblClient cl 
				WHERE cl.ClientID = @Id AND cl.Remarks IS NOT NULL --AND CONTAINS(tmk.Remarks, @containVal)
		End
		ELSE IF @System = 'Ow' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ow.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(ow.Remarks, CASE WHEN CHARINDEX(@SearchVal, ow.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ow.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblOwner ow 
				WHERE ow.OwnerID = @Id AND ow.Remarks IS NOT NULL --AND CONTAINS(tmk.Remarks, @containVal)
		End
		ELSE IF @System = 'Invtr' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, invtr.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(invtr.Remarks, CASE WHEN CHARINDEX(@SearchVal, invtr.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, invtr.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatInventor invtr 
				WHERE invtr.InventorID = @Id AND invtr.Remarks IS NOT NULL --AND CONTAINS(tmk.Remarks, @containVal)
		End
		ELSE IF @System = 'Cp' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, cp.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(cp.Remarks, CASE WHEN CHARINDEX(@SearchVal, cp.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, cp.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblContactPerson cp 
				WHERE cp.ContactID = @Id AND cp.Remarks IS NOT NULL --AND CONTAINS(tmk.Remarks, @containVal)
		End
	END
	
	ELSE IF @Field = 'RemarksPlus' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, disc.RemarksPlus) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(disc.RemarksPlus, CASE WHEN CHARINDEX(@SearchVal, disc.RemarksPlus)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, disc.RemarksPlus)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSDisclosure disc 
				WHERE disc.DMSId = @Id AND disc.RemarksPlus IS NOT NULL --AND CONTAINS(disc.Remarks, @containVal)
		End
	END

	ELSE IF @Field = 'CostRemarks' BEGIN
		IF @System = 'App' BEGIN
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, cost.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(cost.Remarks, CASE WHEN CHARINDEX(@SearchVal, cost.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, cost.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatCostTracking cost 
				WHERE cost.CostTrackId = @Id AND cost.Remarks IS NOT NULL --AND CONTAINS(cost.Remarks, @containVal)
		END
		ELSE IF @System = 'Tmk' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, cost.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(cost.Remarks, CASE WHEN CHARINDEX(@SearchVal, cost.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, cost.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblTmkCostTracking cost 
				WHERE cost.CostTrackId = @Id AND cost.Remarks IS NOT NULL --AND CONTAINS(cost.Remarks, @containVal)
		End
		ELSE IF @System = 'Gm' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, cost.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(cost.Remarks, CASE WHEN CHARINDEX(@SearchVal, cost.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, cost.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblGMCostTracking cost 
				WHERE cost.CostTrackId = @Id AND cost.Remarks IS NOT NULL --AND CONTAINS(cost.Remarks, @containVal)
		End
	END

	ELSE IF @Field = 'Abstract' BEGIN
		IF @System = 'Inv' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, ab.Abstract) = 1 THEN '' ELSE '...' END 
				+ SUBSTRING(ab.Abstract, CASE WHEN CHARINDEX(@SearchVal, ab.Abstract)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ab.Abstract)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblPatAbstract ab
				WHERE ab.InvId = @Id AND ab.Abstract IS NOT NULL AND CONTAINS(ab.Abstract, @containVal)
		End
		--ELSE IF @System = 'Disc'
		--	SELECT @retVal = @retVal + @delim + ' ' 
		--		+ CASE WHEN CHARINDEX(@SearchVal, ab.Abstract) = 1 THEN '' ELSE '...' END 
		--		+ SUBSTRING(ab.Abstract, CASE WHEN CHARINDEX(@SearchVal, ab.Abstract)-50 < 1 THEN 1 ELSE CHARINDEX(@SearchVal, ab.Abstract)-50 END, 100+LEN(@SearchVal)) 
		--		+ '...'
		--		FROM dbo.tblDMSAbstract ab
		--		WHERE ab.DMSId = @Id AND ab.Abstract IS NOT NULL AND CONTAINS(ab.Abstract, @containVal)
		
	END

	ELSE IF @Field = 'Priority' BEGIN
		IF @System = 'Inv' Begin
			Select @retVal = @retVal + @delim + ' ' + AppNumber 
				From dbo.tblPatPriority
				Where InvId = @Id	
				Order By AppNumber
		End
	END

	ELSE IF @Field = 'Question' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, qest.Question) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(qest.Question, CASE WHEN CHARINDEX(@SearchVal, qest.Question)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, qest.Question)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo._gs_dms_question qest 
				WHERE qest.DMSId = @Id AND qest.Question IS NOT NULL
		End
	END

	ELSE IF @Field = 'Answer' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, qest.Answer) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(qest.Answer, CASE WHEN CHARINDEX(@SearchVal, qest.Answer)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, qest.Answer)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo._gs_dms_question qest 
				WHERE qest.DMSId = @Id AND qest.Answer IS NOT NULL
		End
	END
		
	ELSE IF @Field = 'ReviewRemarks' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, rev.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(rev.Remarks, CASE WHEN CHARINDEX(@SearchVal, rev.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, rev.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSReview rev 
				WHERE rev.DMSId = @Id AND rev.Remarks IS NOT NULL
		End
	END
	
	ELSE IF @Field = 'ValuationRemarks' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, val.Remarks) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(val.Remarks, CASE WHEN CHARINDEX(@SearchVal, val.Remarks)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, val.Remarks)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSValuation val 
				WHERE val.DMSId = @Id AND val.Remarks IS NOT NULL
		End
	END
	
	ELSE IF @Field = 'Discussion' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, dsc.DiscussionMsg) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(dsc.DiscussionMsg, CASE WHEN CHARINDEX(@SearchVal, dsc.DiscussionMsg)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, dsc.DiscussionMsg)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo.tblDMSDiscussion dsc
				WHERE dsc.DMSId = @Id AND dsc.DiscussionMsg IS NOT NULL
		End
	END
	
	ELSE IF @Field = 'DiscussionReply' BEGIN		
		IF @System = 'Disc' Begin
			SELECT @retVal = @retVal + @delim + ' ' 
				+ CASE WHEN CHARINDEX(@SearchVal, reply.ReplyMsg) < 52 THEN '' ELSE '...' END 
				+ SUBSTRING(reply.ReplyMsg, CASE WHEN CHARINDEX(@SearchVal, reply.ReplyMsg)-50  < 1 THEN 1 ELSE CHARINDEX(@SearchVal, reply.ReplyMsg)-50 END, 100+LEN(@SearchVal)) 
				+ '...'
				FROM dbo._gs_dms_discussionreply reply
				WHERE reply.DMSId = @Id AND reply.ReplyMsg IS NOT NULL
		End
	END

	If @retVal > '' Set @retVal = SUBSTRING (@retVal, len(@Delim)+2, len(@retVal)-len(@Delim))

	Return @retVal

END
GO


/****** Object:  View [dbo].[vwPatImageInv]    Script Date: 2/22/2024 2:56:30 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER        view [dbo].[vwPatImageInv]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	    ,doc.[IncludeInWorkflow]
		,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='P' and folder.DataKey='InvId'   




GO



/****** Object:  View [dbo].[vwPatImageApp]    Script Date: 2/22/2024 1:27:04 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER       view [dbo].[vwPatImageApp]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	    ,doc.[IncludeInWorkflow]
		,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='P' and folder.DataKey='AppId'   




GO



/****** Object:  View [dbo].[vwPatImageAct]    Script Date: 2/22/2024 2:57:05 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER      view [dbo].[vwPatImageAct]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	    ,doc.[IncludeInWorkflow]
		,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='P' and folder.DataKey='ActId'   


GO



/****** Object:  View [dbo].[vwPatImageCostTracking]    Script Date: 2/22/2024 2:57:31 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER   view [dbo].[vwPatImageCostTracking] as 
Select fdr.DataKeyValue as ParentId, doc.DocName as ImageTitle 
,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
From tblDocFile f inner Join tblDocDocument doc on f.FileId=doc.FileId 
Inner Join tblDocFolder fdr on fdr.FolderId=doc.FolderId Where fdr.SystemType='P' and fdr.DataKey='CostTrackId'
GO


/****** Object:  View [dbo].[vwTmkImage]    Script Date: 2/22/2024 2:58:10 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER        view [dbo].[vwTmkImage]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	        ,doc.[IncludeInWorkflow]
			,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='T' and folder.DataKey='TmkId'   


GO



/****** Object:  View [dbo].[vwTmkImageAct]    Script Date: 2/22/2024 2:58:32 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER      view [dbo].[vwTmkImageAct]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	   ,doc.[IncludeInWorkflow]
	   ,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='T' and folder.DataKey='ActId'   


GO



/****** Object:  View [dbo].[vwTmkImageCostTracking]    Script Date: 2/22/2024 2:58:57 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER   view [dbo].[vwTmkImageCostTracking] as 
Select fdr.DataKeyValue as ParentId, doc.DocName as ImageTitle 
,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
From tblDocFile f 
inner Join tblDocDocument doc on f.FileId=doc.FileId 
Inner Join tblDocFolder fdr on fdr.FolderId=doc.FolderId Where fdr.SystemType='T' and fdr.DataKey='CostTrackId'
GO


/****** Object:  View [dbo].[vwGMMatterImage]    Script Date: 2/22/2024 2:59:31 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER      view [dbo].[vwGMMatterImage]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	    ,doc.[IncludeInWorkflow]
		,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='G' and folder.DataKey='MatId'   


GO


/****** Object:  View [dbo].[vwGMMatterImageAct]    Script Date: 2/22/2024 2:59:47 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER      view [dbo].[vwGMMatterImageAct]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	      ,doc.[IncludeInWorkflow]
		  ,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='G' and folder.DataKey='ActId'   


GO

/****** Object:  View [dbo].[vwGMMatterImageCostTracking]    Script Date: 2/22/2024 3:00:01 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER   view [dbo].[vwGMMatterImageCostTracking] as 
Select fdr.DataKeyValue as ParentId, doc.DocName as ImageTitle
,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
From tblDocFile f 
inner Join tblDocDocument doc on f.FileId=doc.FileId 
Inner Join tblDocFolder fdr on fdr.FolderId=doc.FolderId Where fdr.SystemType='G' and fdr.DataKey='CostTrackId'
GO



/****** Object:  View [dbo].[vwDMSImage]    Script Date: 2/22/2024 3:00:25 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




ALTER     view [dbo].[vwDMSImage]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	  ,doc.[IncludeInWorkflow]
	  ,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='D' and folder.DataKey='DMSId'   
GO



/****** Object:  View [dbo].[vwDMSImageAct]    Script Date: 2/22/2024 3:00:40 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER      view [dbo].[vwDMSImageAct]
as 
    SELECT doc.[FileId]
	,doc.[DocId]
       ,folder.[DataKeyValue] as ParentId
      ,doc.[DocName]
      ,f.[DocFileName]
      ,f.[ThumbFileName]
     ,doc.[IsPrintOnReport]
      ,doc.[DocTypeId]
	  ,doc.[DocUrl]
      ,doc.[DateCreated] as ImageDate
      ,doc.[Remarks]
      ,doc.[IsDefault]
      ,doc.[IsPrivate]
      ,f.[UserFileName]
 	  , folder.ScreenCode
      ,doc.[CreatedBy]
      ,doc.[UpdatedBy]
      ,doc.[DateCreated]
      ,doc.[LastUpdate]
	  ,doc.[IncludeInWorkflow]
	  ,[Tags] = STUFF((SELECT ( ', ' + t.Tag)
                           FROM dbo.tblDocDocumentTag [t] WITH (NOLOCK)                           
                           WHERE t.DocId = doc.DocId
                           ORDER BY [t].Tag
                           FOR XML PATH( '' )), 1, 2, '')
   From dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
  Where folder.SystemType='D' and folder.DataKey='ActId'   
GO
/* ty 20240222 end */

/* ronald 02232024*/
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
       Where not exists(Select 1 from tblPatProduct prd where prd.Appid=tmp.AppId) --somewhere, product was auto added
   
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
/* ronald 02232024 end */

/* yi 20232024 */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action - to CLIENT

CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_agent]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_agent f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_agent_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_agent_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_client]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_client_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_inventor]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_inventor f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_inventor_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_inventor_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_owner]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_owner f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_owner_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_owner_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToClient_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, --clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						dbo._filter_ctryapp_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
						 dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action -  to INVENTOR

CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_agent]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_agent f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_agent_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_agent_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_client]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_client_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_inventor]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_inventor f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_inventor_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_inventor_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_owner]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_owner f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_owner_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_owner_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToInventor_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS Inventor, recipient.EntityName AS InventorName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatInventorApp AS invtr ON ca.AppId = invtr.AppId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_agent]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_agent]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_agent f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_agent_RO]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_agent_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_agent_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_client]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_client]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_client_RO]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_client_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
						 dbo._filter_inv_client_RO f On inv.InvId = f.InvId INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_inventor]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_inventor]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_inventor f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_inventor_RO]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_inventor_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_inventor_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_owner]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_owner]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_owner f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_owner_RO]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_owner_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_owner_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/****** Object:  View [dbo].[_let_pat_CostTrack_ToOwner_RO]    Script Date: 2/23/2024 12:02:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[_let_pat_CostTrack_ToOwner_RO]
As
SELECT        cost.CostTrackId,  cost.AppId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, 
                         DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, 
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
						 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 						 
						 inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, 
                         inv.ClientRef, ca.AppClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') AS AppOwners, ca.AgentRef, ca.AppNumber, ca.FilDate, 
                         dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, 
                         dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, 
                         ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT)
                          AS PCTDate_Formatted, ca.ParentAppNumber, ca.ConfirmationNumber, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
                         atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, 
						 cost.CreatedBy, cost.DateCreated, cost.UpdatedBy, cost.LastUpdate, 
						 dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatCountryApplication AS ca WITH (NoLock) ON inv.InvId = ca.InvId INNER JOIN
						 dbo._filter_ctryapp_RO f On ca.AppId = f.AppId INNER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ca.Country = ctry.Country INNER JOIN
                         dbo.tblPatCostTracking AS cost WITH (NOLOCK) ON ca.AppId = cost.AppId INNER JOIN
                         dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblPatApplicationStatus AS stat WITH (NOLOCK) ON ca.ApplicationStatus = stat.ApplicationStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
						 dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblPatOwnerApp AS ow ON ca.AppId = ow.AppID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_ctryapp AS defImg ON ca.AppId = defImg.ParentId
GO
/* yi 20232024 end */

/* jay 02/23/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-02-23'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 02/23/2024 end */