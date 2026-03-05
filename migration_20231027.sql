/* ronald 10/24/2023*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocumentRequired' AND Object_ID = Object_ID(N'dbo.tblDeDocketInstruction'))
BEGIN
    ALTER TABLE tblDeDocketInstruction
	ADD  DocumentRequired bit not null default 0
END
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocFile' AND Object_ID = Object_ID(N'dbo.tblPatDueDateDeDocket'))
BEGIN
    ALTER TABLE tblPatDueDateDeDocket
	ADD  DocFile nvarchar(255),FileId int

END

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocFile' AND Object_ID = Object_ID(N'dbo.tblTmkDueDateDeDocket'))
BEGIN
    ALTER TABLE tblTmkDueDateDeDocket
	ADD  DocFile nvarchar(255),FileId int

END

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocFile' AND Object_ID = Object_ID(N'dbo.tblGMDueDateDeDocket'))
BEGIN
    ALTER TABLE tblGMDueDateDeDocket
	ADD  DocFile nvarchar(255),FileId int

END
go

ALTER View [dbo].[vwPatDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblPatDueDateDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null
GO

ALTER View [dbo].[vwTmkDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblTmkDueDateDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null

GO

ALTER View [dbo].[vwGMDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblGMDueDateDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null

GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DriveItemId' AND Object_ID = Object_ID(N'dbo.tblPatDueDateDeDocket'))
BEGIN
    ALTER TABLE tblPatDueDateDeDocket
	ADD  DriveItemId nvarchar(255)

END

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DriveItemId' AND Object_ID = Object_ID(N'dbo.tblTmkDueDateDeDocket'))
BEGIN
    ALTER TABLE tblTmkDueDateDeDocket
	ADD  DriveItemId nvarchar(255)

END

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DriveItemId' AND Object_ID = Object_ID(N'dbo.tblGMDueDateDeDocket'))
BEGIN
    ALTER TABLE tblGMDueDateDeDocket
	ADD  DriveItemId nvarchar(255)
END
go

ALTER View [dbo].[vwPatDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,DriveItemId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblPatDueDateDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null
GO

ALTER View [dbo].[vwTmkDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,DriveItemId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblTmkDueDateDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null

GO

ALTER View [dbo].[vwGMDeDocketOutstanding]
As 
Select DeDocketId
      ,DDId
      ,Instruction
      ,Remarks as DeDocketRemarks
      ,InstructedBy
      ,InstructionDate
      ,InstructionCompleted
      ,CompletedBy
      ,CompletedDate
	  ,DocFile
	  ,FileId
	  ,DriveItemId
	  ,CreatedBy
	  ,UpdatedBy
	  ,DateCreated
	  ,LastUpdate
	  ,tStamp
  From tblGMDueDateDeDocket Where InstructionCompleted=0 Or InstructionCompleted is Null

GO

/* ronald 10/24/2023 end*/

/* ty 20231026 */
IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DownloadLink'
          AND Object_ID = Object_ID(N'dbo.tblPatIDSDownloadWebSvc'))
BEGIN
    ALTER TABLE tblPatIDSDownloadWebSvc
	ADD [DownloadLink] [nvarchar](255) NULL
END
GO


IF NOT EXISTS (SELECT 1 FROM tblCPiWidgets WHERE ViewName = '_AmsPrepaidClientsWithInstructions' AND RepositoryMethodName = 'PrepaidClientsWithInstructions')
BEGIN
	INSERT INTO tblCPiWidgets (Title, ViewName, RepositoryMethodName, SeriesColors, IsEnabled, Icon, CanExpand, Template, RepositoryClassName, RepositoryReturnType, [Policy], [Settings], [LabelTemplate], [TooltipTemplate], [ExportViewModel], [SystemType], [CanExport], [SystemCategory], [CanDrillDown], [CanExportPpt], [CanEmail], [CanEditTitle])
	VALUES ('Prepaid Clients with Instructions', '_AmsPrepaidClientsWithInstructions', 'PrepaidClientsWithInstructions', null, 1, 'far fa-chart-line', 1, null, 'IAMSWidgetDataService', null, 'RegularUserAMS', null, null, null, 'AmsCaseListExportViewModel', 'LAWFIRM', 0, 'AMS', 0, 0, 0, 1)
END
GO
/* ty 20231026 */


/* jay 10/27/2023 begin */
If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='AMS' AND OptionSubKey='HasReminderPreview'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('AMS', 'HasReminderPreview', 'no', 'yes/no - Enable Reminder Preview')
Else
	UPDATE tblPubOptions
	SET OptionValue = 'no'
	WHERE OptionKey='AMS' AND OptionSubKey='HasReminderPreview'

If(DB_NAME() = 'R10v2Test')
	UPDATE tblPubOptions
	SET OptionValue = 'yes'
	WHERE OptionKey='AMS' AND OptionSubKey='HasReminderPreview'

GO


DECLARE @ReleaseDate varchar(10) = '2023-10-27'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 10/27/2023 end */