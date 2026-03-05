/* Yi 11/6/2023 */
IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField9 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField10 [bit]
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField9 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField10 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField11'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField11 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField12'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField12 [bit] NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField9 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField10 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField11'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField11 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField12'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField12 [bit] NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField9 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField10 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField11'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField11 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField12'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField12 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField13'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField13 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField14'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField14 [bit] NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField15'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField15 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField11')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField11', 'Label 11', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 11)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField12')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField12', 'Label 12', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 12)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField11')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField11', 'Label 11', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 11)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField12')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField12', 'Label 12', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 12)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField11')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField11', 'Label 11', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 11)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField12')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField12', 'Label 12', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 12)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField13')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField13', 'Label 13', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 13)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField14')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField14', 'Label 14', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 14)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField15')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField15', 'Label 15', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 15)
GO
/* Yi 11/6/2023 end */

/* jay 11/06/2023 begin */
If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='AMS' AND OptionSubKey='IsSendToCPiAPIOn'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('AMS', 'IsSendToCPiAPIOn', 'no', 'yes/no - Enable Send To CPI API?')
Else
	UPDATE tblPubOptions
	SET OptionValue = 'no'
	WHERE OptionKey='AMS' AND OptionSubKey='IsSendToCPiAPIOn'

If(DB_NAME() = 'R10v2Test')
	UPDATE tblPubOptions
	SET OptionValue = 'yes'
	WHERE OptionKey='AMS' AND OptionSubKey='IsSendToCPiAPIOn'

GO

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='PMS' AND OptionSubKey='IsPushAPIOn'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('PMS', 'IsPushAPIOn', 'no', 'yes/no - Enable API endpoints for pushing data?')
Else
	UPDATE tblPubOptions
	SET OptionValue = 'no'
	WHERE OptionKey='PMS' AND OptionSubKey='IsPushAPIOn'

If(DB_NAME() = 'R10v2Test')
	UPDATE tblPubOptions
	SET OptionValue = 'yes'
	WHERE OptionKey='PMS' AND OptionSubKey='IsPushAPIOn'

GO

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='TMS' AND OptionSubKey='IsPushAPIOn'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('TMS', 'IsPushAPIOn', 'no', 'yes/no - Enable API endpoints for pushing data?')
Else
	UPDATE tblPubOptions
	SET OptionValue = 'no'
	WHERE OptionKey='TMS' AND OptionSubKey='IsPushAPIOn'

If(DB_NAME() = 'R10v2Test')
	UPDATE tblPubOptions
	SET OptionValue = 'yes'
	WHERE OptionKey='TMS' AND OptionSubKey='IsPushAPIOn'

GO

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='GMS' AND OptionSubKey='IsPushAPIOn'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('GMS', 'IsPushAPIOn', 'no', 'yes/no - Enable API endpoints for pushing data?')
Else
	UPDATE tblPubOptions
	SET OptionValue = 'no'
	WHERE OptionKey='GMS' AND OptionSubKey='IsPushAPIOn'

If(DB_NAME() = 'R10v2Test')
	UPDATE tblPubOptions
	SET OptionValue = 'yes'
	WHERE OptionKey='GMS' AND OptionSubKey='IsPushAPIOn'

GO
/* jay 11/06/2023 end */

/* ty 20231106 */

/****** Object:  Table [dbo].[tblDocResponsible]    Script Date: 11/3/2023 10:44:27 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDocResponsible]') AND type in (N'U'))
DROP TABLE [dbo].[tblDocResponsible]
GO

/****** Object:  Table [dbo].[tblDocResponsible]    Script Date: 11/3/2023 10:44:27 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblDocResponsible](
	[RespId] [int] IDENTITY(1,1) NOT NULL,
	[DocId] [int] NULL,
	[SPFileId] [int] NULL,
	[UserId] [nvarchar](444) NULL,
	[GroupId] [int] NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
 CONSTRAINT [PK_tblDocResponsible] PRIMARY KEY NONCLUSTERED 
(
	[RespId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [IX_tblDocResponsible_Unique] UNIQUE CLUSTERED 
(
	[DocId] ASC,
	[SPFileId] ASC,
	[UserId] ASC,
	[GroupId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblDocResponsible] ADD  CONSTRAINT [DF_tblDocResponsible_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblDocResponsible] ADD  CONSTRAINT [DF_tblDocResponsible_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblDocResponsible]  WITH CHECK ADD  CONSTRAINT [FK_tblDocResponsible_tblDocDocument] FOREIGN KEY([DocId])
REFERENCES [dbo].[tblDocDocument] ([DocId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblDocResponsible] CHECK CONSTRAINT [FK_tblDocResponsible_tblDocDocument]
GO

ALTER TABLE [dbo].[tblDocResponsible]  WITH CHECK ADD  CONSTRAINT [FK_tblDocResponsible_tblSharePointFile] FOREIGN KEY([SPFileId])
REFERENCES [dbo].[tblSharePointFile] ([SPFileId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblDocResponsible] CHECK CONSTRAINT [FK_tblDocResponsible_tblSharePointFile]
GO



/****** Object:  Table [dbo].[tblAddLog]    Script Date: 11/3/2023 2:20:14 PM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblAddLog]') AND type in (N'U'))
DROP TABLE [dbo].[tblAddLog]
GO

/****** Object:  Table [dbo].[tblAddLog]    Script Date: 11/3/2023 2:20:14 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblAddLog](
	[AddLogId] [int] IDENTITY(1,1) NOT NULL,
	[SystemType] [nvarchar](15) NULL,
	[DataKey] [nvarchar](20) NULL,
	[DataKeyValue] [int] NULL,
	[AddedBy] [nvarchar](100) NULL,
	[DateAdded] [datetime2](7) NULL,
	[Record] [nvarchar](max) NULL,
 CONSTRAINT [PK_tblAddLog] PRIMARY KEY CLUSTERED 
(
	[AddLogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

SET ANSI_PADDING ON
GO

/****** Object:  Index [IX_tblAddLog]    Script Date: 11/3/2023 2:20:35 PM ******/
CREATE NONCLUSTERED INDEX [IX_tblAddLog] ON [dbo].[tblAddLog]
(
	[SystemType] ASC,
	[DataKey] ASC,
	[DataKeyValue] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO



IF EXISTS (SELECT * FROM sys.objects WHERE [name] = N'tblDocDocument_LogResp_Update' AND [type] = 'TR')
BEGIN
      DROP TRIGGER [dbo].[tblDocDocument_LogResp_Update]
END
GO


IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'UserId'
          AND Object_ID = Object_ID(N'dbo.tblDocDocument'))
BEGIN
    ALTER TABLE tblDocDocument
	DROP COLUMN [UserId], [GroupId]
END
GO



IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDeleteLog]') AND type in (N'U'))
BEGIN
	ALTER TABLE tblDeleteLog
	ALTER COLUMN [SystemType] [nvarchar](15) NULL
END
GO



/****** Object:  View [dbo].[vwQE_Pat_CountryAppDocResponsible]    Script Date: 11/6/2023 1:37:51 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER     VIEW  [dbo].[vwQE_Pat_CountryAppDocResponsible]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as AppId, doc.DocId, ctryapp.CaseNumber, ctryapp.Country, ctry.CountryName, ctryapp.SubCase, ctryapp.CaseType, 
                      ctryapp.ApplicationStatus, ctryapp.ApplicationStatusDate, inv.InvTitle, ctryapp.AppTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, ctryapp.AgentRef, ctryapp.AppNumber, ctryapp.FilDate, 
                      ctryapp.PubNumber, ctryapp.PubDate, ctryapp.PatNumber, ctryapp.ParentAppNumber, ctryapp.ParentFilDate, ctryapp.ParentPatNumber, 
                      ctryapp.ParentIssDate, ctryapp.PCTNumber, ctryapp.PCTDate, ctryapp.IssDate, ctryapp.ExpDate, 
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)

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
             Where folder.SystemType='P' and folder.DataKey='AppId'   


GO



/****** Object:  View [dbo].[vwQE_Pat_CountryAppDocResponsibleReassigned]    Script Date: 11/6/2023 2:39:03 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER     VIEW  [dbo].[vwQE_Pat_CountryAppDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as AppId, doc.DocId, ctryapp.CaseNumber, ctryapp.Country, ctry.CountryName, ctryapp.SubCase, ctryapp.CaseType, 
                      ctryapp.ApplicationStatus, ctryapp.ApplicationStatusDate, inv.InvTitle, ctryapp.AppTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, ctryapp.AgentRef, ctryapp.AppNumber, ctryapp.FilDate, 
                      ctryapp.PubNumber, ctryapp.PubDate, ctryapp.PatNumber, ctryapp.ParentAppNumber, ctryapp.ParentFilDate, ctryapp.ParentPatNumber, 
                      ctryapp.ParentIssDate, ctryapp.PCTNumber, ctryapp.PCTDate, ctryapp.IssDate, ctryapp.ExpDate, 
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM 
							(SELECT DataKeyValue, value AS UserId, null AS GroupId
								FROM (SELECT DataKeyValue, ddLog.UserId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(UserId nvarchar(max) '$.UserId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='DocId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.UserId, '|')
								UNION
								SELECT DataKeyValue, null AS UserId, value AS GroupId 
								FROM (SELECT DataKeyValue, ddLog.GroupId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(GroupId nvarchar(max) '$.GroupId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='DocId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.GroupId, '|')
							) AS [resp]
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
						   WHERE [resp].DataKeyValue = doc.DocId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)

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
             Where folder.SystemType='P' and folder.DataKey='AppId'


GO



/****** Object:  View [dbo].[vwQE_Pat_CountryAppSPDocResponsible]    Script Date: 11/6/2023 2:44:52 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER     VIEW  [dbo].[vwQE_Pat_CountryAppSPDocResponsible]
AS
SELECT     TOP (100) PERCENT doc.ParentId as AppId, doc.DriveItemId, ctryapp.CaseNumber, ctryapp.Country, ctry.CountryName, ctryapp.SubCase, ctryapp.CaseType, 
                      ctryapp.ApplicationStatus, ctryapp.ApplicationStatusDate, inv.InvTitle, ctryapp.AppTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, ctryapp.AgentRef, ctryapp.AppNumber, ctryapp.FilDate, 
                      ctryapp.PubNumber, ctryapp.PubDate, ctryapp.PatNumber, ctryapp.ParentAppNumber, ctryapp.ParentFilDate, ctryapp.ParentPatNumber, 
                      ctryapp.ParentIssDate, ctryapp.PCTNumber, ctryapp.PCTDate, ctryapp.IssDate, ctryapp.ExpDate, 

                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = doc.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
FROM         dbo.tblSharePointFile doc WITH (NOLOCK) 
			 INNER JOIN
                      dbo.tblPatCountryApplication AS ctryapp WITH (NOLOCK) ON doc.ParentId = ctryapp.AppId INNER JOIN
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
             Where doc.DocLibrary='Patent' and doc.DocLibraryFolder='Application'   


GO



/****** Object:  View [dbo].[vwQE_Pat_CountryAppSPDocResponsibleReassigned]    Script Date: 11/6/2023 2:45:33 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER     VIEW  [dbo].[vwQE_Pat_CountryAppSPDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT doc.ParentId as AppId, doc.DriveItemId, ctryapp.CaseNumber, ctryapp.Country, ctry.CountryName, ctryapp.SubCase, ctryapp.CaseType, 
                      ctryapp.ApplicationStatus, ctryapp.ApplicationStatusDate, inv.InvTitle, ctryapp.AppTitle, 
					  atty1.Attorney AS Attorney1, atty2.Attorney AS Attorney2, atty3.Attorney AS Attorney3, 
					  atty4.Attorney AS Attorney4, atty5.Attorney AS Attorney5, 
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      inv.ClientRef, tblOwner.[Owner], tblOwner.OwnerName, dbo.tblAgent.Agent, dbo.tblAgent.AgentName, ctryapp.AgentRef, ctryapp.AppNumber, ctryapp.FilDate, 
                      ctryapp.PubNumber, ctryapp.PubDate, ctryapp.PatNumber, ctryapp.ParentAppNumber, ctryapp.ParentFilDate, ctryapp.ParentPatNumber, 
                      ctryapp.ParentIssDate, ctryapp.PCTNumber, ctryapp.PCTDate, ctryapp.IssDate, ctryapp.ExpDate, 
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM 
							(SELECT DataKeyValue, value AS UserId, null AS GroupId
								FROM (SELECT DataKeyValue, ddLog.UserId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(UserId nvarchar(max) '$.UserId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='SPFileId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.UserId, '|')
								UNION
								SELECT DataKeyValue, null AS UserId, value AS GroupId 
								FROM (SELECT DataKeyValue, ddLog.GroupId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(GroupId nvarchar(max) '$.GroupId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='SPFileId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.GroupId, '|')
							) AS [resp]
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
						   WHERE [resp].DataKeyValue = doc.SPFileId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
FROM         dbo.tblSharePointFile doc WITH (NOLOCK) 
			 INNER JOIN
                      dbo.tblPatCountryApplication AS ctryapp WITH (NOLOCK) ON doc.ParentId = ctryapp.AppId INNER JOIN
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
             Where doc.DocLibrary='Patent' and doc.DocLibraryFolder='Application'


GO



/****** Object:  View [dbo].[vwQE_Tmk_TrademarkDocResponsible]    Script Date: 11/6/2023 2:46:27 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      View [dbo].[vwQE_Tmk_TrademarkDocResponsible]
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
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
             Where folder.SystemType='T' and folder.DataKey='TmkId'   
GO



/****** Object:  View [dbo].[vwQE_Tmk_TrademarkDocResponsibleReassigned]    Script Date: 11/6/2023 2:46:59 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      View [dbo].[vwQE_Tmk_TrademarkDocResponsibleReassigned]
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
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM 
							(SELECT DataKeyValue, value AS UserId, null AS GroupId
								FROM (SELECT DataKeyValue, ddLog.UserId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(UserId nvarchar(max) '$.UserId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='DocId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.UserId, '|')
								UNION
								SELECT DataKeyValue, null AS UserId, value AS GroupId 
								FROM (SELECT DataKeyValue, ddLog.GroupId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(GroupId nvarchar(max) '$.GroupId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='DocId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.GroupId, '|')
							) AS [resp]
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
						   WHERE [resp].DataKeyValue = doc.DocId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
             Where folder.SystemType='T' and folder.DataKey='TmkId'   
GO



/****** Object:  View [dbo].[vwQE_Tmk_TrademarkSPDocResponsible]    Script Date: 11/6/2023 2:47:36 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      View [dbo].[vwQE_Tmk_TrademarkSPDocResponsible]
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
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = doc.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
             Where doc.DocLibrary='Trademark' and doc.DocLibraryFolder='Trademark'
GO



/****** Object:  View [dbo].[vwQE_Tmk_TrademarkSPDocResponsibleReassigned]    Script Date: 11/6/2023 2:48:11 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      View [dbo].[vwQE_Tmk_TrademarkSPDocResponsibleReassigned]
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
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM 
							(SELECT DataKeyValue, value AS UserId, null AS GroupId
								FROM (SELECT DataKeyValue, ddLog.UserId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(UserId nvarchar(max) '$.UserId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='SPFileId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.UserId, '|')
								UNION
								SELECT DataKeyValue, null AS UserId, value AS GroupId 
								FROM (SELECT DataKeyValue, ddLog.GroupId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(GroupId nvarchar(max) '$.GroupId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='SPFileId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.GroupId, '|')
							) AS [resp]
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
						   WHERE [resp].DataKeyValue = doc.SPFileId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
             Where doc.DocLibrary='Trademark' and doc.DocLibraryFolder='Trademark'
GO



/****** Object:  View [dbo].[vwQE_GM_GMMatterDocResponsible]    Script Date: 11/6/2023 2:48:58 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER        View [dbo].[vwQE_GM_GMMatterDocResponsible]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as MatId, doc.DocId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON folder.DataKeyValue = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 					
             Where folder.SystemType='G' and folder.DataKey='MatId'   
GO



/****** Object:  View [dbo].[vwQE_GM_GMMatterDocResponsibleReassigned]    Script Date: 11/6/2023 2:49:27 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER        View [dbo].[vwQE_GM_GMMatterDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT folder.DataKeyValue as MatId, doc.DocId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.DocName,f.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM 
							(SELECT DataKeyValue, value AS UserId, null AS GroupId
								FROM (SELECT DataKeyValue, ddLog.UserId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(UserId nvarchar(max) '$.UserId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='DocId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.UserId, '|')
								UNION
								SELECT DataKeyValue, null AS UserId, value AS GroupId 
								FROM (SELECT DataKeyValue, ddLog.GroupId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(GroupId nvarchar(max) '$.GroupId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='DocId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.GroupId, '|')
							) AS [resp]
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
						   WHERE [resp].DataKeyValue = doc.DocId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
FROM         dbo.tblDocDocument doc WITH (NOLOCK) INNER JOIN
             dbo.tblDocFolder folder WITH (NOLOCK) On doc.FolderId=folder.FolderId INNER JOIN
			 dbo.tblDocFile f WITH (NOLOCK) On doc.FileId=f.FileId
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON folder.DataKeyValue = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 					
             Where folder.SystemType='G' and folder.DataKey='MatId'
GO



/****** Object:  View [dbo].[vwQE_GM_GMMatterSPDocResponsible]    Script Date: 11/6/2023 2:49:55 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER        View [dbo].[vwQE_GM_GMMatterSPDocResponsible]
AS
SELECT     TOP (100) PERCENT doc.ParentId as MatId, doc.DriveItemId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = doc.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
FROM         dbo.tblSharePointFile doc WITH (NOLOCK) 
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON doc.ParentId = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 					
             Where doc.DocLibrary='General Matter' and doc.DocLibraryFolder='General Matter'    
GO



/****** Object:  View [dbo].[vwQE_GM_GMMatterSPDocResponsibleReassigned]    Script Date: 11/6/2023 2:50:28 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER        View [dbo].[vwQE_GM_GMMatterSPDocResponsibleReassigned]
AS
SELECT     TOP (100) PERCENT doc.ParentId as MatId, doc.DriveItemId, GM.CaseNumber, GM.SubCase, GM.MatterType, 
                      GM.MatterStatus, GM.MatterStatusDate, GM.MatterTitle,GM.MatterNumber,GM.EffectiveOpenDate,GM.TerminationEndDate,GM.AgreementType,
					  dbo.tblClient.Client, dbo.tblClient.ClientName, 
                      dbo.tblAgent.Agent, dbo.tblAgent.AgentName, 
                      doc.[FileName] AS [DocName],doc.DateCreated as ImageDate,
                      CONVERT(nvarchar(50),DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday,
					  doc.UpdatedBy AS [AssignedBy], doc.LastUpdate AS [AssignedOn], 
					  [AssignedTo] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM 
							(SELECT DataKeyValue, value AS UserId, null AS GroupId
								FROM (SELECT DataKeyValue, ddLog.UserId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(UserId nvarchar(max) '$.UserId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='SPFileId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.UserId, '|')
								UNION
								SELECT DataKeyValue, null AS UserId, value AS GroupId 
								FROM (SELECT DataKeyValue, ddLog.GroupId
								FROM tblDeleteLog d WITH (NOLOCK) 
								CROSS APPLY OPENJSON(d.record) With(GroupId nvarchar(max) '$.GroupId') as ddlog
								WHERE IsNull(SystemType,'')='DocResp' and DataKey='SPFileId'
								) AS dd
								CROSS APPLY STRING_SPLIT(dd.GroupId, '|')
							) AS [resp]
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
						   WHERE [resp].DataKeyValue = doc.SPFileId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
FROM         dbo.tblSharePointFile doc WITH (NOLOCK) 
			 INNER JOIN
                      dbo.tblGMMatter AS GM WITH (NOLOCK) ON doc.ParentId = GM.MatId LEFT JOIN
                      dbo.tblAgent ON GM.AgentID = dbo.tblAgent.AgentID LEFT OUTER JOIN
                      dbo.tblClient WITH (NOLOCK) ON GM.ClientID = dbo.tblClient.ClientID 					
             Where doc.DocLibrary='General Matter' and doc.DocLibraryFolder='General Matter'
GO



/****** Object:  StoredProcedure [dbo].[procSysDocumentVerification]    Script Date: 11/6/2023 3:02:21 PM ******/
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
			LEFT JOIN tblDocResponsible rep ON doc.DocId = rep.DocId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))
				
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
			LEFT JOIN tblDocResponsible rep ON doc.DocId = rep.DocId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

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
			LEFT JOIN tblDocResponsible rep ON doc.DocId = rep.DocId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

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


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActView]    Script Date: 11/6/2023 3:07:20 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procSysDocumentVerificationActView]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,
	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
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
				doc.DocName + LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) AS DocName, 					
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
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) AS DocName,					 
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
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) AS DocName,					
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
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
	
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
			ORDER BY sorted.xRowNo, Case @SortCol 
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
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
		
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationDocView]    Script Date: 11/6/2023 3:09:35 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER       PROCEDURE [dbo].[procSysDocumentVerificationDocView]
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
					[Responsible] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
					[Responsible] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
					[Responsible] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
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
				Where tmp.[System] = 'G' 
					AND (vef.DocId IS NULL OR (vef.ActionTypeID > 0))	
			) As tmp 
END
GO



/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationSP]    Script Date: 11/6/2023 3:11:00 PM ******/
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
			LEFT JOIN tblDocResponsible rep ON spf.SPFileId = rep.SPFileId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'Patent' AND spf.DocLibraryFolder = 'Application'
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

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
			LEFT JOIN tblDocResponsible rep ON spf.SPFileId = rep.SPFileId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'Trademark' AND spf.DocLibraryFolder = 'Trademark'	
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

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
			LEFT JOIN tblDocResponsible rep ON spf.SPFileId = rep.SPFileId
			WHERE spf.IsActRequired = 1 and spf.DocLibrary = 'General Matter' AND spf.DocLibraryFolder = 'General Matter'	
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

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


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActViewSP]    Script Date: 11/6/2023 3:16:05 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER         PROCEDURE [dbo].[procSysDocumentVerificationActViewSP]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,

	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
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
	Select [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator]
	Into #tempActDV
		From 
		(	-- Patent --
			Select  					
				act.ActId, 						
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) AS DocName, 					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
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
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId	and spf.DocLibrary = 'Patent' and spf.DocLibraryFolder = 'Application'		
				LEFT JOIN tblPatActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblPatDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblPatCountryApplication app on app.AppId = spf.ParentId				
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) AS DocName,					 
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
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
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'Trademark' and spf.DocLibraryFolder = 'Trademark'	 				
				LEFT JOIN tblTmkActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblTmkDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblTmkTrademark tmk on tmk.TmkId = spf.ParentId				
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) AS DocName,					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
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
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'General Matter' and spf.DocLibraryFolder = 'General Matter'	
				LEFT JOIN tblGMActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblGMDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblGMMatter mat on mat.MatId = spf.ParentId				
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
	
		) As tmp
				
	;WITH CTE AS(
	   SELECT [UId], [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator], 
		  STUFF((SELECT ( ';' + [o].[DriveItemId] + '|' + [o].[DocName] )
					FROM #tempActDV [o] 				
					WHERE [o].[UId] = res.[UId]				
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 1, '') AS [DocNames],
		RN = ROW_NUMBER()OVER(PARTITION BY [UId] ORDER BY [UId])
		FROM #tempActDV res
	)	
	SELECT * INTO #tempData	FROM CTE WHERE RN = 1	
		
	IF (@SortCol NOT IN ('DueDate', 'Indicator', 'ActionDue', 'DocName', 'UploadedDate'))
	BEGIN
		If (@SortOrder = 'ASC') Begin
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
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
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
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

			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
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
			
			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
				
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationDocViewSP]    Script Date: 11/6/2023 3:17:20 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER         PROCEDURE [dbo].[procSysDocumentVerificationDocViewSP]
(@SortCol varchar(100) = null, @SortOrder varchar(5) = '')
AS	
BEGIN
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	--Default sortCol
	If (IsNull(@SortCol, '') = '')
		SET @SortCol = 'UploadedDate'

	-- dump filtered data to sorting table
		Declare @tmpSort table (xRowNo int identity, [System] varchar(3) null, SPFileId int null )
	    If @SortCol In ( 'DueDate', 'BaseDate', 'UploadedDate', 'FilDate' )
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], SPFileId )
					Select [System], SPFileId 
						From #tmpDV Order By SortColumnDate Desc,[System]
			Else
				Insert Into @tmpSort ( [System], SPFileId )
					Select [System], SPFileId 
						From #tmpDV Order By SortColumnDate,[System]
		Else
			If @SortOrder = 'DESC' 
				Insert Into @tmpSort ( [System], SPFileId )
					Select [System], SPFileId 
						From #tmpDV Order By SortColumnText Desc,[System] 
			Else
				Insert Into @tmpSort ( [System], SPFileId )
					Select [System], SPFileId 
						From #tmpDV Order By SortColumnText,[System]	
	
 		-- return select
		Select [VerifyId], [ActionTypeID], [DriveItemId], [System], [FileName] AS [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [UploadedDate],
			[ActionType], [CaseNumber], [Country], [SubCase], [CaseType], [Title], [AppNumber], [FilDate], [Status], [Attorneys], [Responsible]
			From 
			(	-- Patent --
				Select 
					ISNULL(vef.VerifyId, 0) AS [VerifyId],
				    ISNULL(act.ActionTypeID, 0) AS [ActionTypeID], 						
					spf.DriveItemId, 
					tmp.[System], 
					spf.[FileName],
					spf.[DocLibrary], 
					spf.[DocLibraryFolder],
					spf.ParentId,
					spf.DateCreated AS UploadedDate,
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
					[Responsible] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				From @tmpSort tmp
					INNER JOIN tblSharePointFile spf On tmp.SPFileId = spf.SPFileId and spf.DocLibrary = 'Patent' and spf.DocLibraryFolder = 'Application'
					LEFT JOIN tblDocVerification vef On spf.SPFileId = vef.SPFileId
					LEFT JOIN tblPatActionType act on vef.ActionTypeID = act.ActionTypeID
					INNER JOIN tblPatCountryApplication app on app.AppId = spf.ParentId
					INNER JOIN tblPatInvention inv on app.InvId = inv.InvId
					LEFT JOIN tblAttorney a1 on inv.Attorney1ID = a1.AttorneyID
					LEFT JOIN tblAttorney a2 on inv.Attorney2ID = a2.AttorneyID
					LEFT JOIN tblAttorney a3 on inv.Attorney3ID = a3.AttorneyID
					LEFT JOIN tblAttorney a4 on inv.Attorney4ID = a4.AttorneyID
					LEFT JOIN tblAttorney a5 on inv.Attorney5ID = a5.AttorneyID					
				Where tmp.[System] = 'P' 
					AND (vef.SPFileId IS NULL OR (vef.ActionTypeID > 0))
				Union
				
				-- Trademark
				Select  
					ISNULL(vef.VerifyId, 0) AS [VerifyId],
				    ISNULL(act.ActionTypeID, 0) AS [ActionTypeID], 						
					spf.DriveItemId, 
					tmp.[System], 
					spf.[FileName],
					spf.[DocLibrary], 
					spf.[DocLibraryFolder],
					spf.ParentId,
					spf.DateCreated AS UploadedDate,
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
					[Responsible] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				From @tmpSort tmp
					INNER JOIN tblSharePointFile spf On tmp.SPFileId = spf.SPFileId and spf.DocLibrary = 'Trademark' and spf.DocLibraryFolder = 'Trademark'
					LEFT Join tblDocVerification vef On spf.SPFileId = vef.SPFileId					
					LEFT JOIN tblTmkActionType act on vef.ActionTypeID = act.ActionTypeID
					INNER JOIN tblTmkTrademark tmk on tmk.TmkId = spf.ParentId
					LEFT JOIN tblAttorney a1 on tmk.Attorney1ID = a1.AttorneyID
					LEFT JOIN tblAttorney a2 on tmk.Attorney2ID = a2.AttorneyID
					LEFT JOIN tblAttorney a3 on tmk.Attorney3ID = a3.AttorneyID
					LEFT JOIN tblAttorney a4 on tmk.Attorney4ID = a4.AttorneyID
					LEFT JOIN tblAttorney a5 on tmk.Attorney5ID = a5.AttorneyID					
				Where tmp.[System] = 'T' 
					AND (vef.SPFileId IS NULL OR (vef.ActionTypeID > 0))
				Union
				
				---- General Matters
				Select  
					ISNULL(vef.VerifyId, 0) AS [VerifyId],
				    ISNULL(act.ActionTypeID, 0) AS [ActionTypeID], 						
					spf.DriveItemId, 
					tmp.[System], 
					spf.[FileName],
					spf.[DocLibrary], 
					spf.[DocLibraryFolder],
					spf.ParentId,
					spf.DateCreated AS UploadedDate,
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
					[Responsible] = LEFT(STUFF((SELECT ( '; ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				From @tmpSort tmp
					INNER JOIN tblSharePointFile spf On tmp.SPFileId = spf.SPFileId and spf.DocLibrary = 'General Matter' and spf.DocLibraryFolder = 'General Matter'
					LEFT Join tblDocVerification vef On spf.SPFileId = vef.SPFileId					
					LEFT JOIN tblGMActionType act on vef.ActionTypeID = act.ActionTypeID
					INNER JOIN tblGMMatter mat on mat.MatId = spf.ParentId
					Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id,[4] as Attorney4Id,[5] as Attorney5Id   from 
										(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
										Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
							on matatty.MatId=mat.MatId
					Left Join tblAttorney a1 With (NoLock) ON matatty.Attorney1ID = a1.AttorneyID
					Left Join tblAttorney a2 With (NoLock) ON matatty.Attorney2ID = a2.AttorneyID
					Left Join tblAttorney a3 With (NoLock) ON matatty.Attorney3ID = a3.AttorneyID
					Left Join tblAttorney a4 With (NoLock) ON matatty.Attorney4ID = a4.AttorneyID
					Left Join tblAttorney a5 With (NoLock) ON matatty.Attorney5ID = a5.AttorneyID					
				Where tmp.[System] = 'G' 
					AND (vef.SPFileId IS NULL OR (vef.ActionTypeID > 0))	
			) As tmp 
END


GO


IF EXISTS (SELECT * FROM sys.objects WHERE [name] = N'tblSharePointFile_LogResp_Update' AND [type] = 'TR')
BEGIN
      DROP TRIGGER [dbo].[tblSharePointFile_LogResp_Update]
END
GO



IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'UserId'
          AND Object_ID = Object_ID(N'dbo.tblSharePointFile'))
BEGIN
    ALTER TABLE tblSharePointFile
	DROP COLUMN [UserId], [GroupId]
END
GO


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActViewSP]    Script Date: 11/7/2023 3:31:52 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER         PROCEDURE [dbo].[procSysDocumentVerificationActViewSP]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,

	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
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
	Select [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator]
	Into #tempActDV
		From 
		(	-- Patent --
			Select  					
				act.ActId, 						
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName, 					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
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
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId	and spf.DocLibrary = 'Patent' and spf.DocLibraryFolder = 'Application'		
				LEFT JOIN tblPatActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblPatDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblPatCountryApplication app on app.AppId = spf.ParentId				
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					 
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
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
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'Trademark' and spf.DocLibraryFolder = 'Trademark'	 				
				LEFT JOIN tblTmkActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblTmkDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblTmkTrademark tmk on tmk.TmkId = spf.ParentId				
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				spf.DriveItemId, 
				tmp.[System], 
				spf.[FileName] + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].SPFileId = spf.SPFileId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					
				spf.DocLibrary,
				spf.DocLibraryFolder, 
				spf.ParentId,					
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
				Inner Join tblSharePointFile spf On vef.SPFileId = spf.SPFileId and spf.DocLibrary = 'General Matter' and spf.DocLibraryFolder = 'General Matter'	
				LEFT JOIN tblGMActionDue act on vef.ActId = act.ActId
				LEFT JOIN tblGMDueDate dd on act.ActId = dd.ActId
				INNER JOIN tblGMMatter mat on mat.MatId = spf.ParentId				
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
	
		) As tmp
				
	;WITH CTE AS(
	   SELECT [UId], [ActId], [DriveItemId], [System], [DocName], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId],
		[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		[CaseNumber], [Country], [SubCase], [CaseType], 
		[AppNumber], [FilDate], [Status],
		[ActionDue], [DueDate], [Indicator], 
		  STUFF((SELECT ( ';' + [o].[DriveItemId] + '|' + [o].[DocName] )
					FROM #tempActDV [o] 				
					WHERE [o].[UId] = res.[UId]				
					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 1, '') AS [DocNames],
		RN = ROW_NUMBER()OVER(PARTITION BY [UId] ORDER BY [UId])
		FROM #tempActDV res
	)	
	SELECT * INTO #tempData	FROM CTE WHERE RN = 1	
		
	IF (@SortCol NOT IN ('DueDate', 'Indicator', 'ActionDue', 'DocName', 'UploadedDate'))
	BEGIN
		If (@SortOrder = 'ASC') Begin
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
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
			SELECT [ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId],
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

			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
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
			
			;WITH cte AS
			(
			   SELECT *,
					 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
			   FROM @sortedData
			)
			SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
				[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
				[CaseNumber], [Country], [SubCase], [CaseType], 
				[AppNumber], [FilDate], [Status],
				[ActionDue], [DueDate], [Indicator]
			--FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
			FROM cte AS sorted
			INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
			WHERE sorted.rn = 1
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
				
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DriveItemId], [System], [DocName], [DocNames], [DocLibrary], [DocLibraryFolder], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationActView]    Script Date: 11/7/2023 3:34:03 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procSysDocumentVerificationActView]
(
	@SortCol varchar(100) = null, 
	@SortOrder varchar(5) = '',
	@UserName varchar(256)=null,
	@FromDueDate datetime = null, 
	@ToDueDate datetime = null	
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
				doc.DocName + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName, 					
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
			Where tmp.[System] = 'P'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			-- Trademark
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					 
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
			Where tmp.[System] = 'T'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
			Union
				
			---- General Matters
			Select  					
				act.ActId, 								
				doc.DocId, 
				tmp.[System], 
				doc.DocName + ' (' + LEFT(STUFF((SELECT ( ', ' + 
							Case When ISNULL(resp.UserId, '') > '' Then [usr].[FirstName] + ' ' + usr.[LastName] 
								 When ISNULL(resp.GroupId, 0) > 0 Then grp.[Name] Else '' END
						)
                           FROM [tblDocResponsible] [resp] WITH (NOLOCK)
                           LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
						   LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
                           WHERE [resp].DocId = doc.DocId 
                           ORDER BY [resp].RespId
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) + ')' AS DocName,					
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
			Where tmp.[System] = 'G'
				and (@IsAdmin = 1 Or act.CreatedBy <> @CreatedBy)
				AND (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
				AND (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)
	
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
			ORDER BY sorted.xRowNo, Case @SortCol 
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
			ORDER BY sorted.xRowNo, Case @SortCol 
									When 'DueDate' Then Cast(DueDate As varchar)	
									When 'UploadedDate' Then Cast(DueDate As varchar)
									When 'ActionDue' Then ActionDue
									When 'Indicator' Then Indicator	
									When 'DocName' Then DocName
								End DESC	
		End	
		
		--;WITH cte AS
		--(
		--   SELECT *,
		--		 ROW_NUMBER() OVER (PARTITION BY [ActId] ORDER BY xRowNo) AS rn
		--   FROM @sortedData
		--)
		--SELECT sorted.[ActId], [DocId], [System], [DocName], [DocFileName], [ParentId], [FamilyId], [UId], 
		--	[ActionType], [BaseDate], [VerifiedBy], [VerifiedDate], 
		--	[CaseNumber], [Country], [SubCase], [CaseType], 
		--	[AppNumber], [FilDate], [Status],
		--	[ActionDue], [DueDate], [Indicator]
		----FROM (Select Distinct [ActId], xRowNo From @sortedData) As sorted
		--FROM cte AS sorted
		--INNER JOIN #tempData AS main ON sorted.ActId = main.ActId	
		--WHERE sorted.rn = 1
		--ORDER BY sorted.xRowNo
	END

END

GO
/* ty 20231116 */

/* Yi 20231109*/
IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField9 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInvention]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblPatInvention
ADD CustomField10 [bit]
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField9 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField10 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField11'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField11 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatCountryApplication]') 
         AND name = 'CustomField12'
)
ALTER TABLE dbo.tblPatCountryApplication
ADD CustomField12 [bit] NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField9 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField10 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField11'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField11 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblTmkTrademark]') 
         AND name = 'CustomField12'
)
ALTER TABLE dbo.tblTmkTrademark
ADD CustomField12 [bit] NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField7'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField7 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField8'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField8 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField9'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField9 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField10'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField10 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField11'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField11 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField12'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField12 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField13'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField13 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField14'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField14 [bit] NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblGMMatter]') 
         AND name = 'CustomField15'
)
ALTER TABLE dbo.tblGMMatter
ADD CustomField15 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField11')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField11', 'Label 11', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 11)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatCountryApplication' AND ColumnName = 'CustomField12')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatCountryApplication', 'CustomField12', 'Label 12', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 12)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInvention' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInvention', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField11')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField11', 'Label 11', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 11)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblTmkTrademark' AND ColumnName = 'CustomField12')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblTmkTrademark', 'CustomField12', 'Label 12', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 12)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField7')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField7', 'Label 7', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 7)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField8')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField8', 'Label 8', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 8)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField9')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField9', 'Label 9', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 9)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField10')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField10', 'Label 10', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 10)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField11')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField11', 'Label 11', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 11)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField12')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField12', 'Label 12', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 12)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField13')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField13', 'Label 13', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 13)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField14')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField14', 'Label 14', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 14)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblGMMatter' AND ColumnName = 'CustomField15')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblGMMatter', 'CustomField15', 'Label 15', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 15)
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblClient]') 
         AND name = 'CustomField1'
)
ALTER TABLE dbo.tblClient
ADD CustomField1 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblClient]') 
         AND name = 'CustomField2'
)
ALTER TABLE dbo.tblClient
ADD CustomField2 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblClient]') 
         AND name = 'CustomField3'
)
ALTER TABLE dbo.tblClient
ADD CustomField3 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblClient]') 
         AND name = 'CustomField4'
)
ALTER TABLE dbo.tblClient
ADD CustomField4 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblClient]') 
         AND name = 'CustomField5'
)
ALTER TABLE dbo.tblClient
ADD CustomField5 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblClient' AND ColumnName = 'CustomField1')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblClient', 'CustomField1', 'Label 1', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 1)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblClient' AND ColumnName = 'CustomField2')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblClient', 'CustomField2', 'Label 2', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 2)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblClient' AND ColumnName = 'CustomField3')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblClient', 'CustomField3', 'Label 3', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 3)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblClient' AND ColumnName = 'CustomField4')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblClient', 'CustomField4', 'Label 4', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 4)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblClient' AND ColumnName = 'CustomField5')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblClient', 'CustomField5', 'Label 5', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 5)
GO

IF NOT EXISTS (SELECT 1 FROM tblPubOptions WHERE OptionSubKey = 'AuxCustomFieldsTabLabel')
INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
VALUES ('General', 'AuxCustomFieldsTabLabel', 'Custom Fields', 'Aux custom fields tab label')
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInventor]') 
         AND name = 'CustomField1'
)
ALTER TABLE dbo.tblPatInventor
ADD CustomField1 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInventor]') 
         AND name = 'CustomField2'
)
ALTER TABLE dbo.tblPatInventor
ADD CustomField2 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInventor]') 
         AND name = 'CustomField3'
)
ALTER TABLE dbo.tblPatInventor
ADD CustomField3 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInventor]') 
         AND name = 'CustomField4'
)
ALTER TABLE dbo.tblPatInventor
ADD CustomField4 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblPatInventor]') 
         AND name = 'CustomField5'
)
ALTER TABLE dbo.tblPatInventor
ADD CustomField5 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInventor' AND ColumnName = 'CustomField1')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInventor', 'CustomField1', 'Label 1', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 1)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInventor' AND ColumnName = 'CustomField2')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInventor', 'CustomField2', 'Label 2', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 2)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInventor' AND ColumnName = 'CustomField3')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInventor', 'CustomField3', 'Label 3', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 3)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInventor' AND ColumnName = 'CustomField4')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInventor', 'CustomField4', 'Label 4', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 4)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblPatInventor' AND ColumnName = 'CustomField5')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblPatInventor', 'CustomField5', 'Label 5', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 5)
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAttorney]') 
         AND name = 'CustomField1'
)
ALTER TABLE dbo.tblAttorney
ADD CustomField1 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAttorney]') 
         AND name = 'CustomField2'
)
ALTER TABLE dbo.tblAttorney
ADD CustomField2 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAttorney]') 
         AND name = 'CustomField3'
)
ALTER TABLE dbo.tblAttorney
ADD CustomField3 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAttorney]') 
         AND name = 'CustomField4'
)
ALTER TABLE dbo.tblAttorney
ADD CustomField4 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAttorney]') 
         AND name = 'CustomField5'
)
ALTER TABLE dbo.tblAttorney
ADD CustomField5 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAttorney' AND ColumnName = 'CustomField1')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAttorney', 'CustomField1', 'Label 1', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 1)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAttorney' AND ColumnName = 'CustomField2')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAttorney', 'CustomField2', 'Label 2', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 2)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAttorney' AND ColumnName = 'CustomField3')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAttorney', 'CustomField3', 'Label 3', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 3)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAttorney' AND ColumnName = 'CustomField4')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAttorney', 'CustomField4', 'Label 4', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 4)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAttorney' AND ColumnName = 'CustomField5')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAttorney', 'CustomField5', 'Label 5', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 5)
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAgent]') 
         AND name = 'CustomField1'
)
ALTER TABLE dbo.tblAgent
ADD CustomField1 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAgent]') 
         AND name = 'CustomField2'
)
ALTER TABLE dbo.tblAgent
ADD CustomField2 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAgent]') 
         AND name = 'CustomField3'
)
ALTER TABLE dbo.tblAgent
ADD CustomField3 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAgent]') 
         AND name = 'CustomField4'
)
ALTER TABLE dbo.tblAgent
ADD CustomField4 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblAgent]') 
         AND name = 'CustomField5'
)
ALTER TABLE dbo.tblAgent
ADD CustomField5 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAgent' AND ColumnName = 'CustomField1')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAgent', 'CustomField1', 'Label 1', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 1)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAgent' AND ColumnName = 'CustomField2')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAgent', 'CustomField2', 'Label 2', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 2)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAgent' AND ColumnName = 'CustomField3')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAgent', 'CustomField3', 'Label 3', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 3)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAgent' AND ColumnName = 'CustomField4')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAgent', 'CustomField4', 'Label 4', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 4)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblAgent' AND ColumnName = 'CustomField5')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblAgent', 'CustomField5', 'Label 5', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 5)
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblOwner]') 
         AND name = 'CustomField1'
)
ALTER TABLE dbo.tblOwner
ADD CustomField1 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblOwner]') 
         AND name = 'CustomField2'
)
ALTER TABLE dbo.tblOwner
ADD CustomField2 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblOwner]') 
         AND name = 'CustomField3'
)
ALTER TABLE dbo.tblOwner
ADD CustomField3 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblOwner]') 
         AND name = 'CustomField4'
)
ALTER TABLE dbo.tblOwner
ADD CustomField4 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblOwner]') 
         AND name = 'CustomField5'
)
ALTER TABLE dbo.tblOwner
ADD CustomField5 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblOwner' AND ColumnName = 'CustomField1')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblOwner', 'CustomField1', 'Label 1', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 1)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblOwner' AND ColumnName = 'CustomField2')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblOwner', 'CustomField2', 'Label 2', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 2)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblOwner' AND ColumnName = 'CustomField3')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblOwner', 'CustomField3', 'Label 3', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 3)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblOwner' AND ColumnName = 'CustomField4')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblOwner', 'CustomField4', 'Label 4', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 4)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblOwner' AND ColumnName = 'CustomField5')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblOwner', 'CustomField5', 'Label 5', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 5)
GO


IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblContactPerson]') 
         AND name = 'CustomField1'
)
ALTER TABLE dbo.tblContactPerson
ADD CustomField1 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblContactPerson]') 
         AND name = 'CustomField2'
)
ALTER TABLE dbo.tblContactPerson
ADD CustomField2 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblContactPerson]') 
         AND name = 'CustomField3'
)
ALTER TABLE dbo.tblContactPerson
ADD CustomField3 [nvarchar](max) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblContactPerson]') 
         AND name = 'CustomField4'
)
ALTER TABLE dbo.tblContactPerson
ADD CustomField4 [datetime2](7) NULL
GO

IF NOT EXISTS (
  SELECT * 
  FROM   sys.columns 
  WHERE  object_id = OBJECT_ID(N'[dbo].[tblContactPerson]') 
         AND name = 'CustomField5'
)
ALTER TABLE dbo.tblContactPerson
ADD CustomField5 [bit] NULL
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblContactPerson' AND ColumnName = 'CustomField1')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblContactPerson', 'CustomField1', 'Label 1', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 1)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblContactPerson' AND ColumnName = 'CustomField2')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblContactPerson', 'CustomField2', 'Label 2', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 2)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblContactPerson' AND ColumnName = 'CustomField3')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblContactPerson', 'CustomField3', 'Label 3', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'String', 'TextBox', 3)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblContactPerson' AND ColumnName = 'CustomField4')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblContactPerson', 'CustomField4', 'Label 4', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Date', 'DatePicker', 4)
GO

IF NOT EXISTS (SELECT 1 FROM tblSysCustomFieldSetting WHERE TableName = 'tblContactPerson' AND ColumnName = 'CustomField5')
INSERT INTO tblSysCustomFieldSetting (TableName, ColumnName, ColumnLabel, Visible, CreatedBy, UpdatedBy, DateCreated, LastUpdate, DataType, EditorType,OrderOfEntry)
VALUES ('tblContactPerson', 'CustomField5', 'Label 5', 1, 'yxia', 'yxia', GETDATE(), GETDATE(), 'Boolean', 'CheckBox', 5)
GO
/* Yi 20231109 end */

/* Yi 20231110 */
DELETE FROM tblDOCXCategory
GO
DBCC CHECKIDENT ('[tblDOCXCategory]', RESEED, 0);
GO
INSERT INTO tblDOCXCategory(DOCXCatDesc, Remarks, CreatedBy, UpdatedBy, EfsDocId)
SELECT DISTINCT GroupDesc, NULL, 'yxia', 'yxia', 0 FROM tblEFS
GO

INSERT INTO tblDOCXCategory(DOCXCatDesc, Remarks, CreatedBy, UpdatedBy, EfsDocId)
VALUES('Post Grant', NULL, 'yxia', 'yxia', 0)
GO

DELETE FROM tblDOCXRecSourceFilterUser
GO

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
/* Yi 20231110 end */

/* ty 20231110 */
ALTER TABLE [dbo].[tblPatInventionRelatedDisclosure] DROP CONSTRAINT [FK_tblPatInventionRelatedDisclosure_tblDMSDisclosure]
GO
ALTER TABLE [dbo].[tblPatInventionRelatedDisclosure]  WITH CHECK ADD  CONSTRAINT [FK_tblPatInventionRelatedDisclosure_tblDMSDisclosure] FOREIGN KEY([DMSId])
REFERENCES [dbo].[tblDMSDisclosure] ([DMSId])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[tblPatInventionRelatedDisclosure] CHECK CONSTRAINT [FK_tblPatInventionRelatedDisclosure_tblDMSDisclosure]
GO
ALTER TABLE [dbo].[tblPatInventionRelatedDisclosure] DROP CONSTRAINT [FK_tblPatInventionRelatedDisclosure_tblPatInvention]
GO
ALTER TABLE [dbo].[tblPatInventionRelatedDisclosure]  WITH CHECK ADD  CONSTRAINT [FK_tblPatInventionRelatedDisclosure_tblPatInvention] FOREIGN KEY([InvId])
REFERENCES [dbo].[tblPatInvention] ([InvId])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[tblPatInventionRelatedDisclosure] CHECK CONSTRAINT [FK_tblPatInventionRelatedDisclosure_tblPatInvention]
GO
/* ty 20231110 AYCE Shuba*/


/* jay 11/10/2023 begin */
DECLARE @ReleaseDate varchar(10) = '2023-11-10'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 11/10/2023 begin */