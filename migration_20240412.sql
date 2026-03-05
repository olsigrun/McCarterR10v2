/* ty 20240410 */
UPDATE tblPatCountry
SET Latitude = 48.137154, Longitude = 11.576124, UpdatedBy = 'LawUpdate', LastUpdate = GETDATE()
WHERE Country = 'UP'
GO


update tblCPiWidgets
set [Template] = '<div class=''cal-date-md''><div class=''month #= IsPastDue == 1 ? ''past-due-month'' : '''' #''>#:kendo.toString(DueDate,''MMM'')#</div><div class=''day''>#:kendo.toString(DueDate,''dd'')#</div></div><div class=''name ellipsis''><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#: kendo.htmlEncode(Action) #</a></div><div style=''font-weight:500;'' class=''small''>#:kendo.htmlEncode(CaseNumber)# #=Country == null ? '''' : kendo.htmlEncode(Country)# #=SubCase == null ? '''' : kendo.htmlEncode(SubCase)#</div><div class=''title small ellipsis''>#:kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Action Due Remarks: #= Remarks == null ? '''' : kendo.htmlEncode(Remarks)#</div>'
where ViewName = '_CaseList' and RepositoryMethodName = 'UpcomingDueDates'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex  justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# #= Country == null ? '''' : kendo.htmlEncode(Country)# #= SubCase == null ? '''' : kendo.htmlEncode(SubCase)# </a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Renewal Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div>'
where ViewName = '_TmkCaseList' and RepositoryMethodName = 'RenewalTrademarks'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)#</a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div>'
where ViewName = '_PatCaseList' and RepositoryMethodName = 'InactiveInventionWithActiveApp'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# #= Country == null ? '''' : kendo.htmlEncode(Country)# #= SubCase == null ? '''' : kendo.htmlEncode(SubCase)#</a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''name d-flex justify-content-between''>#= Action == null ? ''&nbsp;'' : kendo.htmlEncode(Action)#</div>'
where ViewName = '_PatLatestPTOTransactionHistory' and RepositoryMethodName = 'LatestPTOTransactionHistory'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex  justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Disclosure Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div>'
where ViewName = '_DmsCaseList' and RepositoryMethodName = 'DraftDisclosures'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span><span class=''tickler-patent-score badge #= IsNew >= 1 && IsNew <= 30 ? ''within30'' : IsNew >= 31 && IsNew <= 60 ? ''within60'' : IsNew > 60 ? ''beyond60'' : ''d-none'' #'' title=''New''>#=IsNew#</span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Submitted Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div>'
where ViewName = '_DmsCaseList' and RepositoryMethodName = 'SubmittedDisclosures'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex  justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Date Requested: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div>'
where ViewName = '_TmcCaseList' and RepositoryMethodName = 'DraftRequests'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span><span class=''badge badge-pill badge-warning #= IsNew >= 1 && IsNew <= 30 ? ''within30'' : IsNew >= 31 && IsNew <= 60 ? ''within60'' : IsNew > 60 ? ''beyond60'' : ''d-none'' #'' title=''New''>#=IsNew#</span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Submitted Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div></div><div class=''title small ellipsis''>Status: #= Status == null ? ''&nbsp;'' : kendo.htmlEncode(Status)#</div>'
where ViewName = '_TmcCaseList' and RepositoryMethodName = 'SubmittedRequests'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# #= Country == null ? '''' : kendo.htmlEncode(Country)# #= SubCase == null ? '''' : kendo.htmlEncode(SubCase)#</a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''name d-flex justify-content-between''>#= Action == null ? ''&nbsp;'' : kendo.htmlEncode(Action)#</div>'
where ViewName = '_TmkLatestPTOAction' and RepositoryMethodName = 'LatestPTOActionDownload'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Date Requested: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div>'
where ViewName = '_PacCaseList' and RepositoryMethodName = 'DraftRequests'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span><span class=''badge badge-pill badge-warning #= IsNew >= 1 && IsNew <= 30 ? ''within30'' : IsNew >= 31 && IsNew <= 60 ? ''within60'' : IsNew > 60 ? ''beyond60'' : ''d-none'' #'' title=''New''>#=IsNew#</span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Submitted Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div></div><div class=''title small ellipsis''>Status: #= Status == null ? ''&nbsp;'' : kendo.htmlEncode(Status)#</div>'
where ViewName = '_PacCaseList' and RepositoryMethodName = 'SubmittedRequests'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Submitted Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div>'
where ViewName = '_DmsCaseList' and RepositoryMethodName = 'DisclosuresUnderReview'
go

update tblCPiWidgets
set [Template] = '<div class=''name d-flex justify-content-between''><span><a target=''_blank'' href=''./#:System#/#:IdType#/detail/#:Id#''>#:kendo.htmlEncode(CaseNumber)# </a></span></div><div class=''title small ellipsis''>#= Title == null ? ''&nbsp;'' : kendo.htmlEncode(Title)#</div><div class=''title small ellipsis''>Disclosure Date: #= DueDate == null ? '''' : kendo.format(''{0:dd-MMM-yyyy}'', DueDate)#</div><div class=''title small ellipsis''>Inventor(s): #= Remarks == null ? '''' : kendo.htmlEncode(Remarks)#</div>'
where ViewName = '_DmsCaseList' and RepositoryMethodName = 'DisclosuresNeedSignature'
go

/****** Object:  View [dbo].[_dq_tblPatActionDue]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue]
AS
SELECT ad.* From dbo.tblPatActionDue ad
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_agent]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_agent]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_agent f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_agent_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_agent_RO]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_agent_RO f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_attorney]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_attorney]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_attorney f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_attorney_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_attorney_RO]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_attorney_RO f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_client]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_client]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_client f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_client_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_client_RO]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_client_RO f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_inventor]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_inventor]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_inventor f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_inventor_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_inventor_RO]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_inventor_RO f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_owner]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_owner]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_owner f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_owner_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_owner_RO]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_owner_RO f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblPatActionDue_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblPatActionDue_RO]
AS
SELECT ad.* From dbo.tblPatActionDue ad inner join _filter_ctryapp_RO f on ad.AppId = f.AppId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue]
AS
SELECT ad.* From dbo.tblTmkActionDue ad
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_agent]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_agent]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_agent f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_agent_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_agent_RO]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_agent_RO f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_attorney]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_attorney]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_attorney f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_attorney_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_attorney_RO]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_attorney_RO f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_client]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_client]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_client f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_client_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_client_RO]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_client_RO f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_owner]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_owner]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_owner f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_owner_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_owner_RO]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_owner_RO f on ad.TmkId = f.TmkId
GO
/****** Object:  View [dbo].[_dq_tblTmkActionDue_RO]    Script Date: 4/10/2024 5:01:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER VIEW [dbo].[_dq_tblTmkActionDue_RO]
AS
SELECT ad.* From dbo.tblTmkActionDue ad inner join _filter_tmk_RO f on ad.TmkId = f.TmkId
GO


/****** Object:  Table [dbo].[tblPatEPOMailLog]    Script Date: 4/12/2024 9:04:57 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatEPOMailLog]') AND type in (N'U'))
DROP TABLE [dbo].[tblPatEPOMailLog]
GO

/****** Object:  Table [dbo].[tblPatEPOMailLog]    Script Date: 4/12/2024 9:04:57 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatEPOMailLog](
	[EntityId] [int] IDENTITY(1,1) NOT NULL,
	[LogId] [int] NULL,
	[AppId] [int] NOT NULL,
	[SearchStr] [nvarchar](50) NOT NULL,
	[SearchField] [nvarchar](20) NULL,
	[CommunicationId] [nvarchar](150) NOT NULL,
	[DocId] [nvarchar](max) NOT NULL,
	[DispatchDate] [datetime2](7) NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblPatEPOMailLog] PRIMARY KEY CLUSTERED 
(
	[EntityId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatEPOMailLog] ADD  CONSTRAINT [DF_tblPatEPOMailLog_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatEPOMailLog] ADD  CONSTRAINT [DF_tblPatEPOMailLog_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO
/* ty 20240410 */


/* ronald 20240411*/
CREATE OR ALTER  PROCEDURE [dbo].[procPL_SaveUS_Claims]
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

  
End
go
/* ronald 20240411 end */



/* jay 04/12/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-04-12'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 04/12/2024 end */