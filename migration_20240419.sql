/* ty 20240415 */

/****** Object:  Table [dbo].[tblPatEPODocumentMapGuide]    Script Date: 4/15/2024 10:52:26 AM ******/
IF  EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatEPODocumentMapGuide]') AND type in (N'U'))
DROP TABLE [dbo].[tblPatEPODocumentMapGuide]
GO

/****** Object:  Table [dbo].[tblPatEPODocumentMap]    Script Date: 4/15/2024 10:52:26 AM ******/
IF  EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatEPODocumentMap]') AND type in (N'U'))
DROP TABLE [dbo].[tblPatEPODocumentMap]
GO

/****** Object:  Table [dbo].[tblPatEPODocumentMap]    Script Date: 4/15/2024 10:52:26 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatEPODocumentMap](
	[MapId] [int] IDENTITY(1,1) NOT NULL,
	[MapName] [nvarchar](250) NOT NULL,
	[OrderOfEntry] [int] NOT NULL,
	[FileName] [nvarchar] (255) NOT NULL,
	[Enabled] [bit] NOT NULL,
	[StopProcessing] [bit] NOT NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatEPODocumentMap] PRIMARY KEY CLUSTERED 
(
	[MapId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatEPODocumentMap] ADD  CONSTRAINT [DF_tblPatEPODocumentMap_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatEPODocumentMap] ADD  CONSTRAINT [DF_tblPatEPODocumentMap_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblPatEPODocumentMap] ADD  CONSTRAINT [DF_tblPatEPODocumentMap_Enabled]  DEFAULT ((0)) FOR [Enabled]
GO

ALTER TABLE [dbo].[tblPatEPODocumentMap] ADD  CONSTRAINT [DF_tblPatEPODocumentMap_StopProcessing]  DEFAULT ((0)) FOR [StopProcessing]
GO


SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_tblPatEPODocumentMap]    Script Date: 4/15/2024 10:58:26 AM ******/
CREATE UNIQUE NONCLUSTERED INDEX [IX_tblPatEPODocumentMap] ON [dbo].[tblPatEPODocumentMap]
(
	[MapName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO


/****** Object:  Table [dbo].[tblPatEPODocumentMapGuide]    Script Date: 4/15/2024 10:58:26 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[tblPatEPODocumentMapGuide](
	[GuideId] [int] IDENTITY(1,1) NOT NULL,
	[MapId] [int] NOT NULL,
	[GuideFileName] [nvarchar](255) NOT NULL,
	[OrderOfEntry] [int] NOT NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatEPODocumentMapGuide] PRIMARY KEY CLUSTERED 
(
	[GuideId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_tblPatEPODocumentMapGuide]    Script Date: 4/15/2024 10:58:26 AM ******/
CREATE UNIQUE NONCLUSTERED INDEX [IX_tblPatEPODocumentMapGuide] ON [dbo].[tblPatEPODocumentMapGuide]
(
	[MapId] ASC,
	[GuideFileName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatEPODocumentMapGuide] ADD  CONSTRAINT [DF_tblPatEPODocumentMapGuide_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO
ALTER TABLE [dbo].[tblPatEPODocumentMapGuide] ADD  CONSTRAINT [DF_tblPatEPODocumentMapGuide_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblPatEPODocumentMapGuide]  WITH CHECK ADD  CONSTRAINT [FK_tblPatEPODocumentMapGuide_tblPatEPODocumentMap] FOREIGN KEY([MapId])
REFERENCES [dbo].[tblPatEPODocumentMap] ([MapId])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[tblPatEPODocumentMapGuide] CHECK CONSTRAINT [FK_tblPatEPODocumentMapGuide_tblPatEPODocumentMap]
GO

IF NOT EXISTS (SELECT 1 FROM tblCPiMenuPages WHERE Controller = 'EPODocumentMap' AND [Policy] = 'CanAccessPatentAuxiliary')
BEGIN
	INSERT INTO tblCPiMenuPages ([Name], [Controller], [Action], [RouteOptions], [Policy])
	VALUES ('EPO Document Mapping', 'EPODocumentMap', 'Index', '{"area":"Patent"}', 'CanAccessPatentAuxiliary')

	INSERT INTO tblCPiMenuItems (ParentId, Title, PageId, [Url], SortOrder, IsEnabled, [Policy], [OpenInNewWindow], CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT Id FROM tblCPiMenuItems WHERE ParentId = 'Patent' AND Title = 'Auxiliary'),
		'EPO Document Mapping',
		(SELECT Id FROM tblCPiMenuPages WHERE Controller = 'EPODocumentMap' AND [Policy] = 'CanAccessPatentAuxiliary'),
		null, 
		44, 1, 'CanAccessPatentAuxiliary', null, 'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO
/* ty 20240415 end*/

/*ronald 20240415*/
CREATE OR ALTER    PROCEDURE [dbo].[procPL_SaveUS_Claims]
  @Abstract varchar(max)=null,
  @Claims as TVP_RTSClaim readonly
  
as
Begin

  Set NoCount On;
  Declare @ClaimsAll varchar(max)
  Declare @PLAppId int

  Select Top 1 @PLAppID = PLAppId from @Claims
  Set @ClaimsAll=''
  Select @ClaimsAll = @ClaimsAll + Claim + '<br>' From @Claims
  
  If Exists(Select 1 From tblPLSearchClaims Where PLAppId=@PLAppId)
     Update tblPLSearchClaims Set Claims=@ClaimsAll,LastWebUpdate=getdate() Where PLAppId=@PLAppId
  Else
  Begin
      Insert Into tblPLSearchClaims(PLAppId,Claims,LastWebUpdate)
	  Values(@PLAppId,@ClaimsAll,getdate())
  End

  If Exists(Select 1 From tblPLSearchAbstract Where PLAppId=@PLAppId)
     Update tblPLSearchAbstract Set Abstract=@Abstract,LastWebUpdate=getdate() Where PLAppId=@PLAppId
  Else
  Begin
      Insert Into tblPLSearchAbstract(PLAppId,Abstract,LastWebUpdate)
	  Values(@PLAppId,@Abstract,getdate())
  End
  
End
go
/*ronald 20240415 end*/

/*jay 04/15/2024 begin */
--FIX DEDOCKET INSTRUCTION POLICY
UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM tblCPiMenuItems i INNER JOIN 
tblCPiMenuPages p ON i.PageId = p.Id
AND p.Controller='DeDocketInstruction' and p.[Action]='Index'

--FIX PATENT DOWNLOAD REPORT BUILDER POLICY
UPDATE tblCPiMenuItems
SET [Policy]='CanAccessCustomReportPatent'
FROM tblCPiMenuItems i INNER JOIN 
tblCPiMenuPages p ON i.PageId = p.Id
AND ParentId in (SELECT Id FROM tblCPiMenuItems WHERE Title='Utility' and ParentId='Patent')
AND p.Controller='CustomReport' and p.[Action]='DownloadReportBuilder'

--FIX TRADEMARK DOWNLOAD REPORT BUILDER POLICY
UPDATE tblCPiMenuItems
SET [Policy]='CanAccessCustomReportTrademark'
FROM tblCPiMenuItems i INNER JOIN 
tblCPiMenuPages p ON i.PageId = p.Id
AND ParentId in (SELECT Id FROM tblCPiMenuItems WHERE Title='Utility' and ParentId='Trademark')
AND p.Controller='CustomReport' and p.[Action]='DownloadReportBuilder'

--FIX GENERAL MATTER DOWNLOAD REPORT BUILDER POLICY
UPDATE tblCPiMenuItems
SET [Policy]='CanAccessCustomReportGeneralMatter'
FROM tblCPiMenuItems i INNER JOIN 
tblCPiMenuPages p ON i.PageId = p.Id
AND ParentId in (SELECT Id FROM tblCPiMenuItems WHERE Title='Utility' and ParentId='GeneralMatter')
AND p.Controller='CustomReport' and p.[Action]='DownloadReportBuilder'

--UPDATE MENU PAGE POLICIES
UPDATE tblCPiMenuPages
SET [Policy]=i.[Policy]
from tblCPiMenuItems i LEFT OUTER JOIN
tblCPiMenuPages p ON i.PageId = p.Id
WHERE i.[Policy] <> p.[Policy]
AND i.PageId NOT IN (SELECT PageId FROM tblCPiMenuItems GROUP BY PageId HAVING count(PageId) > 1)
AND p.Controller IN ('QuickEmailSetup', 'Clearance', 'EmailSetup')

--FIX MENU ITEM POLICIES
UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM tblCPiMenuItems i LEFT OUTER JOIN
tblCPiMenuPages p ON i.PageId = p.Id
WHERE i.Policy <> p.Policy
AND i.PageId NOT IN (SELECT PageId FROM tblCPiMenuItems GROUP BY PageId HAVING count(PageId) > 1)

GO
/*jay 04/15/2024 end */

/* ronald 20240417*/
ALTER PROCEDURE [dbo].[procDataImport_CountryApp] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_CountryApp readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_CountryApp 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @GenCountryLaw bit
   Declare @DueDateCutOff datetime
   Declare @ActiveOnly bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int
   Declare @CtryAppRowCount int

   Update tblDataImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end
	   Set @GenCountryLaw=case when JSON_VALUE(@Options,'$.GenCountryLaw')= 'true' then 1 else 0 end
	   Set @DueDateCutOff=JSON_VALUE(@Options,'$.DueDateCutOff')
	   Set @ActiveOnly=case when JSON_VALUE(@Options,'$.Active')= 'true' then 1 else 0 end

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	    --update entity codes if only name is specified
       Update tmp  Set tmp.ClientCode=cl.Client From #tmpDataImportList tmp Inner Join tblClient cl on tmp.ClientName=cl.ClientName Where tmp.ClientCode is null or tmp.ClientCode=''
	   Update tmp  Set tmp.AgentCode=ag.Agent From #tmpDataImportList tmp Inner Join tblAgent ag on tmp.AgentName=ag.AgentName Where tmp.AgentCode is null or tmp.AgentCode=''
   	   Update tmp  Set tmp.OwnerCode=ow.Owner From #tmpDataImportList tmp Inner Join tblOwner ow on tmp.OwnerName=ow.OwnerName Where tmp.OwnerCode is null or tmp.OwnerCode=''
	   Update tmp  Set tmp.Attorney1Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney1Name=atty.AttorneyName Where tmp.Attorney1Code is null or tmp.Attorney1Code=''
   	   Update tmp  Set tmp.Attorney2Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney2Name=atty.AttorneyName Where tmp.Attorney2Code is null or tmp.Attorney2Code=''
	   Update tmp  Set tmp.Attorney3Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney3Name=atty.AttorneyName Where tmp.Attorney3Code is null or tmp.Attorney3Code=''
	   Update tmp  Set tmp.Attorney4Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney4Name=atty.AttorneyName Where tmp.Attorney4Code is null or tmp.Attorney4Code=''
	   Update tmp  Set tmp.Attorney5Code=atty.Attorney From #tmpDataImportList tmp Inner Join tblAttorney atty on tmp.Attorney5Name=atty.AttorneyName Where tmp.Attorney5Code is null or tmp.Attorney5Code=''

   
	   /* Validations  */
	   If Exists(Select 1 From tblCPiSystems Where SystemType='P' and IsRespOfficeOn=1) 
	   Begin
	       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
           Select @ImportId,2, 'Resp. Office is not on file',RowNo+1 From #tmpDataImportList
		   Where RespOffice is null or  RespOffice 
		   Not In(
		   Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Patent' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99) and username like @CreatedBy + '%')
		   Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username  like @CreatedBy + '%')
		   )
	   End

	   --A. Data imported is up to action level (can be mixed with ctry app level only)
	   --1. If actiontype has value, basedate and indicator are required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action BaseDate or Indicator is empty',RowNo+1 From #tmpDataImportList
			Where ActionType is not null and ActionType <> '' And (ActionBaseDate is null or ActionIndicator is null)

		--2. If basedate, duedate, or  indicator is not empty, action type is required
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Type is empty',RowNo+1 From #tmpDataImportList
			Where (ActionType is null or ActionType = '') And (ActionBaseDate is not null or ActionDueDate is not null or ActionIndicator is not null)

		--3. If indicator is not empty, make sure that it's on file
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Action Indicator is not on file',RowNo+1 From #tmpDataImportList
			Where ActionIndicator is not null and ActionIndicator <> '' and not Exists(Select 1 From tblPatIndicator where Indicator=ActionIndicator)

	   --B. Country App Level
	   --1. validate country, casetype, and applicationstatus
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Country is not on file: %s',list.Country),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountry ctry Where ctry.Country=list.Country)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.CaseType)

	    Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Country and Case Type is not valid: %s, %s',list.Country, list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountryLaw cLaw Where cLaw.Country=list.Country and cLaw.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Application Status is not on file: %s',list.ApplicationStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatApplicationStatus st Where st.ApplicationStatus=list.ApplicationStatus)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'ClientCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (ClientCode is null or ClientCode='') and ClientName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'AgentCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (AgentCode is null or AgentCode='') and AgentName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'OwnerCode is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (OwnerCode is null or OwnerCode='') and OwnerName > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney1Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney1Code is null or Attorney1Code='') and Attorney1Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney2Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney2Code is null or Attorney2Code='') and Attorney2Name > ''

   	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney3Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney3Code is null or Attorney3Code='') and Attorney3Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney4Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney4Code is null or Attorney4Code='') and Attorney4Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Attorney5Code is required if name is specified.',list.RowNo+1 From #tmpDataImportList list 
	   Where (Attorney5Code is null or Attorney5Code='') and Attorney5Name > ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'UP country application record is required.',list.RowNo+1 From #tmpDataImportList list 
	   Where list.CaseType='UEP' and Not Exists(Select 1 From #tmpDataImportList src Where src.Country='UP' and (src.CaseNumber=list.CaseNumber or (src.FamilyNumber=list.FamilyNumber and list.FamilyNumber > '')))
	   And Not Exists(Select 1 From tblPatCountryApplication ca Inner Join tblPatInvention inv on inv.InvId=ca.InvId 
	   Where ca.Country='UP' and (inv.CaseNumber=list.CaseNumber or (inv.FamilyNumber=list.FamilyNumber and list.FamilyNumber > '')))

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

       -- Entity filter
	   Declare @EntityFilterType int
	   Select @EntityFilterType = EntityFilterType From tblCPiUsers Where UserName=@CreatedBy
	   If (@EntityFilterType <> 0)
	   Begin

	       If @EntityFilterType=1
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Client is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblClient cl on cl.Client=list.ClientCode
			   Where list.ClientCode is null or cl.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblAgent ag on ag.Agent=list.AgentCode
			   Where list.AgentCode is null or ag.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Left Join tblOwner ow on ow.[Owner]=list.OwnerCode
			   Where list.OwnerCode is null or ow.OwnerID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Attorney 1, 2 , 3, 4, or 5 must be specified',list.RowNo+1 From #tmpDataImportList list
			   Where Attorney1Code is null and Attorney2Code is null and Attorney3Code is null and Attorney4Code is null and Attorney5Code is null

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney1Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney2Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney3Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney4Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblAttorney atty on atty.Attorney =list.Attorney5Code
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You are not allowed to import portfolio records',0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End


		--C. Validate assignment history length and data type
		Declare  @AssignmentHistory Table(
			CaseNumber nvarchar(25) Not Null,
			Country varchar(5) Not Null,
			SubCase nvarchar(8) Not Null,
			AssignmentFrom nvarchar(50) Null,
			AssignmentTo nvarchar(50)  Null,
			AssignmentDate datetime2(7)  Null,
			Reel varchar(8) NULL,
			Frame varchar(8) NULL,
			AssignmentStatus nvarchar(20) NULL,
			RowNo int
		)

        Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment From, To, Reel, and Frame have a max length limit of 50, 50, 8, and 8 respectively: %s~%s~%s~%s',AsgmtFrom,AsgmtTo,Reel,Frame), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src) as list 
		Where len(trim(AsgmtFrom)) > 50 or len(trim(AsgmtTo)) > 50 or len(trim(Reel)) > 8 or len(trim(Frame)) > 8
	   
	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 2',12,1)
			 Return
	    End		      
			  
		Insert Into @AssignmentHistory(CaseNumber,Country,SubCase,RowNo, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame)		   
		Select CaseNumber,Country,SubCase, listRowNo, AsgmtFrom,AsgmtTo,AsgmtStatus,AsgmtDate,Reel,Frame From 
		(Select CaseNumber,Country,SubCase,listRowNo, [1] AS AsgmtFrom,[2] AS AsgmtTo,[3] AS AsgmtStatus,[4] AS AsgmtDate,[5] AS Reel,[6] AS Frame From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.Assignment,AsgmtFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.Assignment Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo,  Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum From  #tmpDataImportList Where AssignmentHistory is not null) list
			Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Cross apply (Select Value as AsgmtFldValue FROM STRING_SPLIT(Assignment, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(AsgmtFldValue)
			FOR rn IN([1],[2],[3],[4],[5],[6])  
		) as pvt) src 

		Update @AssignmentHistory Set AssignmentFrom = LTrim(AssignmentFrom), AssignmentTo=LTrim(AssignmentTo),AssignmentStatus=LTrim(AssignmentStatus),Reel=LTrim(Reel),Frame=LTrim(Frame)
		--clean up blank record
		Delete From @AssignmentHistory Where isnull(AssignmentFrom,'')='' and isnull(AssignmentTo,'')='' and AssignmentDate is null and reel is null and frame is null and assignmentstatus is null

	     Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Status is not on file: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentStatus is not null
        and Not Exists(Select 1 From tblTmkAssignmentStatus st Where st.AssignmentStatus=list.AssignmentStatus)

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment From is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentFrom is  null
        
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment To is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentTo is  null

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Date is required: %s',list.AssignmentStatus),RowNo+1 From @AssignmentHistory list Where AssignmentDate is  null

		--D. Validate inventors
		Declare  @Inventor Table(
			CaseNumber nvarchar(25) Not Null,
			LastName nvarchar(25)  Null,
			FirstName nvarchar(25)  Null,
			MiddleInitial nvarchar(25)  Null,
			OrderOfEntry int,
			Inventor  AS (ltrim(((isnull([LastName],'')+case when isnull([LastName],'')='' OR isnull([FirstName],'')='' then '' else ', ' end)+isnull([FirstName],''))+case isnull([MiddleInitial],'') when '' then '' else (' '+[MiddleInitial]) end))
		)


		 Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
         Select Distinct @ImportId,2, FormatMessage('Inventor LastName, FirstName, MiddleInitial have a max length limit of 25, 25, and 25 respectively: %s~%s~%s',LastName,FirstName,MiddleInitial),listRowNo+1 From 
         (Select Distinct CaseNumber, listRowNo, LastName,FirstName,MiddleInitial From 
		(Select CaseNumber,listRowNo, [1] AS LastName,[2] AS FirstName,[3] AS MiddleInitial From 
		(
			Select CaseNumber, listRowNo, list2.Inventor, InvtrFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list2.Inventor Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Inventors, RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Inventors Order By RowNo) as RowNum From  #tmpDataImportList Where Inventors is not null) list
			Cross apply (Select Value as Inventor FROM STRING_SPLIT(list.Inventors, '`')) list2
			Cross apply (Select Value as InvtrFldValue FROM STRING_SPLIT(Inventor, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(InvtrFldValue)
			FOR rn IN([1],[2],[3])  
		) as pvt) src) as list 
		Where len(trim(LastName)) > 25 or len(trim(FirstName)) > 25 or len(trim(MiddleInitial)) > 25
	   
	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 3',12,1)
			 Return
	    End		      

		--Select CaseNumber, [1] AS LastName,[2] AS FirstName,[3] AS MiddleInitial From 
		--(
		--	Select CaseNumber, list2.Inventor,InvtrFldValue,OrderOfEntry,
		--		Row_Number() Over(Partition By list.CaseNumber,Inventor Order By (Select NULL)) as rn
		--	From
		--	(Select CaseNumber,Inventors,Row_Number() Over (Partition By CaseNumber,Inventors Order By RowNo) as RowNum From  #tmpDataImportList Where Inventors is not null) list
		--	Cross apply (Select ROW_NUMBER() OVER(ORDER BY (SELECT 1)) as OrderOfEntry, Value as Inventor FROM STRING_SPLIT(list.Inventors, '`')) list2
		--	Cross apply (Select Value as InvtrFldValue FROM STRING_SPLIT(Inventor, '~')) list3
		--	Where list.RowNum=1 
		--) Asgmt Pivot(
		--	MAX(InvtrFldValue)
		--	FOR rn IN([1],[2],[3])  
		--) as pvt Order By CaseNumber,OrderOfEntry


		Insert Into @Inventor(CaseNumber,LastName,FirstName,MiddleInitial,OrderOfEntry)		   
		Select  CaseNumber, LastName,FirstName,MiddleInitial,OrderOfEntry From 
		(Select CaseNumber, [1] AS LastName,[2] AS FirstName,[3] AS MiddleInitial,OrderOfEntry From 
		(
			Select CaseNumber, list2.Inventor,InvtrFldValue,OrderOfEntry,
				Row_Number() Over(Partition By list.CaseNumber,Inventor Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Inventors,Row_Number() Over (Partition By CaseNumber,Inventors Order By RowNo) as RowNum From  #tmpDataImportList Where Inventors is not null) list
			Cross apply (Select ROW_NUMBER() OVER(ORDER BY (SELECT 1)) as OrderOfEntry, Value as Inventor FROM STRING_SPLIT(list.Inventors, '`')) list2
			Cross apply (Select Value as InvtrFldValue FROM STRING_SPLIT(Inventor, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(InvtrFldValue)
			FOR rn IN([1],[2],[3])  
		) as pvt) src Order By CaseNumber,OrderOfEntry


		Update @Inventor Set LastName = RTrim(LTrim(LastName)), FirstName=RTrim(LTrim(FirstName)),MiddleInitial=RTrim(LTrim(MiddleInitial))
		Delete from @Inventor Where isnull(LastName,'')='' and isnull(FirstName,'')='' and isnull(MiddleInitial,'')=''

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 4',12,1)
			 Return
	   End

	   --keyword length
  	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
       Select Distinct @ImportId,2, FormatMessage('Keyword has a max length limit of 50: %s',Keyword), listRowNo+1 From 
	   (Select listKwds.Keyword,listRowNo From
	       (Select Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and len(keyword) > 50) keywords 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, Count(*) as DupeCount Into #tmpDataImportActionDupes From #tmpDataImportList 
			 Group By CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ActionType, tmp.ActionDue, tmp.ActionBaseDate, tmp.ActionDueDate, list.RowNo Into #dupes From #tmpDataImportActionDupes tmp Inner Join #tmpDataImportList list 
		  On tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and tmp.SubCase_=list.SubCase_ and isnull(tmp.ActionType,'')=isnull(list.ActionType,'') and isnull(tmp.ActionBaseDate,'1/1/1900')=isnull(list.ActionBaseDate,'1/1/1900')
		  and isnull(tmp.ActionDue,'')=isnull(list.ActionDue,'') and isnull(tmp.ActionDueDate,'1/1/1900')=isnull(list.ActionDueDate,'1/1/1900')

	   If (@IgnoreDupes=0) 
	   Begin
	  
		  If Exists(Select 1 From #tmpDataImportActionDupes) 
		  Begin
			  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,ActionType, ActionDue, 
					 Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end), dupes.RowNo+1 
			  From  (Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate, ActionDueDate, RowNo From #dupes dupe Where Not Exists(Select 1 From
					   (Select CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate, Min(RowNo) As MinRowNo From #dupes group by CaseNumber,Country,SubCase_,ActionType, ActionDue, ActionBaseDate,ActionDueDate) noDupe
					   Where dupe.CaseNumber=noDupe.CaseNumber and dupe.Country=noDupe.Country and dupe.SubCase_=noDupe.SubCase_ and dupe.ActionType=noDupe.ActionType 
					   and dupe.ActionBaseDate=noDupe.ActionBaseDate and dupe.RowNo=noDupe.MinRowNo)) dupes
		  End

		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s, %s',CaseNumber,Country,SubCase_,ActionType, ActionDue,
                    Case When ActionBaseDate is null then '' else Replace(Convert(Char(11), ActionBaseDate, 113),' ', '-') end,
					 Case When ActionDueDate is null then '' else Replace(Convert(Char(11), ActionDueDate, 113),' ', '-') end),RowNo+1 From #tmpDataImportList list
              Where Exists(Select 1 From (Select ca.CaseNumber,ca.Country, ca.SubCase,ad.ActionType, ad.BaseDate, dd.ActionDue, dd.DueDate  From tblPatCountryApplication ca
					 Inner Join tblPatActionDue ad On ca.AppId=ad.AppId Inner Join tblPatDueDate dd on dd.ActId=ad.ActId) existing Where existing.CaseNumber=list.CaseNumber and existing.Country=list.Country
					 And existing.SubCase=list.SubCase_ And existing.ActionType=list.ActionType and existing.BaseDate=list.ActionBaseDate 
					 And existing.ActionDue=list.ActionDue and existing.DueDate=list.ActionDueDate)

		  If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
	     
	   End

	   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   -- auto add aux tables
	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney1Code,Attorney1Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney1Code,'') <> '' and isnull(Attorney1Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney1Code)
	   
	    Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney2Code,Attorney2Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney2Code,'') <> '' and isnull(Attorney2Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney2Code)
	   
	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney3Code,Attorney3Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney3Code,'') <> '' and isnull(Attorney3Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney3Code)

       Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney4Code,Attorney4Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney4Code,'') <> '' and isnull(Attorney4Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney4Code)

       Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Name,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') <> '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)

	   Insert Into tblAttorney(Attorney,AttorneyName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct Attorney5Code,Attorney5Code,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(Attorney5Code,'') <> '' and isnull(Attorney5Name,'') = '' And Not Exists(Select 1 From tblAttorney Where Attorney=Attorney5Code)


       Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select ClientCode,ClientName,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select ClientCode, Min(ClientName) as ClientName From #tmpDataImportList  Group By  ClientCode) entity            
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') <> '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblClient(Client,ClientName,ClientPaidThruCPi, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct ClientCode,ClientCode,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(ClientCode,'') <> '' and isnull(ClientName,'') = '' And Not Exists(Select 1 From tblClient Where Client=ClientCode)

	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select AgentCode,AgentName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	   From (Select AgentCode, Min(AgentName) as AgentName From #tmpDataImportList  Group By  AgentCode) entity            
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') <> '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)
       
	   Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct AgentCode,AgentCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(AgentCode,'') <> '' And isnull(AgentName,'') = '' And Not Exists(Select 1 From tblAgent Where Agent=AgentCode)

	   Insert Into tblOwner([Owner],OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select OwnerCode,OwnerName,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
	      From (Select OwnerCode, Min(OwnerName) as OwnerName From #tmpDataImportList  Group By  OwnerCode) entity            
			  Where isnull(OwnerCode,'') <> '' and isnull(OwnerName,'') <> '' And Not Exists(Select 1 From tblOwner Where [Owner]=OwnerCode)

  	   Insert Into tblOwner([Owner],OwnerName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct OwnerCode,OwnerCode,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList 
			  Where isnull(OwnerCode,'') <> '' and isnull(OwnerName,'') = '' And Not Exists(Select 1 From tblOwner Where [Owner]=OwnerCode)

       Insert Into tblPatInventor(LastName,FirstName,MiddleInitial, CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
	   Select Distinct LastName,FirstName,MiddleInitial,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Inventor invtr
			  Where Not Exists(Select 1 From tblPatInventor iv Where iv.Inventor=invtr.Inventor)
			  --((LastName is not null and LastName <> '') or (FirstName is not null and FirstName <> '')) And Not Exists(Select 1 From tblPatInventor iv Where isnull(iv.LastName,'')=isnull(invtr.LastName,'') 
			  --        and isnull(iv.FirstName,'')=isnull(invtr.FirstName,'') and isnull(iv.MiddleInitial,'')=isnull(invtr.MiddleInitial,''))
     
	   Insert Into tblPatDisclosureStatus(DisclosureStatus,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Select Distinct DisclosureStatus,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList list
			  Where DisclosureStatus is not null and DisclosureStatus <> '' And Not Exists(Select 1 From tblPatDisclosureStatus ds Where ds.DisclosureStatus=list.DisclosureStatus)

	   Insert Into tblPatInvention(CaseNumber,InvTitle,ClientID,Attorney1ID,Attorney2ID,Attorney3ID,Attorney4ID,Attorney5ID,DisclosureStatus,DisclosureDate,InvMatterNumber, FamilyNumber, RespOffice, CreatedBy, UpdatedBy, DateCreated,LastUpdate)
		   Select CaseNumber,ApplicationTitle,cl.ClientId,atty1.AttorneyId,atty2.AttorneyId,atty3.AttorneyId,atty4.AttorneyId,atty5.AttorneyId,IsNull(DisclosureStatus,'Open'),DisclosureDate,MatterNumber, FamilyNumber, RespOffice, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
		   (Select *,Row_Number() Over (Partition By CaseNumber Order By RowNo) as RowNum From #tmpDataImportList) inv 
		   Left Join tblClient cl on cl.Client=inv.ClientCode
		   Left Join tblAttorney atty1 on atty1.Attorney=inv.Attorney1Code
		   Left Join tblAttorney atty2 on atty2.Attorney=inv.Attorney2Code
		   Left Join tblAttorney atty3 on atty3.Attorney=inv.Attorney3Code
  		   Left Join tblAttorney atty4 on atty4.Attorney=inv.Attorney4Code
		   Left Join tblAttorney atty5 on atty5.Attorney=inv.Attorney5Code
		   Where inv.RowNum=1 And Not Exists(Select 1 From tblPatInvention Where CaseNumber=inv.CaseNumber)


       Insert Into tblPatPriority(InvId,AppNumber,CaseType,Country,FilDate, ParentAppId, CreatedBy,UpdatedBy, DateCreated,LastUpdate)
           Select  inv.InvId,prio.PriorityNumber,prio.PriorityCaseType,prio.PriorityCountry,prio.PriorityDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
		   (Select CaseNumber,PriorityCountry,PriorityCaseType,PriorityNumber,PriorityDate,
		           Row_Number() Over (Partition By CaseNumber,PriorityCountry,PriorityCaseType,PriorityNumber,PriorityDate Order By RowNo) as RowNum From #tmpDataImportList
				   Where PriorityNumber is not null or PriorityCountry is not null or PriorityDate is not null) prio 
  			Inner Join tblPatInvention inv on inv.CaseNumber=prio.CaseNumber
		   Where prio.RowNum=1 And Not Exists(Select 1 From tblPatPriority Where InvId=inv.InvId and isnull(Country,'')=isnull(prio.PriorityCountry,'') and isnull(CaseType,'')=isnull(prio.PriorityCaseType,'')
		       and isnull(AppNumber,'')=isnull(prio.PriorityNumber,'') and FilDate=prio.PriorityDate)

	   Insert Into tblPatOwnerInv(InvId,OwnerID,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select inv.InvId,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,OwnerCode,Row_Number() Over (Partition By CaseNumber,OwnerCode Order By RowNo) as RowNum From #tmpDataImportList Where OwnerCode is not null) list
		  	Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatOwnerInv Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatOwnerInv Where InvId=inv.InvId and OwnerId=ow.OwnerId)   

	   Insert Into tblPatInventorInv(InvId,InventorID,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select inv.InvId,invtr.InventorID, list.OrderOfEntry,@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Inventor list
	   --Select inv.InvId,invtr.InventorID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Inventor list
	        Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Inner Join tblPatInventor invtr on isnull(list.LastName,'')=isnull(invtr.LastName,'') and isnull(list.FirstName,'')=isnull(invtr.FirstName,'') and isnull(list.MiddleInitial,'')=isnull(invtr.MiddleInitial,'')
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatInventorInv Where invid=inv.invId) currentMax           
		   Where Not Exists(Select 1 From tblPatInventorInv Where InvId=inv.InvId and InventorId=invtr.InventorID)   

       Insert Into tblPatAbstract(InvId,Abstract,[Language], OrderOfEntry,IsDefault, CreatedBy,UpdatedBy, DateCreated,LastUpdate)
           Select inv.InvId,list.Abstract, 'English' as [Language],1, 0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
		   (Select CaseNumber,Abstract,  Row_Number() Over (Partition By CaseNumber Order By RowNo) as RowNum From #tmpDataImportList Where Abstract is not null) list
  			Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatAbstract Where InvId=inv.InvId and [Language]='English')

	   Insert Into tblPatKeyword(InvId,Keyword,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select inv.InvId,left(listKwds.Keyword,50), Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,Keywords,Row_Number() Over (Partition By CaseNumber,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
		  	Inner Join tblPatInvention inv on inv.CaseNumber=list.CaseNumber
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatKeyword Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and Not Exists(Select 1 From tblPatKeyword Where InvId=inv.InvId and Keyword=listKwds.Keyword)   

       Declare @AppIds as TVP_RecId
       Insert Into dbo.tblPatCountryApplication
           (InvId,CaseNumber,Country,SubCase,CaseType,AgentID,AgentRef,ApplicationStatus,ParentAppNumber,ParentFilDate,
            ParentPatNumber,ParentIssDate,PCTNumber,PCTDate,AppNumber,FilDate,PubNumber,PubDate,PatNumber,IssDate,ExpDate,PatentTermAdj,
			AppTitle, AppClientRef,Remarks,Claim,TaxSchedule, RespOffice, OldCaseNumber, ConfirmationNumber, CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.AppId Into @AppIds          
           Select inv.InvID, ca.CaseNumber,ca.Country,ca.SubCase_,ca.CaseType,ag.AgentID,ca.AgentReference,ca.ApplicationStatus,ca.ParentApplicationNumber,
		          ca.ParentFilingDate,ca.ParentPatentNumber,ca.ParentIssueDate,ca.PCTNumber,ca.PCTDate,ca.ApplicationNumber,ca.FilingDate,ca.PublicationNumber,ca.PublicationDate,
                  ca.PatentNumber,ca.IssueDate,ca.ExpirationDate,isnull(ca.PatentTermAdjustment,0), ca.ApplicationTitle,ca.ClientReferenceNo,
            ca.ApplicationRemarks,0, ca.TaxSchedule, ca.RespOffice, ca.OldCaseNumber, ca.ConfirmationNumber, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
		    (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) ca
			Inner Join tblPatInvention inv on inv.CaseNumber=ca.CaseNumber
		    Left Join tblAgent ag on ag.Agent=ca.AgentCode
			Where ca.RowNum=1 And Not Exists(Select 1 From tblPatCountryApplication Where CaseNumber=ca.CaseNumber and Country=ca.Country and SubCase=ca.SubCase_)
       
	   Set @CtryAppRowCount=@@RowCount
		
    
	   If @GenCountryLaw=1 
       Begin

	      If @ActiveOnly=1
		     Delete Ids From @AppIds Ids Where Not 
			       Exists(Select 1 From tblPatCountryApplication ca Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus Where ca.AppId=Ids.Id and st.ActiveSwitch=1)

		  If Exists(Select 1 From @AppIds)
		  Begin
		     Declare	@IsChgFilDate as bit=1, 
						@IsChgPubDate as bit=1, 
						@IsChgIssDate as bit=1,
						@IsChgParentFilDate as bit =1, 
						@IsChgParentIssDate as bit =1, 
						@IsChgPCTDate as bit =1, 
						@IsChgPriorityDate as bit=1
		
				exec procPatCL_CalcActions @AppIds=@AppIds,
						@IsChgCaseType=0, @IsChgFilDate=@IsChgFilDate, @IsChgPubDate=@IsChgPubDate, @IsChgIssDate=@IsChgIssDate,
						@IsChgParentFilDate=@IsChgParentFilDate, @IsChgParentIssDate=@IsChgParentIssDate, @IsChgPCTDate=@IsChgPCTDate, @IsChgPriorityDate=@IsChgPriorityDate,
						@DueDateCutOff = @DueDateCutOff,  @UpdatedBy = @CreatedBy
          End
	   End

	   Declare @ActIds as TVP_RecId
	   Insert Into tblPatActionDue
	       (AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.ActId Into @ActIds          
		   Select ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,actDue.ActionType,actDue.ActionBaseDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
			(Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionBaseDate Order By RowNo) as RowNum From #tmpDataImportList) actDue
			Inner Join tblPatCountryApplication ca on ca.CaseNumber=actDue.CaseNumber and ca.Country=actDue.Country and  ca.SubCase=actDue.SubCase_
			Where actDue.ActionType is not null and actDue.ActionBaseDate is not null and 
			actDue.RowNum=1 And Not Exists(Select 1 From tblPatActionDue Where CaseNumber=actDue.CaseNumber and Country=actDue.Country and SubCase=actDue.SubCase_ 
			      And ActionType=actDue.ActionType and BaseDate=actDue.ActionBaseDate)
       Set @RowCount=@@RowCount

       Insert Into tblPatDueDate
	       (ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
		   Select actDues.ActId,case when list.ActionDue > '' then list.ActionDue else actDues.ActionType end,list.ActionDueDate,list.ActionIndicator, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @ActIds ids Inner Join tblPatActionDue actDues On actDues.ActId=ids.Id
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionDue,ActionBaseDate,ActionDueDate Order By RowNo) as RowNum From #tmpDataImportList) list
			On list.CaseNumber=actDues.CaseNumber and list.Country=actDues.Country and list.SubCase_=actDues.SubCase and 
			   list.ActionType=actDues.ActionType and list.ActionBaseDate=actDues.BaseDate
			Where list.RowNum=1 

       Insert Into tblPatAssignmentHistory(AppId,AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, CreatedBy,UpdatedBy,DateCreated,LastUpdate)		   
		Select ca.AppID, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @AssignmentHistory src
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and  ca.SubCase=src.SubCase
		Where Not Exists(Select 1 From tblPatAssignmentHistory Where AppId=ca.AppId and AssignmentFrom=src.AssignmentFrom and AssignmentTo=src.AssignmentTo 
			      And AssignmentDate=src.AssignmentDate and Reel=src.Reel and Frame=src.Frame)
				   
		--Update tblDataImportHistory Set NoOfRecordsImported=case when @RowCount > 0 then @RowCount else @CtryAppRowCount end,Status='Imported',Error='' Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@CtryAppRowCount,Status='Imported',Error='' Where ImportId=@ImportId
	    Commit Tran
		
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()

        Declare @lineNumber varchar(10)
        Set @lineNumber = isnull(error_line(),'')

		Declare @procedureName varchar(100)
        Set @procedureName = isnull(error_procedure(),'')

        Declare @msg varchar(max)
        Set @msg = 'Error in procedure ' + @procedureName + ' at line ' + @lineNumber + '. Message: ' + @error

		if not exists(select 1 from @tmpError)
		   Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
		   values(@ImportId,99,@msg,0)

		Update tblDataImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch
End
go
/* ronald 20240417 end*/

/* yi 20240419 */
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
						 convert(varchar,getdate(),23) as CurrentDate, @RegistrationNumber as RegistrationNumber,'/' + @SignatoryName + '/' as AttorneySignature
                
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
GO
/* yi 20240419 end */

/* jay 04/19/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-04-19'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 04/19/2024 end */