/* ronald 01082024*/
If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='SharePointInvalidCharacters'))
  BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('General', 'SharePointInvalidCharacters', '*:<>?/\|', 'Characters that are invalid in SharePoint folder or file name')
  END
  GO
/* ronald 01082024 end*/

/* jay 01/08/2024 begin */
UPDATE tblCPiWidgets
SET [ExportViewModel]='AmsInstructionsToCpiExportViewModel'
WHERE [ViewName]='_AmsInstructionsNotSendToCPi'
/* jay 01/08/2024 end */

/* Yi 20240108 */
UPDATE tblPubOptions
SET OptionValue = 'yes'
WHERE OptionSubKey IN ('IsInventionProductOn', 'IsInventionActionOn', 'IsInventionCostTrackingOn')
GO

UPDATE tblCPiMenuItems
SET IsEnabled = 1
WHERE Title IN ('Invention Cost Tracking', 'Invention Action Due')
GO
/* Yi 20240108 end */

/* jay 01/09/2024 begin */
 --Update StatusUpdate menu item policy
 --from CanAccessPatentIntegrated to FullModifyPatent
 --to hide menu from readonly users
UPDATE tblCPiMenuPages
SET [Policy]='FullModifyPatent'
WHERE [Controller]='StatusUpdate'

UPDATE tblCPiMenuItems
SET [Policy]='FullModifyPatent'
FROM tblCPiMenuItems i INNER JOIN
tblCPiMenuPages p ON i.PageId = p.Id
WHERE p.[Controller]='StatusUpdate'
GO

--Update Portfolio Onboarding menu page policy
UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM tblCPiMenuItems i INNER JOIN
tblCPiMenuPages p ON i.PageId = p.Id
WHERE p.[Controller]='DataImport'
GO

--Delete irrelevant Quick Email Data Source menu items
--in General Matter Documents menu
DELETE i
FROM tblCPiMenuItems i INNER JOIN
tblCPiMenuPages p ON i.PageId = p.Id INNER JOIN
tblCPiMenuItems parent ON i.[ParentId] = parent.Id
WHERE p.[Controller]='QuickEmailDataSourceSetup'
AND p.[Action] <> 'GeneralMatter'
AND parent.[ParentId] = 'GeneralMatter'
GO
/* jay 01/09/2024 end */

/* ronald 01102024*/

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
			Select @ToFields = concat(@ToFields, ',[', f.FieldName,']') from tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName <> 'OwnerID' And UserName=@CreatedBy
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
/* ronald 01102024 end*/

/* jay 01/10/2024 begin */
UPDATE tblCPiDefaultPages
SET [Policy]='SystemUser'
WHERE [Controller]='Dashboard'
GO
/* jay 01/10/2024 end */

/* Ethan 20240111 begin */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                           PROCEDURE [dbo].[procWebPatCountryApplicationPrintScreen]
	(	 
		@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @PrintInventors bit = 1
		, @PrintAssignments bit = 1
		, @PrintPriorities bit = 1
		, @PrintGenDocs bit = 1
		, @PrintCosts bit = 1
		, @PrintDesCountries bit = 1
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @PrintActions bit = 1
		, @PrintActionsAll bit = 0
		, @PrintDueDateRemarks bit=0
		, @PrintRelatedMatter bit = 1
		, @PrintRelatedTrademark bit = 1
		, @PrintProducts bit = 0
		, @PrintSubjectMatters bit = 0
		, @PrintRelatedCases bit = 0
		, @PrintIDS bit = 0
		, @PrintLicensee bit = 0
		, @PrintTerminalDisclamer bit = 0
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

	--Begin
	--	Set @ExportControl = Case When Exists(
	--	SELECT 1 FROM
	--	(SELECT id, name, value FROM dbo.fnSplitJson2(
	--	(SELECT [Settings] = ISNULL(REPLACE([Settings],'-','_'),'')
	--	FROM [tblCPiUserSettings] [t1] 
	--	INNER JOIN [tblCPiSettings] [t2] on t1.SettingId=t2.Id
	--	WHERE ([t2].[Name] = N'UserAccountSettings') AND [t1].UserId = @UserID) ,NULL)) AS setting where name='RestrictExportControl' and value = 'true')
	--	Then 1 Else 0 End
	--End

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

	DECLARE @t TABLE ([AppId] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([AppId])
	SELECT DISTINCT [ca].[AppId]
	FROM [tblPatCountryApplication] [ca] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ca].[AppId] = [t].[Id] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY CA_CaseNumber, CA_CountryName, CA_SubCase) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY CA_CaseNumber, CA_CountryName, CA_SubCase ORDER BY 
				MainTable.CA_CaseNumber, MainTable.CA_CountryName, MainTable.CA_SubCase
				, TD_AppID desc, Pri_AppID desc, Act_AppID desc, Cost_AppID desc, [Rel_AppID] desc, Rt_AppId desc, RelMat_AppID desc, Lic_AppID desc, Ass_AppID desc, IDS_AppID desc, Npl_AppID desc, Gen_AppID desc, Cf_AppId desc, Img_LinkId desc, Map_AppId  desc
				, TD_OrderOfEntry, Pri_OrderOfEntry, Act_OrderOfEntry, Cost_OrderOfEntry, Rel_OrderOfEntry, Rt_OrderOfEntry, RelMat_OrderOfEntry, Lic_OrderOfEntry, Ass_OrderOfEntry, IDS_OrderOfEntry, Npl_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Img_OrderOfEntry, Map_Country) AS DATA_OrderOfEntry, *
	FROM
	(-- 0 CountryApplication
	SELECT DISTINCT [ca].[InvId] AS CA_InvID, [ca].[AppId] AS CA_AppID, [ca].[CaseNumber] AS CA_CaseNumber, [ca].[Country] AS CA_Country, [c].[CountryName] AS CA_CountryName, [ca].[SubCase] AS CA_SubCase
		, [ca].[OldCaseNumber] AS CA_OldCaseNumber, [ca].[CaseType] AS CA_CaseType
		, [ca].[ApplicationStatus] AS CA_ApplicationStatus, [ca].[ApplicationStatusDate] AS CA_ApplicationStatusDate
		, [ca].[AppNumber] AS CA_AppNumber, [ca].[FilDate] AS CA_FilDate
		, [ca].[PubNumber] AS CA_PubNumber, [ca].[PubDate] AS CA_PubDate
		, [ca].[PatNumber] AS CA_PatNumber, [ca].[IssDate] AS CA_IssDate
		, [ca].[ExpDate] AS CA_ExpDate, [ca].[TaxStartDate] AS CA_TaxStartDate
		, [ca].[ParentAppNumber] AS CA_ParentAppNumber, [ca].[ParentFilDate] AS CA_ParentFilDate
		, [ca].[ParentPatNumber] AS CA_ParentPatNumber, [ca].[ParentIssDate] AS CA_ParentIssDate
		, [ca].[PctNumber] AS CA_PCTNumber, [ca].[PctDate] AS CA_PCTDate
		, [a].[Agent] AS CA_Agent, [a].[AgentName] AS CA_AgentName, [ca].[AgentRef] AS CA_AgentRef
		, [CA_OwnerNames] = 
						   STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
                           WHERE [oa].[AppID] = [ca].[AppID]
                           ORDER BY [oa].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
		, [ca].[AppClientRef] AS CA_AppClientRef
		, [ca].[AppTitle] AS CA_AppTitle
		, [ca].[ParentAppId] AS CA_ParentAppID
		, CASE	WHEN @PrintRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],'')) 
		  END AS [CA_Remarks]				
		, [ca].[ConfirmationNumber] AS CA_ConfirmationNumber, [ca].[PatentTermAdj] AS CA_PatentTermAdj, [ca].[TaxSchedule] AS CA_TaxSchedule, [ca].Claim AS CA_Claim
		, [taxA].Agent AS CA_TaxAgent, [taxA].AgentName AS CA_TaxAgentName, [lrA].Agent AS CA_LegalRepresentative, [lrA].AgentName AS CA_LegalRepresentativeName
		, [ca].PatNationalNumber AS CA_NationalNumber
		, [ca].[CreatedBy] AS CA_CreatedBy, [ca].[DateCreated] AS CA_DateCreated, [ca].[UpdatedBy] AS CA_UpdatedBy, [ca].[LastUpdate] AS CA_LastUpdate
		, [cli].[Client] AS CA_Client, [cli].[Clientname] AS CA_ClientName
		, [i].[FamilyNumber] AS CA_FamilyNumber, [i].[ClientRef] AS CA_ClientRef
		, [ct].[LockPatRecord] AS CA_LockPatRecord
		, [as].[ActiveSwitch] AS CA_ActiveSwitch
		, [cl].[LabelTaxSched] AS [CA_LabelTaxSched]
		, ca.RespOffice AS CA_RespOffice
		, ca.ExportControl AS CA_ExportControl
		, [xa].[isLimitedUser] AS CA_IsLimitedUser
		, [a1].Attorney AS CA_Attorney1,[a2].Attorney AS CA_Attorney2,[a3].Attorney AS CA_Attorney3,[a4].Attorney AS CA_Attorney4,[a5].Attorney AS CA_Attorney5
		, [CA_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, [ca].BillingNumber AS CA_BillingNumber,[ca].Storage AS CA_Storage
		,[ca].TerminalDisclaimer AS CA_TerminalDisclaimer
		--, CA_TerminalDisclaimerNumber = [disclaimer].CaseNumber+'/'+[disclaimer].Country+
		--Case When [disclaimer].SubCase=null Or [disclaimer].SubCase='' Then '' Else '/'+[disclaimer].SubCase End
		--+ '/' + [disclaimer].CaseType
		--, [disclaimer].PatNumber AS CA_DisclaimerPatentNumber
		, CA_PatentScore = ca.PatentScore
		, ca.TrackOne AS CA_TrackOne
		, ca.OtherReferenceNumber AS CA_OtherReferenceNumber 
		, ca.[UnitaryEffectRegDate] AS CA_UnitaryEffectRegDate
        , ca.[UnitaryEffectReqDate] AS CA_UnitaryEffectReqDate
        , ca.[UPCStatus] AS CA_UPCStatus
        , ca.[UPCStatusDate] AS CA_UPCStatusDate
		, CA_ShowUnitaryEffectFields = dbo.fnPatShowUnitaryPatentFields(1, ca.Country, ca.CaseType)
		, CA_ShowUPCStatusFields = dbo. fnPatShowUnitaryPatentFields(2, ca.Country, ca.CaseType)
		, [CA_AppInventors] = CASE WHEN @PrintInventors <> 0 THEN
						   STUFF((SELECT ( '; ' + [ir].[Inventor] )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[AppId] = [ca].[AppId]
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
                          ELSE '' END
		, [CA_Products] = CASE WHEN @PrintProducts <> 0 THEN
								LEFT(STUFF((SELECT ( '; ' + [pp].[ProductName] )
								FROM [tblPatProduct] [p] WITH (NOLOCK)
								INNER JOIN tblPrdProduct pp WITH (NOLOCK) ON p.ProductId = pp.ProductId
								WHERE [p].[AppId] = [ca].[AppId]
        						ORDER BY [p].[OrderOfEntry]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_SubjectMatters] = CASE WHEN @PrintSubjectMatters <> 0 THEN
								LEFT(STUFF((SELECT ( '; ' + [sm].[SubjectMatter] )
								FROM [tblPatSubjectMatter] [sm] WITH (NOLOCK)
								WHERE [sm].[AppId] = [ca].[AppId]
        						ORDER BY [sm].[SubjectMatter]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_DesignatedCountries] = CASE WHEN @PrintDesCountries <> 0 THEN 
							LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
									FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
									WHERE [d].[AppId] = [ca].[AppId]
									ORDER BY [d].[DesCountry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_DefaultImage] = CASE When exists(SELECT [fd].DataKeyValue FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='AppId' AND fd.DataKeyValue=ca.AppId AND [doc].IsDefault=1) THEN 
		(SELECT TOP 1 [fl].DocFileName FROM tblDocDocument [doc] WITH (NOLOCK) INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON doc.FolderId=fd.FolderId INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId WHERE fd.SystemType='P' AND [fd].DataKey='AppId' AND fd.DataKeyValue=ca.AppId AND [doc].IsDefault=1) Else null END
		, [CA_Priorities] = CASE WHEN @PrintPriorities <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([pri].[Pri_CountryName],'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_AppNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(pri.Pri_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT DISTINCT TOP 100 PERCENT [ca].[AppId] AS Pri_AppID, [i].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, [i].[CaseType] AS Pri_CaseType, [i].[AppNumber] AS Pri_AppNumber, [i].[FilDate] AS Pri_FilDate
								FROM @t [t] 
								INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatPriority] [i] WITH (NOLOCK) ON [i].[InvId] = [ca].[InvId]
								LEFT OUTER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [i].[Country] = [c].[Country]
								) AS pri 
								WHERE [pri].[Pri_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_RelatedCases] = CASE WHEN @PrintRelatedCases <> 0 AND @ElementOutput=1 THEN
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
								SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [t].[AppId] AS [Rel_AppID]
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
		, [CA_Actions] = CASE WHEN @PrintActions <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([act].[Act_ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(act.Act_DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(act.Act_DueDateAttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(act.Act_DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([act].[Act_Remarks],'') END
								)
								FROM ( 
								SELECT     TOP 100 PERCENT [a].[ActId] AS Act_ActID, [a].[AppId] AS Act_AppID, [a].[CaseNumber] AS Act_CaseNumber, [a].[Country] AS Act_Country, [a].[SubCase] AS Act_SubCase
								, [a].[ActionType] AS Act_ActionType, [a].[BaseDate] AS Act_BaseDate, [d].[DueDate] AS Act_DueDate
								, [d].[ActionDue] AS Act_ActionDue, [d].[Indicator] AS Act_Indicator, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName
								, [d].[DateTaken] AS Act_DateTaken, [a].[ResponseDate] AS Act_ResponseDate
								, [att].[Attorney] AS Act_Responsible, [d].[Remarks] AS Act_Remarks, [d].[DDId] AS Act_DDID, [d].[LastUpdate] AS Act_LastUpdate
								FROM  @t [t]
								INNER JOIN [dbo].[tblPatActionDue] [a] WITH (NOLOCK) ON [a].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatDueDate] [d] WITH (NOLOCK) ON [a].[ActId] = [d].[ActId]
								LEFT JOIN [tblAttorney] [att] WITH (NOLOCK) ON [a].ResponsibleID=[att].AttorneyID
								left join tblAttorney atty WITH (NOLOCK) on d.AttorneyID=atty.AttorneyID
								WHERE ((@PrintActions <> 0 AND [d].[DateTaken] IS NULL) OR @PrintActionsAll <> 0)
								ORDER BY [d].[DueDate], [d].[ActionDue]
								) AS act 
								WHERE [act].[Act_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_TerminalDisclamer] = CASE WHEN @PrintTerminalDisclamer <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([td].[TD_CaseNumber],'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_Country,'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL([td].TD_PatNumber,'')
								+ @FieldDelimiter+' '+ISNULL(FORMAT([td].TD_ExpDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT     TOP 100 PERCENT [t].[AppId] AS TD_AppID, [td].[TerminalDisclaimerAppId] AS TD_TerminalDisclaimerAppId
								, [tca].[CaseNumber] AS TD_CaseNumber, [tca].[Country] AS TD_Country, [tca].[SubCase] AS TD_SubCase
								, [tca].[CaseType] AS TD_CaseType, [tca].[PatNumber] AS TD_PatNumber, [tca].[ExpDate] AS TD_ExpDate
								, ROW_NUMBER() OVER(PARTITION BY [t].[AppId] ORDER BY [tca].[CaseNumber], [tca].[Country], [tca].[SubCase]) AS TD_OrderOfEntry
								FROM  @t [t]
								INNER JOIN [dbo].[tblPatTerminalDisclaimer] [td] WITH (NOLOCK) ON [td].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatCountryApplication] [tca] WITH (NOLOCK) ON [td].[TerminalDisclaimerAppId] = [tca].[AppId]
								) AS td 
								WHERE [td].[TD_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Assignments] = CASE WHEN @PrintAssignments <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ass].[Ass_AssignmentFrom],'') 
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_AssignmentTo,'')
								+ ISNULL(FORMAT(ass.Ass_AssignmentDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_AssignmentStatus,'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_Reel,'')
								+@FieldDelimiter+' '+ ISNULL(ass.Ass_Frame,'')
								)
								FROM ( 
								SELECT TOP 100 PERCENT [h].[AppId] AS Ass_AppID
								, [h].[AssignmentFrom]  AS Ass_AssignmentFrom, [h].[AssignmentTo] AS Ass_AssignmentTo, [h].[AssignmentDate] AS Ass_AssignmentDate
								, [h].[Reel]  AS Ass_Reel, [h].[Frame] AS Ass_Frame, [h].[AssignmentStatus] AS Ass_AssignmentStatus
								FROM @t [t]
								INNER JOIN [dbo].[tblPatAssignmentHistory] [h] WITH (NOLOCK) ON [h].[AppId] = [t].[AppId]
								WHERE (@PrintAssignments <> 0) 
									ORDER BY [h].[AssignmentDate], [h].[AssignmentFrom], [h].[AssignmentTo]
								) AS ass 
								WHERE [ass].[Ass_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_CostTrackings] = CASE WHEN @PrintCosts <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ct].[Cost_CostType],'')
								+@FieldDelimiter+' '+ ISNULL([ct].[Cost_InvoiceNumber],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT([ct].[Cost_InvoiceDate],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_PayDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ct.Cost_NetCost,@SettingCurrencyFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT [ct].[AppId] As Cost_AppID, [ct].[CostTrackID] As Cost_CostTractID, [ct].[CostType] As Cost_CostType, [ct].[PayDate] As Cost_PayDate
								, [ct].InvoiceNumber AS Cost_InvoiceNumber
								, [ct].[InvoiceDate] As Cost_InvoiceDate, ([ct].[InvoiceAmount] * [ct].[ExchangeRate]) AS [Cost_NetCost]
								FROM @t [t]
								INNER JOIN [dbo].[tblPatCostTracking] [ct] WITH (NOLOCK) ON [ct].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ct].[AppId] = [ca].[AppId]
								cross apply ( values(
								cast(case when @IsLimitedUserP=1 Then 1
										when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
								) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
								WHERE (@PrintCosts <> 0) and ([xa].[isLimitedUser] = 0) 
								) AS ct
								WHERE ct.[Cost_AppID] = [ca].[AppId]
        						Order by ct.Cost_PayDate, ct.Cost_CostType
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> 0 AND @ElementOutput=1 THEN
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
								FROM @t [t] 
								INNER JOIN [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK) ON [mp].[AppId] = [t].[AppId]
								INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
								ORDER BY [m].[CaseNumber], [m].[SubCase]
								) AS rm 
								WHERE [rm].[RelMat_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_RelatedTrademarks] = CASE WHEN @PrintRelatedTrademark <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(rt.Rt_CaseNumber,'') 
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_Country,'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_TrademarkName,'')
								)
								FROM ( 
								Select [t].AppId AS Rt_AppId, [tmk].CaseNumber AS Rt_CaseNumber, [tmk].Country AS Rt_Country, [tmk].SubCase AS Rt_SubCase
								, [tmk].CaseType AS Rt_CaseType, [tmk].TrademarkName AS Rt_TrademarkName
								from @t [t]
								Inner join dbo.tblPatRelatedTrademark [rt] WITH (NOLOCK) ON [rt].[AppId] = [t].[AppId]
								Inner join dbo.tblTmkTrademark [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
								) AS rt 
								WHERE rt.Rt_AppId = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_IDS] = CASE WHEN @PrintIDS <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([ids].IDS_ReferenceType,'') 
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_RelatedCaseNumber,'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_Country,'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_SubCase,'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_RelatedPubNumber,'')
								+ ISNULL(FORMAT([ids].IDS_RelatedPubDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL([ids].IDS_RelatedPatNumber,'')
								+ ISNULL(FORMAT([ids].IDS_RelatedIssDate,@SettingDateFormat,@SettingLanguageCode),'')
								+ ISNULL(FORMAT([ids].IDS_RelatedFilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+ ISNULL(FORMAT([ids].IDS_ReferenceDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								select vwRel.RelatedCasesId AS IDS_RelatedCasesID, vwRel.AppIDConnect As IDS_AppID, Ca.CaseNumber AS IDS_CaseNumber, CA.Country AS IDS_Country, CA.SubCase AS IDS_SubCase, vwRel.RelatedAppID AS IDS_RelatedAppID, 
								vwRel.ActiveSwitch AS IDS_ActiveSwitch,
								vwRel.MatchTypeUsed AS IDS_MatchTypeUsed,
								vwRel.RelatedCaseNumber AS IDS_RelatedCaseNumber, vwRel.RelatedCountry AS IDS_RelatedCountries, vwRel.RelCaseType AS IDS_RelatedCaseType, vwRel.RelatedSubCase AS IDS_RelatedSubCases , 
								vwRel.RelatedAppNumber AS IDS_RelatedAppNumber, vwRel.RelatedFilDate AS IDS_RelatedFilDate, vwRel.RelatedPubNumber AS IDS_RelatedPubNumber, vwRel.RelatedPubDate AS IDS_RelatedPubDate, 
								vwRel.RelatedPatNumber AS IDS_RelatedPatNumber, vwRel.RelatedIssDate AS IDS_RelatedIssDate, 
								vwRel.ReferenceSrc AS IDS_ReferenceSrc, vwRel.ReferenceDate AS IDS_ReferenceDate, vwRel.ReliedUpon AS IDS_ReliedUpon, 
								vwRel.RelatedFirstNamedInventor AS IDS_RelatedFirstNamedInventor, ISNULL(vwRel.Remarks,'') AS IDS_Remarks, 
								vwRel.RelatedDateFiled AS IDS_RelatedDateFiled, vwRel.DocURL AS IDS_DocURL, vwRel.DocTitle AS IDS_DocTitle, 
								vwRel.CreatedBy AS IDS_CreateBy, vwRel.UpdatedBy AS IDS_UpdatedBy, vwRel.DateCreated AS IDS_DateCreated, vwRel.LastUpdate AS IDS_LastUpdate, vwRel.tStamp AS IDS_tStamp,
								CA.CaseType AS IDS_CaseType, CA.ApplicationStatus AS IDS_ApplicationStatus, CA.RespOffice AS IDS_RespOffice, 
								vwRel.RelatedCountry + '-' + IsNull(vwRel.RelatedSubCase, '') AS IDS_CountrySub , CA.InvID AS IDS_InvID, Null AS IDS_ForeignDate	   
								, 0 As IDS_CopyToFamily ----------------------------------14:54
								, CASE MatchTypeUsed
								WHEN 'Cited' THEN 'Reference Cited'			--'lblReferenceCited'
								WHEN 'By' THEN 'Referenced By'				--'lblReferencedBy'
								ELSE 'Related To'						--'lblRelatedTo'
								END AS [IDS_ReferenceType]
								from   @t [t]
								INNER JOIN dbo.tblPatCountryApplication AS CA WITH (NOLOCK) ON [CA].[AppId] = [t].[AppId]
								INNER JOIN dbo.vwPatIDSRelatedCasesUnion AS vwRel WITH (NOLOCK) ON vwRel.AppIDConnect = CA.AppId 
								) AS ids 
								WHERE [ids].[IDS_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_NonPatLiteratureInfo] = CASE WHEN @PrintIDS <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(npl.Npl_NonPatLiteratureInfo,'') 
								+ ISNULL(FORMAT(npl.Npl_RelatedDateFiled,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								select t1.AppId AS Npl_AppID, NonPatLiteratureID AS Npl_NonPatLiteratureID, NonPatLiteratureInfo AS Npl_NonPatLiteratureInfo, DocFilePath AS Npl_DocFilePath, 
								RelatedDateFiled AS Npl_RelatedDateFiled, ReferenceSrc AS Npl_ReferenceSrc, ReferenceDate AS Npl_ReferenceDate, ActiveSwitch AS Npl_ActiveSwitch, 
								Cast(t1.tStamp as Money)  AS Npl_tStamp, fl.FileID AS Npl_FileName
								from @t [t]
								INNER JOIN tblPatAppNonPatLiterature t1 WITH (NOLOCK) ON [t1].[AppId] = [t].[AppId]
								LEFT OUTER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
								LEFT OUTER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								LEFT OUTER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								) AS npl 
								WHERE npl.[Npl_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select logDtl.DataKeyValue As Gen_AppID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[AppId] 
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'AppId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'P')
								Union
								Select logMain.DataKeyValue As Gen_AppID, 'Quick Email'  As Gen_DocType, logMain.TemplateName  As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[AppId] And (logMain.DataKey = 'AppId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'P')
								Union
								Select [t].AppId As Gen_AppID, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].AppId And (logMain.DataKey = 'AppId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'P') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE gd.Gen_AppID = [ca].[AppId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Licenses] = CASE WHEN @PrintLicensee <> 0 AND @ElementOutput=1 THEN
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
								from @t [t]
								inner join [dbo].[tblPatLicensee] [l] WITH (NOLOCK) ON [l].[AppId] = [t].[AppId]
								) AS lic 
								WHERE lic.Lic_AppID = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[AppId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ca.[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_CustomFieldsLabel] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([ColumnLabel],''))
								FROM [dbo].[tblSysCustomFieldSetting] [i] WITH (NOLOCK) 
								WHERE TableName = 'tblPatCountryApplication' AND [Visible] = 1
								Order by OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [CA_CustomFields] = CASE WHEN @PrintCustomFields <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + 
								CASE WHEN Cf_DataType = 'String' THEN 
								ISNULL([cfs].[Cf_ColumnValue],'')
									WHEN Cf_DataType = 'Date' THEN ISNULL(FORMAT(convert(datetime2, [cfs].[Cf_ColumnValue]),@SettingDateFormat,@SettingLanguageCode),'')
									WHEN Cf_DataType = 'Boolean' THEN IIF(ISNULL(convert(bit ,[cfs].[Cf_ColumnValue]),'') <> 0, 'Yes','No')
									END
								)
								FROM ( 
								SELECT unpvt.AppId AS Cf_AppId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
								, ROW_NUMBER() OVER(PARTITION BY [unpvt].[AppId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
								[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
								INNER JOIN
								(SELECT AppId, [ColumnName], [ColumnValue]  
								FROM   
								(SELECT AppId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
								, convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
								,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8,convert(varchar(max), CustomField9) as CustomField9,convert(varchar(max), CustomField10) as CustomField10,convert(varchar(max), CustomField11) as CustomField11,convert(varchar(max), CustomField12) as CustomField12
								FROM [tblPatCountryApplication] WITH (NOLOCK) WHERE AppId in (SELECT AppId FROM @t)) p  
								UNPIVOT  
								([ColumnValue] FOR [ColumnName] IN   
								(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6
								, CustomField7, CustomField8, CustomField9,  CustomField10, CustomField11, CustomField12)  
								)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatCountryApplication' AND Visible = 1 AND @PrintCustomFields = 1
								) AS cfs
								WHERE cfs.[Cf_AppId] = [ca].[AppId]
								Order by cfs.Cf_OrderOfEntry
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [vwPatCountryApplicationWithScore] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
	INNER JOIN  [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	INNER JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
	INNER JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	--LEFT JOIN [tblPatCountryApplication] [disclaimer] WITH (NOLOCK) ON [ca].[TerminalDisclaimerAppId] = [disclaimer].[AppId]
	LEFT JOIN [tblPatCaseType] [ct] WITH (NOLOCK) ON [ca].[CaseType] = [ct].[CaseType]
	LEFT JOIN [tblPatCountryLaw] [cl] WITH (NOLOCK) ON [ca].[CaseType] = [cl].[CaseType] AND [ca].[Country] = [cl].[Country]
	LEFT JOIN [tblClient] [cli] WITH (NOLOCK) ON [i].[ClientID] = [cli].[ClientID]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ca].[AgentID] = [a].[AgentID]
	LEFT JOIN [tblAgent] [taxA] WITH (NOLOCK) ON [ca].[TaxAgentID] = [taxA].[AgentID]
	LEFT JOIN [tblAgent] [lrA] WITH (NOLOCK) ON [ca].[LegalRepresentativeID] = [lrA].[AgentID]
	LEFT JOIN [tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)
		) AS MainTable

	LEFT JOIN
	(select DATA_AppID = CASE WHEN [Rel_AppID] IS NOT null THEN [Rel_AppID]
								WHEN Act_AppID IS NOT null THEN Act_AppID
								WHEN TD_AppID IS NOT null THEN TD_AppID
								WHEN Ass_AppID IS NOT null THEN Ass_AppID
								WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
								WHEN Pri_AppID IS NOT null THEN Pri_AppID
								WHEN Gen_AppID IS NOT null THEN Gen_AppID
								WHEN Cost_AppID IS NOT null THEN Cost_AppID
								WHEN RelMat_AppID IS NOT null THEN RelMat_AppID
								WHEN IDS_AppID IS NOT null THEN IDS_AppID
								WHEN Npl_AppID IS NOT null THEN Npl_AppID
								WHEN Lic_AppID IS NOT null THEN Lic_AppID
								WHEN Rt_AppId IS NOT null THEN Rt_AppId
								WHEN Map_AppId IS NOT null THEN Map_AppId
								WHEN Cf_AppId IS NOT null THEN Cf_AppId
					 END
	, * from
	(--2 RelatedCases
	SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [t].[AppId] AS [Rel_AppID]
		, [r].[RelatedCaseNumber] AS [Rel_CaseNumber]
		, [RelatedCountry] AS [Rel_Country]
		, [r].[RelatedSubCase] AS [Rel_SubCase]
		, [r].[RelatedCaseType] AS [Rel_CaseType]
		, [r].[RelatedStatus] AS [Rel_ApplicationStatus]
		, [r].[RelatedPatNumber] AS [Rel_PatNumber]
		, [r].[RelatedIssDate] AS [Rel_IssDate]
		, [r].[RelationshipType] AS [Rel_RelationshipType]
		, [r].[Remarks] AS [Rel_Remarks]
		, ROW_NUMBER() OVER(PARTITION BY [t].[AppId] ORDER BY [r].[RelatedCaseNumber], [RelatedCountry], [r].[RelatedSubCase]) AS Rel_OrderOfEntry
	FROM @t [t]
	INNER JOIN vwPatRelatedCasesUnion r WITH (NOLOCK) ON [r].[AppIDConnect] = [t].[AppId]
	WHERE @PrintRelatedCases <> 0   AND @ElementOutput<>1
	) AS RelatedCases

		FULL OUTER JOIN
	
	(--3 ActionsDue
	SELECT     TOP 100 PERCENT [a].[ActId] AS Act_ActID, [a].[AppId] AS Act_AppID, [a].[CaseNumber] AS Act_CaseNumber, [a].[Country] AS Act_Country, [a].[SubCase] AS Act_SubCase
		, [a].[ActionType] AS Act_ActionType, [a].[BaseDate] AS Act_BaseDate, [d].[DueDate] AS Act_DueDate
		, [d].[ActionDue] AS Act_ActionDue, [d].[Indicator] AS Act_Indicator, atty.Attorney AS Act_DueDateAttorney, atty.AttorneyName AS Act_DueDateAttorneyName
		, [d].[DateTaken] AS Act_DateTaken, [a].[ResponseDate] AS Act_ResponseDate
		, [att].[Attorney] AS Act_Responsible, [d].[Remarks] AS Act_Remarks, [d].[DDId] AS Act_DDID, [d].[LastUpdate] AS Act_LastUpdate
		, ISNULL(ic.value, '#ffffff') AS Act_IndicatorColor
		, ROW_NUMBER() OVER(PARTITION BY [a].[AppId] ORDER BY [d].[DueDate] ASC, [d].[ActionDue]) AS Act_OrderOfEntry
	FROM  @t [t]
	INNER JOIN [dbo].[tblPatActionDue] [a] WITH (NOLOCK) ON [a].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatDueDate] [d] WITH (NOLOCK) ON [a].[ActId] = [d].[ActId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(d.Indicator, substring(d.Indicator, patindex('%[^a-zA-Z0-9]%', d.Indicator), 1), '_')
	LEFT JOIN [tblAttorney] [att] WITH (NOLOCK) ON [a].ResponsibleID=[att].AttorneyID
	left join tblAttorney atty WITH (NOLOCK) on d.AttorneyID=atty.AttorneyID
	WHERE ((@PrintActions <> 0 AND [d].[DateTaken] IS NULL) OR @PrintActionsAll <> 0) AND @ElementOutput<>1
	ORDER BY [d].[DueDate], [d].[ActionDue]
	) AS ActionDue

		ON 1=0

		FULL OUTER JOIN
	
	(--3 TerminalDisclamer
	SELECT     TOP 100 PERCENT [t].[AppId] AS TD_AppID, [td].[TerminalDisclaimerAppId] AS TD_TerminalDisclaimerAppId
	    , [tca].[CaseNumber] AS TD_CaseNumber, [tca].[Country] AS TD_Country, [tca].[SubCase] AS TD_SubCase
		, [tca].[CaseType] AS TD_CaseType, [tca].[PatNumber] AS TD_PatNumber, [tca].[ExpDate] AS TD_ExpDate
		, ROW_NUMBER() OVER(PARTITION BY [t].[AppId] ORDER BY [tca].[CaseNumber], [tca].[Country], [tca].[SubCase]) AS TD_OrderOfEntry
	FROM  @t [t]
	INNER JOIN [dbo].[tblPatTerminalDisclaimer] [td] WITH (NOLOCK) ON [td].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatCountryApplication] [tca] WITH (NOLOCK) ON [td].[TerminalDisclaimerAppId] = [tca].[AppId]
	WHERE @PrintTerminalDisclamer <> 0 AND @ElementOutput<>1
	) AS TerminalDisclamer

		ON 1=0
		FULL OUTER JOIN


	--4 AssignmentHistory [dbo].[vwPatCtryApp_AssignHistory]    
	(SELECT TOP 100 PERCENT [h].[AppId] AS Ass_AppID
		, [h].[AssignmentFrom]  AS Ass_AssignmentFrom, [h].[AssignmentTo] AS Ass_AssignmentTo, [h].[AssignmentDate] AS Ass_AssignmentDate
		, [h].[Reel]  AS Ass_Reel, [h].[Frame] AS Ass_Frame, [h].[AssignmentStatus] AS Ass_AssignmentStatus
		, ROW_NUMBER() OVER(PARTITION BY [h].[AppId] ORDER BY [h].[AssignmentDate], [h].[AssignmentFrom], [h].[AssignmentTo], [h].[Reel], [h].[Frame]) AS Ass_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblPatAssignmentHistory] [h] WITH (NOLOCK) ON [h].[AppId] = [t].[AppId]
	WHERE (@PrintAssignments <> 0)  AND @ElementOutput<>1
	ORDER BY [h].[AssignmentDate], [h].[AssignmentFrom], [h].[AssignmentTo]) AS Assignment

		ON 1=0
		FULL OUTER JOIN


	--5 ImagesApp [dbo].[vwPatImageApp]    
	--(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
	--	(
	--	SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
	--	FROM
	--	(
	--	SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
	--	FROM
	--	(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
	--	, ROW_NUMBER() over (partition by t.AppId order by fl.FileId) as RowNumber, t.AppId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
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
	--	, ROW_NUMBER() over (partition by t.AppId order by fl.FileId) as RowNumber, t.AppId AS ParentId, fl.FileId
	--	FROM @t [t]
	--	INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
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
		, ROW_NUMBER() over (partition by t.AppId order by fl.FileId) - 1 as Img_OrderOfEntry, t.AppId AS Img_LinkId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images

		ON 1=0
		FULL OUTER JOIN

	(--7 PriorityCountry  [dbo].[vwPatInvPriorityCountry]    
	SELECT DISTINCT TOP 100 PERCENT [ca].[AppId] AS Pri_AppID, [i].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, [i].[CaseType] AS Pri_CaseType, [i].[AppNumber] AS Pri_AppNumber, [i].[FilDate] AS Pri_FilDate
	, ROW_NUMBER() OVER(PARTITION BY [ca].[AppId] ORDER BY [i].[FilDate], [c].[CountryName], [i].[CaseType]) AS Pri_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatPriority] [i] WITH (NOLOCK) ON [i].[InvId] = [ca].[InvId]
	LEFT OUTER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [i].[Country] = [c].[Country]
	WHERE (@PrintPriorities <> 0) AND @ElementOutput<>1
	) AS PriorityCountry
	ON 1=0
		FULL OUTER JOIN
	(SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_AppID ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(--8 GenDoc  
	Select logDtl.DataKeyValue As Gen_AppID, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[AppId] 
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'AppId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select logMain.DataKeyValue As Gen_AppID, 'Quick Email'  As Gen_DocType, logMain.TemplateName  As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[AppId] And (logMain.DataKey = 'AppId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].AppId As Gen_AppID, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].AppId And (logMain.DataKey = 'AppId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GenDoc
	) AS GenDocTable
	ON 1=0
		FULL OUTER JOIN
	

	(SELECT *, MAX(Cost_OrderOfEntry) OVER(PARTITION BY Cost_AppID) AS Cost_MaxOrderOfEntry
		, SUM([Cost_NetCost]) OVER(PARTITION BY Cost_AppID) AS Cost_SumNetCost
	FROM
	(--9 CostTracking  [dbo].[vwPatCtryApp_CostTracking]    
	SELECT [ct].[AppId] As Cost_AppID, [ct].[CostTrackID] As Cost_CostTractID, [ct].[CostType] As Cost_CostType, [ct].[PayDate] As Cost_PayDate
		, [ct].InvoiceNumber AS Cost_InvoiceNumber
		, [ct].[InvoiceDate] As Cost_InvoiceDate, ([ct].[InvoiceAmount] * [ct].[ExchangeRate]) AS [Cost_NetCost]
		, ROW_NUMBER() OVER(PARTITION BY [ct].[AppId] ORDER BY [ct].[PayDate], [ct].[CostType]) AS Cost_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblPatCostTracking] [ct] WITH (NOLOCK) ON [ct].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ct].[AppId] = [ca].[AppId]
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
	WHERE (@PrintCosts <> 0) and ([xa].[isLimitedUser] = 0)  AND @ElementOutput<>1
	) AS CostTracking
	) AS CostTrackingTable
	ON 1=0
		FULL OUTER JOIN

	
	(--10 RelatedMatter [dbo].[vwPatMatter]    
	SELECT TOP 100 PERCENT 
		CASE [m].[SubCase] 
			WHEN '' THEN [m].[CaseNumber] 
			ELSE [m].[CaseNumber] + '/' + [m].[SubCase] 
		END AS [RelMat_CaseNumberSubCase]
		, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID
		, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
		, ROW_NUMBER() OVER(PARTITION BY [mp].[AppID] ORDER BY [mp].[CaseNumber], [mp].[Country], [mp].[SubCase]) AS RelMat_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK) ON [mp].[AppId] = [t].[AppId]
	INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
	WHERE (@PrintRelatedMatter <> 0) AND @ElementOutput<>1
	ORDER BY [m].[CaseNumber], [m].[SubCase]) AS RelatedMatter

	ON 1=0
		FULL OUTER JOIN


	(--11 IDS
	select vwRel.RelatedCasesId AS IDS_RelatedCasesID, vwRel.AppIDConnect As IDS_AppID, Ca.CaseNumber AS IDS_CaseNumber, CA.Country AS IDS_Country, CA.SubCase AS IDS_SubCase, vwRel.RelatedAppID AS IDS_RelatedAppID, 
	vwRel.ActiveSwitch AS IDS_ActiveSwitch,  ----------------------------------
	   vwRel.MatchTypeUsed AS IDS_MatchTypeUsed, --------------------------------------
	   vwRel.RelatedCaseNumber AS IDS_RelatedCaseNumber, vwRel.RelatedCountry AS IDS_RelatedCountries, vwRel.RelCaseType AS IDS_RelatedCaseType, vwRel.RelatedSubCase AS IDS_RelatedSubCases , 
	   vwRel.RelatedAppNumber AS IDS_RelatedAppNumber, vwRel.RelatedFilDate AS IDS_RelatedFilDate, vwRel.RelatedPubNumber AS IDS_RelatedPubNumber, vwRel.RelatedPubDate AS IDS_RelatedPubDate, 
	   vwRel.RelatedPatNumber AS IDS_RelatedPatNumber, vwRel.RelatedIssDate AS IDS_RelatedIssDate, 
	   vwRel.ReferenceSrc AS IDS_ReferenceSrc, vwRel.ReferenceDate AS IDS_ReferenceDate, vwRel.ReliedUpon AS IDS_ReliedUpon, --------------------------------------
	   vwRel.RelatedFirstNamedInventor AS IDS_RelatedFirstNamedInventor, ISNULL(vwRel.Remarks,'') AS IDS_Remarks, 
	   vwRel.RelatedDateFiled AS IDS_RelatedDateFiled, vwRel.DocURL AS IDS_DocURL, vwRel.DocTitle AS IDS_DocTitle,  -------------------------------------------
	   vwRel.CreatedBy AS IDS_CreateBy, vwRel.UpdatedBy AS IDS_UpdatedBy, vwRel.DateCreated AS IDS_DateCreated, vwRel.LastUpdate AS IDS_LastUpdate, vwRel.tStamp AS IDS_tStamp,
	   CA.CaseType AS IDS_CaseType, CA.ApplicationStatus AS IDS_ApplicationStatus, CA.RespOffice AS IDS_RespOffice, 
	   vwRel.RelatedCountry + '-' + IsNull(vwRel.RelatedSubCase, '') AS IDS_CountrySub , CA.InvID AS IDS_InvID, Null AS IDS_ForeignDate	   
	   , 0 As IDS_CopyToFamily ----------------------------------14:54
	   , CASE MatchTypeUsed
			WHEN 'Cited' THEN 'Reference Cited'			--'lblReferenceCited'
			WHEN 'By' THEN 'Referenced By'				--'lblReferencedBy'
			ELSE 'Related To'						--'lblRelatedTo'
		END AS [IDS_ReferenceType]
		, ROW_NUMBER() OVER(PARTITION BY vwRel.AppIDConnect ORDER BY vwRel.RelatedCaseNumber, vwRel.RelatedCountry, vwRel.RelatedSubCase) AS IDS_OrderOfEntry
	from   @t [t]
	INNER JOIN dbo.tblPatCountryApplication AS CA WITH (NOLOCK) ON [CA].[AppId] = [t].[AppId]
	INNER JOIN dbo.vwPatIDSRelatedCasesUnion AS vwRel WITH (NOLOCK) ON vwRel.AppIDConnect = CA.AppId 
	WHERE (@PrintIDS <> 0) AND @ElementOutput<>1
	) AS IDS

	ON 1=0
		FULL OUTER JOIN
			
	(--12 NonPatLiterature			
	select t1.AppId AS Npl_AppID, NonPatLiteratureID AS Npl_NonPatLiteratureID, NonPatLiteratureInfo AS Npl_NonPatLiteratureInfo, DocFilePath AS Npl_DocFilePath, 
		RelatedDateFiled AS Npl_RelatedDateFiled, ReferenceSrc AS Npl_ReferenceSrc, ReferenceDate AS Npl_ReferenceDate, ActiveSwitch AS Npl_ActiveSwitch, 
		Cast(t1.tStamp as Money)  AS Npl_tStamp, fl.FileID AS Npl_FileName
		, ROW_NUMBER() OVER(PARTITION BY t1.AppId ORDER BY NonPatLiteratureInfo) AS Npl_OrderOfEntry
	from @t [t]
	INNER JOIN tblPatAppNonPatLiterature t1 WITH (NOLOCK) ON [t1].[AppId] = [t].[AppId]
	LEFT OUTER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.AppId
	LEFT OUTER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
	LEFT OUTER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
	WHERE (@PrintIDS <> 0) AND @ElementOutput<>1
	) AS NonPatLiterature

	ON 1=0
		FULL OUTER JOIN			


	(-- 13 Licensee
	select [l].[LicenseeId] AS Lic_LicenseeID
		  ,[l].[AppId] AS Lic_AppID
		  ,[l].[Licensee] AS Lic_Licensee
		  ,[l].[Licensor] AS Lic_Licensor
		  ,[l].[LicenseNo] AS Lic_LicenseNo
		  ,[l].[LicenseStart] AS Lic_LincenseStart
		  ,[l].[LicenseExpire] AS Lic_LicenseExpire
		  ,[l].[LicenseType] AS Lic_LicenseType
		  , [Lic_LicensorLicensee] = isnull([l].[Licensor],'') + '/' + isnull([l].[Licensee],'')
		  , ROW_NUMBER() OVER(PARTITION BY [l].[AppId] ORDER BY [l].[LicenseExpire], [l].[Licensee]) AS Lic_OrderOfEntry
	from @t [t]
	inner join [dbo].[tblPatLicensee] [l] WITH (NOLOCK) ON [l].[AppId] = [t].[AppId]
	where (@PrintLicensee <> 0)	 AND @ElementOutput<>1
	) AS Licensee
	
	ON 1=0
	FULL OUTER JOIN	(

	-- 14 Related Trademarks
	Select [t].AppId AS Rt_AppId, [tmk].CaseNumber AS Rt_CaseNumber, [tmk].Country AS Rt_Country, [tmk].SubCase AS Rt_SubCase
	, [tmk].CaseType AS Rt_CaseType, [tmk].TrademarkName AS Rt_TrademarkName
	, ROW_NUMBER() OVER(PARTITION BY [t].AppId ORDER BY [tmk].CaseNumber, [tmk].Country, [tmk].SubCase) AS Rt_OrderOfEntry
	from @t [t]
	Inner join dbo.tblPatRelatedTrademark [rt] WITH (NOLOCK) ON [rt].[AppId] = [t].[AppId]
	Inner join dbo.tblTmkTrademark [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
	where (@PrintRelatedTrademark <> 0) AND @ElementOutput<>1
	) AS RelatedTrademark
	
	ON 1=0
	FULL OUTER JOIN

	(Select AppId AS Map_AppId, Country AS Map_Country
	, Count(Country) AS Map_Count
	FROM
	(
	SELECT [app].AppId, Left(appmap.Country,2) AS Country
	FROM @t [t]
	INNER JOIN dbo.tblPatCountryApplication app WITH (NOLOCK) ON [app].[AppId] = [t].[AppId]
	INNER JOIN dbo.tblPatInvention inv WITH (NOLOCK) ON [app].[InvId]=[inv].[InvId]
	INNER JOIN dbo.tblPatInvention invmap WITH (NOLOCK) ON [inv].[InvId]=[invmap].[InvId] OR [inv].[FamilyNumber]=[invmap].[FamilyNumber]
	INNER JOIN dbo.tblPatCountryApplication appmap WITH (NOLOCK) ON [appmap].[InvId] = [invmap].[InvId]
	WHERE (@PrintMap <> 0) AND @ElementOutput<>1
	) AS MapTable
	Group By AppId, Country
	) AS ApplicationMap

	ON 1=0
	FULL OUTER JOIN


	--5 Custom Fields
	(SELECT unpvt.AppId AS Cf_AppId, unpvt.ColumnValue AS Cf_ColumnValue, cfs.ColumnLabel AS Cf_ColumnLabel, cfs.DataType AS Cf_DataType
, ROW_NUMBER() OVER(PARTITION BY [unpvt].[AppId] ORDER BY [cfs].[OrderOfEntry]) AS Cf_OrderOfEntry FROM
[tblSysCustomFieldSetting] cfs WITH (NOLOCK)
INNER JOIN
(SELECT AppId, [ColumnName], [ColumnValue]  
FROM   
   (SELECT AppId, convert(varchar(max), CustomField1) as CustomField1, convert(varchar(max), CustomField2) as CustomField2, convert(varchar(max), CustomField3) as CustomField3
   , convert(varchar(max), CustomField4) as CustomField4, convert(varchar(max), CustomField5) as CustomField5, convert(varchar(max), CustomField6) as CustomField6
   ,convert(varchar(max), CustomField7) as CustomField7,convert(varchar(max), CustomField8) as CustomField8,convert(varchar(max), CustomField9) as CustomField9
   ,convert(varchar(max), CustomField10) as CustomField10,convert(varchar(max), CustomField11) as CustomField11,convert(varchar(max), CustomField12) as CustomField12
   FROM [tblPatCountryApplication] WITH (NOLOCK) WHERE AppId in (SELECT AppId FROM @t)) p  
UNPIVOT  
   ([ColumnValue] FOR [ColumnName] IN   
      (CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6
	  , CustomField7, CustomField8, CustomField9,  CustomField10, CustomField11, CustomField12)  
)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatCountryApplication' AND Visible = 1 AND @PrintCustomFields = 1 AND @ElementOutput<>1 
) AS CustomFields

		ON 1=0
	) AS SubTable
	ON MainTable.CA_AppID = SubTable.DATA_AppID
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
				, OP_OrderOfEntry, MT_OrderOfEntry, OPT_OrderOfEntry, MP_OrderOfEntry, OPP_OrderOfEntry, RelMat_OrderOfEntry, Act_OrderOfEntry, Cost_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Img_LineNumber) AS DATA_OrderOfEntry, *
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
	(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		(
		SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		FROM
		(
		SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		, ROW_NUMBER() over (partition by t.MatId order by fl.FileId) as RowNumber, t.MatId AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.MatId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageFile)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS ImageTable
		INNER JOIN 
		(
		SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		FROM
		(
		SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.MatId order by fl.FileId) as RowNumber, t.MatId AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.MatId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageTitle)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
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
				, Abs_OrderOfEntry, Pri_OrderOfEntry, CA_OrderOfEntry, RelInv_OrderOfEntry, Disc_OrderOfEntry, RelMat_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Img_LineNumber) AS DATA_OrderOfEntry, *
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
		(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		(
		SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		FROM
		(
		SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageFile)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS ImageTable
		INNER JOIN 
		(
		SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		FROM
		(
		SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as RowNumber, t.InvId AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageTitle)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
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
				, Act_OrderOfEntry, Con_OrderOfEntry, Cost_OrderOfEntry, RelTmk_OrderOfEntry, RelPat_OrderOfEntry, Rel_OrderOfEntry, RelSR_OrderOfEntry, Ass_OrderOfEntry, Gen_OrderOfEntry, Cf_OrderOfEntry, Img_LineNumber, Map_Country) AS DATA_OrderOfEntry, *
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
		(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		(
		SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		FROM
		(
		SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageFile)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS ImageTable
		INNER JOIN 
		(
		SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		FROM
		(
		SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) as RowNumber, t.Id AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id	
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageTitle)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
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
/* Ethan 20240111 end*/

/* jay 01/05/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-01-12'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 01/05/2024 end */