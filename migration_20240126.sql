/* ronald 01222024*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SyncInsertToDoc' AND Object_ID = Object_ID(N'dbo.tblSharePointToAzureBlobSyncLog'))
 begin
    ALTER TABLE tblSharePointToAzureBlobSyncLog
    Add SyncInsertToDoc bit not null default(0)
end
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'SyncDeleteToDoc' AND Object_ID = Object_ID(N'dbo.tblSharePointToAzureBlobSyncLog'))
 begin
    ALTER TABLE tblSharePointToAzureBlobSyncLog
    Add SyncDeleteToDoc bit not null default(0)
end
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IsImage' AND Object_ID = Object_ID(N'dbo.tblSharePointToAzureBlobSyncLog'))
 begin
    ALTER TABLE tblSharePointToAzureBlobSyncLog
    Add IsImage bit not null default(0)
end
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Author' AND Object_ID = Object_ID(N'dbo.tblSharePointToAzureBlobSyncLog'))
 begin
    ALTER TABLE tblSharePointToAzureBlobSyncLog
    Add Author nvarchar(255)
end
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'IsPrivate' AND Object_ID = Object_ID(N'dbo.tblSharePointToAzureBlobSyncLog'))
 begin
    ALTER TABLE tblSharePointToAzureBlobSyncLog
    Add IsPrivate bit not null default(0),
	[DocUrl] [varchar](4000) NULL,
	[Remarks] [nvarchar](max) NULL,
	[IsDefault] [bit] NULL,
	[IsPrintOnReport] [bit] NULL,
	[Tags] [nvarchar](max) NULL,
	[IsVerified] [bit] NULL,
	[IncludeInWorkflow] [bit] NOT NULL default(0),
	[IsActRequired] [bit] NULL,
	[Source] [nvarchar](20) NULL,
	[ScreenCode] [varchar](20) NULL,
	[DataKey] [varchar](20) NULL
end

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DriveItemId' AND Object_ID = Object_ID(N'dbo.tblDocFile'))
 begin
    ALTER TABLE tblDocFile
    Add DriveItemId nvarchar(255)
end
go

IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'procSharePointToAzureBlobCleanup')
DROP PROCEDURE procSharePointToAzureBlobCleanup
GO

IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND name = 'procSharePointToAzureBlobPrepare')
DROP PROCEDURE procSharePointToAzureBlobPrepare
GO

DROP TYPE [dbo].[TVP_SharePointToAzureBlobSync]
GO

CREATE TYPE [dbo].[TVP_SharePointToAzureBlobSync] AS TABLE(
	[Id] [varchar](255) NOT NULL,
	[Name] [varchar](255) NOT NULL,
	[Key] [varchar](255) NOT NULL,
	[DocLibrary] [varchar](255) NOT NULL,
	[DocLibraryFolder] [varchar](255) NOT NULL,
	[IsImage] bit not null default(0),
	[Author] [nvarchar](255) NOT NULL,
	IsPrivate bit not null default(0),
	[DocUrl] [varchar](4000) NULL,
	[Remarks] [nvarchar](max) NULL,
	[IsDefault] [bit] NULL,
	[IsPrintOnReport] [bit] NULL,
	[Tags] [nvarchar](max) NULL,
	[IsVerified] [bit] NULL,
	[IncludeInWorkflow] [bit] NOT NULL default(0),
	[IsActRequired] [bit] NULL,
	[Source] [nvarchar](20) NULL
)
GO


CREATE or ALTER     PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordKey,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.RecordId=inv.InvId,lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPatInvention inv on inv.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'

		Update lg Set lg.RecordId=ca.AppId,lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=t4.CaseNumber and ca.Country=t4.Country and ca.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.RecordId=tmk.TmkId,lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Trademark') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=t4.CaseNumber and tmk.Country=t4.Country and tmk.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.RecordId=gm.MatId,lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='General Matter') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMMatter gm on gm.CaseNumber=t4.CaseNumber and gm.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMActionDue act on act.CaseNumber=t4.CaseNumber and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.RecordId=dms.DMSId,lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblDMSDisclosure dms on dms.DisclosureNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.RecordId=pac.PacId,lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPacClearance pac on pac.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Patent Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.RecordId=tc.TmcId,lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblTmcClearance tc on tc.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Trademark Request'
	End

	
    --Declare @DriveItemIds as TVP_RecIdString
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) --Output inserted.DriveItemId Into @DriveItemIds          
	Select lg.DriveItemId,substring(lg.[FileName],charindex('.',lg.[FileName])+1,5),
	lg.[FileName],lg.IsImage,0,@CreatedBy,@CreatedBy,getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)
	

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,@CreatedBy,@CreatedBy,getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId)           
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,@CreatedBy,@CreatedBy, getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1           
	
	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go


CREATE OR ALTER   PROCEDURE [dbo].[procSharePointToAzureBlobCleanup] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --already sync
) 
As 
Begin
    Declare @DocLibrary varchar(255)
	Select Top 1 @DocLibrary=DocLibrary From @List

    if exists(Select 1 from tblpuboptions where optionkey='General' and optionsubkey='IsCognitiveSearchOn' and optionValue in('yes','true',1))
    Begin
		Update lg Set lg.UpdateType='D', lg.Processed=0 From tblSharePointToAzureBlobSyncLog lg Inner Join 
		(Select * From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary and UpdateType='I' and Processed=1) t1
		On t1.DriveItemId=lg.DriveItemId and not Exists(Select 1 From @List lst Where lst.Id=lg.DriveItemId)
	End

End
go
/* ronald 01222024 end*/
/* ty 20240123 */
IF NOT EXISTS (SELECT 1 FROM tblSysScreen WHERE SystemType = 'D' AND FeatureType = 'QE' AND ScreenCode = 'Dms-eSignature-QE')
BEGIN
	INSERT INTO tblSysScreen (SystemType, FeatureType, ScreenCode, ScreenName, eSignature, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ('D', 'QE', 'Dms-eSignature-QE', 'Invention Disclosure eSignature', 1, 'tnguyen', 'tnguyen', GETDATE(), GETDATE())	

	INSERT INTO tblQEMain (ScreenId, DataSourceID, TemplateName, PageName, Remarks, IsDefault, InUse, CPITemplate, [Subject], [Detail], [Header], [Footer], [FromUseSender], [FromAddress], [ReplyToUseSender], [ReplyToAddress], [Language], [FilePath], [FileExt], [FilePrefix], CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT ScreenId FROM tblSysScreen WHERE SystemType = 'D' AND FeatureType = 'QE' AND ScreenCode = 'Dms-eSignature-QE'),
		(SELECT DataSourceID FROM tblQEDataSource WHERE SystemType = 'D' AND DataSourceName = 'Disclosure' AND ViewName = 'vwQE_Dms_Disclosure'),
		'eSignature Generic Template',
		null, null, 
		0, 1, 1,
		'Signature Request',
		'Please sign the attached document',
		null, null, 
		0, null, 0, null,
		'English', null, null, null,
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)

	INSERT INTO tblQERecipient (QESetupID, RoleSourceID, SendAs, IsDefault, OrderOfEntry, RoutingOrder, AnchorCode, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES (
		(SELECT q.QESetupID FROM tblQEMain q INNER JOIN tblSysScreen s ON q.ScreenId = s.ScreenId WHERE s.SystemType = 'D' AND s.FeatureType = 'QE' AND s.ScreenCode = 'Dms-eSignature-QE' AND q.TemplateName = 'eSignature Generic Template'),
		(SELECT RoleSourceID FROM tblQERoleSource WHERE SystemType = 'D' AND RoleType = 'I' AND RoleName = 'Inventor'),
		'To',
		0, 1,
		0, null, 
		'tnguyen', 'tnguyen', GETDATE(), GETDATE()
	)
END
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'EnvelopeStatus'
          AND Object_ID = Object_ID(N'dbo.tblSharePointFileSignature'))
BEGIN
    ALTER TABLE tblSharePointFileSignature
	ADD [EnvelopeStatus] [nvarchar](50) NULL
END
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'EnvelopeStatus'
          AND Object_ID = Object_ID(N'dbo.tblDocFileSignature'))
BEGIN
    ALTER TABLE tblDocFileSignature
	ADD [EnvelopeStatus] [nvarchar](50) NULL
END
GO


/****** Object:  Table [dbo].[tblDocFileSignatureRecipient]    Script Date: 1/24/2024 11:45:01 AM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblDocFileSignatureRecipient]') AND type in (N'U'))
DROP TABLE [dbo].[tblDocFileSignatureRecipient]
GO

/****** Object:  Table [dbo].[tblDocFileSignatureRecipient]    Script Date: 1/24/2024 11:45:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblDocFileSignatureRecipient](
	[RepId] [int] IDENTITY(1,1) NOT NULL,
	[EnvelopeId] [nvarchar](255) NULL,	
	[RecipientId] [int] NULL,
	[RecipientName] [nvarchar](255) NULL,
	[Email] [nvarchar](255) NULL,
	[RoutingOrder] [int] NULL,
	[Status] [nvarchar](25) NULL,
	[RecipientType] [nvarchar](15) NULL,
	[SentDate] [datetime2](7) NULL,
	[SignedDate] [datetime2](7) NULL,
	[CreatedBy] [nvarchar](50) NULL,
	[UpdatedBy] [nvarchar](50) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL
 CONSTRAINT [PK_tblDocFileSignatureRecipient] PRIMARY KEY NONCLUSTERED 
(
	[RepId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblDocFileSignatureRecipient] ADD  CONSTRAINT [DF_tblDocFileSignatureRecipient_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblDocFileSignatureRecipient] ADD  CONSTRAINT [DF_tblDocFileSignatureRecipient_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

/* ty 20240123 end*/

/* ronald 01252024*/
CREATE or ALTER FUNCTION [dbo].[fnCountNumberCharacterInString]
(
  @string nvarchar(max),
  @character nchar(1)
)
RETURNS int
BEGIN

DECLARE @count int

  SELECT
    @count = LEN(@string) - LEN(
      REPLACE(
        @string,
        @character,
        ''
      )
    )
  RETURN @count
END
go

ALTER     PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordKey,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.RecordId=inv.InvId,lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPatInvention inv on inv.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'

		Update lg Set lg.RecordId=ca.AppId,lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=t4.CaseNumber and ca.Country=t4.Country and ca.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.RecordId=tmk.TmkId,lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Trademark') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=t4.CaseNumber and tmk.Country=t4.Country and tmk.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.RecordId=gm.MatId,lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='General Matter') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMMatter gm on gm.CaseNumber=t4.CaseNumber and gm.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase,[3] as ActionType, [4] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMActionDue act on act.CaseNumber=t4.CaseNumber and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase,[3] as CostType, [4] as InvoiceNumber, [5] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.RecordId=dms.DMSId,lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblDMSDisclosure dms on dms.DisclosureNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.RecordId=pac.PacId,lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPacClearance pac on pac.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Patent Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.RecordId=tc.TmcId,lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblTmcClearance tc on tc.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Trademark Request'
	End

	
    --Declare @DriveItemIds as TVP_RecIdString
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) --Output inserted.DriveItemId Into @DriveItemIds          
	Select lg.DriveItemId,substring(lg.[FileName],charindex('.',lg.[FileName])+1,5),
	lg.[FileName],lg.IsImage,0,@CreatedBy,@CreatedBy,getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)
	

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,@CreatedBy,@CreatedBy,getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId)           
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,@CreatedBy,@CreatedBy, getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1           
	
	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go

/* ronald 01252024 end*/

/* ty 20240125 */
/****** Object:  StoredProcedure [dbo].[procAudWebReport]    Script Date: 1/25/2024 9:48:34 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


-----------------------------------------------------------------
-- AUDIT TRAIL proc for export data
-----------------------------------------------------------------
-- 01-22-2021 (tn) - R9
-----------------------------------------------------------------

ALTER   PROC [dbo].[procAudWebReport] (
	@systemType nvarchar(3), 
	@tableId int = 0,
	@tranxType nvarchar(3) = '', 
	@userName nvarchar(256) ,
	@fromTranxDate datetime = Null, 
	@toTranxDate datetime = Null, 
	@caseNumber varchar(50) = Null,
	@country varchar(5) = Null,
	@subCase varchar(10) = Null,
	@disclosureNumber varchar(50) = Null,
	@Remarks nvarchar(max) = null	
)
AS
Begin
	Set NoCount On 
	Declare @LogTable varchar(50)
	Declare @sql nvarchar(max), @where nvarchar(max) = ''
	Declare @offsetRows int 
	Declare @hasDataFilter bit = 0

	If (ISNULL(@Remarks, '') <> '')
		Set @hasDataFilter = 1

	Select Top 1 @LogTable = LogTable From tblAudTables Where SystemType = @systemType 

	Set @sql = 'Select [log].AudTrailId, tbl.DisplayName as [TableName], [log].UserName, [log].TranxDate, ' +
					'Case [log].TranxType When ''upd'' Then ''Update'' When ''del'' Then ''Delete'' Else '''' End As TranxType ' +
					', PKey AS PrimaryKey, UpdatedFields, OldValues, NewValues ' +
				'From  ' + @LogTable + ' AS [log] Inner Join tblAudTables AS tbl ON [log].TableId = tbl.TableId'
	
	If IsNull(@tableId, 0) > 0  Set @where += ' And (log.TableId = ' + cast(@tableId as nvarchar) + ')'
	If IsNull(@tranxType, '') <> ''  Set @where += ' And (TranxType = ''' + @tranxType + ''')'
	If IsNull(@userName, '') <> ''  Set @where += ' And (UserName Like ''' + @userName + ''')'
	If @fromTranxDate Is Not Null Set @where += ' And (TranxDate >= CONVERT(DATETIME, ''' + convert(varchar, @fromTranxDate, 120) + ''', 102))'
	If @toTranxDate Is Not Null Begin
		Set @toTranxDate = DateAdd (day, 1, @toTranxDate)		
		Set @where += ' And (TranxDate < CONVERT(DATETIME, ''' + convert(varchar, @toTranxDate, 120) + ''', 102))'
	End

	If IsNull(@caseNumber, '') <> ''  Set @where += ' And (''|'' + [Pkey] + ''|'' Like ''%|CaseNumber~' + @caseNumber + '|%'')'
	If IsNull(@country, '') <> ''  Set @where += ' And (''|'' + [Pkey] + ''|'' Like ''%|Country~' + @country + '|%'')'
	If IsNull(@subCase, '') <> ''  Set @where += ' And (''|'' + [Pkey] + ''|'' Like ''%|SubCase~' + @subCase + '|%'')'
	If IsNull(@disclosureNumber, '') <> ''  Set @where += ' And (''|'' + [Pkey] + ''|'' Like ''%|DisclosureNumber~' + @disclosureNumber + '|%'')'
	
	If @where > '' Set @sql += ' Where ' + Substring(@where, 5, Len(@where)-4)
	
	-- set order by
	Set @sql += ' Order By AudTrailId'

	-- apply paging
	--If @pageSize > 0 Begin
	--	Set @offsetRows = (@page - 1) * @pageSize
	--	Set @sql += ' Offset ' + cast(@offsetRows as varchar) + ' Rows Fetch Next ' + cast(@pageSize as varchar) + ' Rows Only'
	--End
	--print @sql
	--Exec (@sql)
	Declare @tmpTable Table (AudTrailId int, TableName nvarchar(25), UserName nvarchar(150), TranxDate DateTime2(7), TranxType nvarchar(15), PrimaryKey nvarchar(1000), UpdatedFields nvarchar(max), OldValues nvarchar(max), NewValues nvarchar(max))        

	Insert into @tmpTable (AudTrailId, TableName, UserName, TranxDate, TranxType, PrimaryKey, UpdatedFields, OldValues, NewValues)
	Exec (@sql)
	
	If @hasDataFilter = 1 
	Begin
		Declare @tmpIds Table (AudTrailId int)

		-- parse updated/deleted data
		Declare @tmpFields Table ( Id int Identity (1,1), AudTrailId int, Ordinal int, FieldName varchar(100))
		Declare @tmpOldValues Table ( Id int Identity (1,1), AudTrailId int, Ordinal int, OldValue nvarchar(max))
		Declare @tmpNewValues Table ( Id int Identity (1,1), AudTrailId int, Ordinal int, NewValue nvarchar(max))

		--Only get the fields needed for filter
		Insert into @tmpFields (AudTrailId, Ordinal, FieldName)
		Select AudTrailId, ordinal, [value]
		From @tmpTable cross apply string_split(UpdatedFields, '|', 1)
		--Filters
		Where (@Remarks Is Null Or [value] = 'Remarks')

		Insert into @tmpIds (AudTrailId)
		Select Distinct t.AudTrailId
		From @tmpTable as t cross apply string_split(OldValues, '|', 1) as tmp
		Inner Join @tmpFields as f on t.AudTrailId = f.AudTrailId And f.Ordinal = tmp.ordinal
		--Filters
		Where (@Remarks Is Null Or tmp.[value] LIKE @Remarks)
	
		Insert into @tmpIds (AudTrailId)
		Select Distinct t.AudTrailId
		from @tmpTable as t cross apply string_split(NewValues, '|', 1) as tmp
		Inner Join @tmpFields as f on t.AudTrailId = f.AudTrailId And f.Ordinal = tmp.ordinal		
		--Filters
		Where (@Remarks Is Null Or tmp.[value] LIKE @Remarks)

		Select TableName, UserName, TranxDate, TranxType, PrimaryKey, UpdatedFields, OldValues, NewValues 
		From @tmpTable tmp
		Inner Join (select distinct AudTrailId from @tmpIds) id on tmp.AudTrailId = id.AudTrailId		
	End
	Else 
	Begin
		Select TableName, UserName, TranxDate, TranxType, PrimaryKey, UpdatedFields, OldValues, NewValues From @tmpTable		
	End	
End

GO

/****** Object:  StoredProcedure [dbo].[procWebTmkCostEstimatorPrintScreen]    Script Date: 1/25/2024 11:09:26 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER                                                                     PROCEDURE [dbo].[procWebTmkCostEstimatorPrintScreen]
	(	 
		@IDs varchar(max) = null
		, @PrintRemarks bit = null
		, @LayoutFormat int = 0 --0 Summary/ 1 Details
		, @PrintChart bit = 0
		, @ShowBudget bit = 0
		, @PrintMap bit = 0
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
	
	DECLARE @t TABLE ([KeyId] [int] NOT NULL PRIMARY KEY )

	INSERT INTO @t([KeyId])
	SELECT DISTINCT [ce].[KeyId]
	FROM [tblTmkCostEstimator] [ce] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ce].[KeyId] = [t].[Id]

	Declare @CostDetail TABLE (KeyId INT, [Source] varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), [Description] nvarchar(max), Answer nvarchar(max), DataType int, Cost float)
	
	Insert Into @CostDetail
	Select KeyId, [Source], CECountryId, CostId, CCId, IsChild, Country, CountryName, [Description], Answer, DataType, Cost From [fnTmkGetCostEstimatorCostDetail]()

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY CE_KeyId) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY CE_KeyId ORDER BY 
				CE_CostEstimatorName
				, DATA_KeyId desc, DATA_EntityId
				) AS DATA_OrderOfEntry, *
				--, CEC_KeyId desc
				--, CEC_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(-- 0 CountryApplication
	SELECT DISTINCT [ce].[KeyId] AS CE_KeyId
	    , [ce].[Name] AS CE_CostEstimatorName, [CE_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId)
		--, [ce].[Applicant] AS CE_Applicant
		, [ce].[ApplicationType] AS CE_ApplicationType
		, [tmk].[TrademarkName] AS CE_BaseTitle, [tmk].[TrademarkStatus] AS CE_BaseTrademarkStatus
		, [tmk].[ParentFilDate] AS CE_BasePriorityDate
		--, [ce].[FileEPO] AS CE_FileEPO, [ce].[FilePCT] AS CE_FilePCT
		, [ce].[ProjectedFilDate] AS CE_ProjectedFilDate
		, CASE	WHEN @PrintRemarks IS NULL THEN ''
				WHEN @PrintRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ce].[Remarks],''), 32767),ISNULL([ce].[Remarks],'')) 
		  END AS [CE_Remarks]	
		, ce.CreatedBy AS CE_CreatedBy, ce.DateCreated AS CE_DateCreated, ce.UpdatedBy AS CE_UpdatedBy, ce.LastUpdate AS CE_LastUpdate
		, [CE_Countries] = CASE WHEN @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(ctry.CEC_Country,'')
								+@FieldDelimiter+' '+ISNULL(ctry.CEC_CountryName,'')
								+@FieldDelimiter+' '+ISNULL(ctry.CEC_CaseType,'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_CountryCost],0)),'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_TotalCost],0)),'')
								+Case When @LayoutFormat = 1 Then @FieldDelimiter+' '+ISNULL(ctry.[CEC_CostDetails],'') Else '' End
								)
								FROM ( 
								SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
								, [cec].[KeyId] AS [CEC_KeyId]
								, [cec].[Country] AS [CEC_Country]
								, [c].[CountryName] AS [CEC_CountryName]
								, [cec].[CaseType] AS [CEC_CaseType]
								, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
								, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
								, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
									, [CEC_CostDetails] = STUFF((SELECT ( Char(10)+'          ' + 
									ISNULL(detail.Stage,'')+@FieldDelimiter+' ' +
									ISNULL(detail.CostType,'')+@FieldDelimiter+' ' +
									ISNULL(detail.Description,'')+@FieldDelimiter+' '+
									Case When IsNull(detail.Answer,'')='' Then ''
									When detail.DataType = 1 Or detail.DataType = 2 Then ISNULL(FORMAT(Cast(detail.Answer AS datetime2),@SettingDateFormat,@SettingLanguageCode),'')
									When detail.DataType = 4 Then detail.Answer
									Else detail.Answer
									End
										+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(detail.Cost,0)),''))
										FROM ( 
										Select costdetail.Answer, costdetail.DataType, costdetail.Description, costdetail.Cost
										, CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
											When costdetail.Source = 'F' Then 'Fee'
											End
										, Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
											When costdetail.Source = 'F' Then ''
											End
										, ROW_NUMBER() OVER(PARTITION BY costdetail.[KeyId], costdetail.[Country] ORDER BY costdetail.CostId, costdetail.IsChild) AS OrderOfEntry
										From @CostDetail costdetail
										LEFT JOIN [tblTmkCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
										LEFT JOIN [tblTmkCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId
										WHERE costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country AND @LayoutFormat = 1
										) AS detail
        										Order by detail.OrderOfEntry
        										FOR XML PATH( '' )), 1, 0, '')
								, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId] ORDER BY [cec].[Country]) AS CEC_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
								LEFT JOIN [tblTmkCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
								LEFT JOIN 
									(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
									, bm.ForecastCost
									, RealCost = sum(ct.InvoiceAmount)
									, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
									From @t [t]
									INNER JOIN [tblTmkCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
									INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
									LEFT JOIN [tblTmkBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
									LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, tmk.Country,tmk.CaseType, ct.CurrencyType FROM [tblTmkCostTracking] [ct]  WITH (NOLOCK))
									
									AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
									AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
									where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
									group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
								) AS ctry
								WHERE ctry.CEC_KeyId = ce.KeyId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblTmkCostEstimator] [ce] WITH (NOLOCK) ON [ce].[KeyId] = [t].[KeyId]
	LEFT JOIN  [tblTmkTrademark] [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [ce].[TmkId]
	LEFT JOIN [tblTmkTrademarkStatus] [as] WITH (NOLOCK) ON [tmk].[TrademarkStatus] = [as].[TrademarkStatus]
	LEFT JOIN [tblTmkCountry] [c] WITH (NOLOCK) ON [tmk].[Country] = [c].[Country]
	
		) AS MainTable

	LEFT JOIN
	(select DATA_KeyId = CASE WHEN CEC_KeyId IS NOT null THEN CEC_KeyId
					 END,
			DATA_EntityId = CASE WHEN CEC_EntityId IS NOT null THEN CEC_EntityId
					 END
	, * from
	(
	--2 Countries
	SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
		, [cec].[KeyId] AS [CEC_KeyId]
		, [cec].[Country] AS [CEC_Country]
		, [c].[CountryName] AS [CEC_CountryName]
		, [cec].[CaseType] AS [CEC_CaseType]
		, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
		, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
		, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
		, ctryct.CurrencyType AS CEC_CtryCurrencyType
		, ctryct.ExchangeRate AS CEC_CtryExchangeRate
		, costdetail.Source AS [CEC_Source]
		, CEC_CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End
		, CEC_Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'F' Then ''
							  End
		, costdetail.[Description] AS [CEC_Description]
		, costdetail.[Answer] AS [CEC_Answer]
		, costdetail.[DataType] AS [CEC_DataType]
		, costdetail.[Cost] AS [CEC_Cost]
, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId], [cec].[CECountryId] ORDER BY [cec].[Country] desc, 
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'F' Then ''
							  End desc
							  ,
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End desc
							  , costdetail.CostId desc, costdetail.IsChild desc ) AS CEC_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
	LEFT JOIN [tblTmkCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
	LEFT JOIN 
	(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
	, bm.ForecastCost
		, RealCost = sum(ct.InvoiceAmount)
		, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
		From @t [t]
		INNER JOIN [tblTmkCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
		INNER JOIN [tblTmkCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
		LEFT JOIN [tblTmkBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
		LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, tmk.Country,tmk.CaseType, ct.CurrencyType FROM [tblTmkCostTracking] [ct]  WITH (NOLOCK)
		INNER JOIN [tblTmkTrademark] [tmk]  WITH (NOLOCK)  ON [tmk].[TmkId] = [ct].[TmkId])
		AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
		AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
		where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
		group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
	LEFT JOIN @CostDetail AS costdetail ON costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country
	LEFT JOIN [tblTmkCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
	LEFT JOIN [tblTmkCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId

	LEFT JOIN (Select distinct cec3.KeyId, cec3.EntityId, ctryct3.CurrencyType, ctryct3.ExchangeRate FROM @t [t3] 
	INNER JOIN [tblTmkCostEstimatorCountry] cec3 WITH (NOLOCK) ON [t3].[KeyId] = [cec3].[KeyId]
	LEFT JOIN @CostDetail AS costdetail3 ON costdetail3.Source = 'C' AND cec3.CECountryId = costdetail3.CECountryId
	LEFT JOIN [tblTmkCECountrySetup] AS ctrysetup3 ON ctrysetup3.CECountryId = costdetail3.CECountryId
	LEFT JOIN tblCurrencyType AS ctryct3 ON ctrysetup3.CurrencyType = ctryct3.CurrencyType
	) AS ctryct ON t.KeyId = ctryct.KeyId AND cec.EntityId = ctryct.EntityId
	WHERE (@ElementOutput<>1 OR @ReportFormat=1)
	) AS Countries
		
	) AS SubTable
	ON MainTable.CE_KeyId = SubTable.DATA_KeyId
	) AS DataTable

GO

/****** Object:  UserDefinedFunction [dbo].[fnTmkGetCostEstimatorCostDetail]    Script Date: 1/25/2024 11:00:58 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER           function [dbo].[fnTmkGetCostEstimatorCostDetail](
)
RETURNS @Result TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float, CostType nvarchar(30))
AS 

BEGIN

-- Source: C for Country Cost, G for General Cost, F for Fee.

declare @QuestionList table ( KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max)
	, DataType int, DefaultValue nvarchar(max), Cost money, AltCost money, MultCost money, Opts nvarchar(2), ExchangeRate float
	, AllowanceRate float, IsChild bit, ActualCost float, ConvertedCost float, CostType nvarchar(30))

INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, 0, cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0, ActualCost = CAST(0 AS float), ConvertedCost = CAST(0 AS float), cc.CostType
--INTO #QuestionList
From tblTmkCEQuestionCountry qc WITH(NOLOCK) 
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType <> 5 and cc.DataType <> 6 and qc.CCId is null

INSERT INTO @QuestionList
Select distinct qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, ccc.CDescription, qc.Answer, cc.DataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1, ActualCost = 0, ConvertedCost = 0, cc.CostType
From tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 and ccc.CDataType = 4 and qc.CCId is not null



declare @CountryListWithRate table ( KeyId INT, CECountryId INT, Country varchar(5), CountryName varchar(50), ExchangeRate float, AllowanceRate float, CaseType varchar(8))

INSERT INTO @CountryListWithRate
select distinct q.KeyId, q.CECountryId, q.Country, CountryName, ExchangeRate, AllowanceRate, cs.CaseType
From @QuestionList q 
INNER JOIN tblTmkCostEstimator ce WITH(NOLOCK) ON q.KeyId = ce.KeyId
INNER JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON q.CECountryId = cs.CECountryId

----select * from #CountryListWithRate

--FeeSetupName and GeneralSetupName START
/*
FeeSetupName and GeneralSetupName are setup in tblClient;
If ContactPerson is linked to only 1 client, use settings from Client - use Default if settings from Client are null
If ContactPerson is not linked to any client, check TmkId/DDId from tblTmkCostEstimator to link to a Client record - if all are null, use Default
If ContactPerson is linked to multiple client, same as above - check TmkId/DDId
*/
DECLARE @FeeGeneralSetup table ( KeyId INT, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100))

--Get all KeyIds that need to check from Base Trademark (TmkId/DDId)
--ContactPerson is not linked to any client OR ContactPerson is linked to multiple clients
DECLARE @FeeGeneralSetupBaseTmk TABLE (KeyId int, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100), ClientId int)
INSERT INTO @FeeGeneralSetupBaseTmk(KeyId, FeeSetupName, GeneralSetupName, ClientId)
SELECT DISTINCT c.KeyId, cl.TmkCEFeeSetupName, ce.CostSetup, ISNULL(cc.ClientID, 0)
		FROM tblTmkCostEstimator c
		INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
		INNER JOIN tblCPiUserEntityFilter uef WITH(NOLOCK) ON uef.UserId = u.Id
		LEFT JOIN tblClientContact cc WITH(NOLOCK) ON uef.EntityId = cc.ContactID
		LEFT JOIN tblClient cl WITH(NOLOCK) ON cc.ClientID = cl.ClientID
		LEFT JOIN tblTmkCEGeneralSetup ce WITH(NOLOCK) ON cl.TmkCEGeneralId = ce.CEGeneralId
		WHERE u.UserType = 2 AND c.UserId IS NOT NULL 

--Get settings from records w/o dups; use Default if null
--Get all KeyIds where ContactPeron is linked to only 1 client - use Default if null
INSERT INTO @FeeGeneralSetup (KeyId)
SELECT KeyId FROM @FeeGeneralSetupBaseTmk WHERE ClientId <> 0 GROUP BY KeyId HAVING count(*) = 1

UPDATE main
SET main.FeeSetupName = ISNULL(sub.FeeSetupName, 'Default'), main.GeneralSetupName = ISNULL(sub.GeneralSetupName, 'Default')
FROM @FeeGeneralSetup main
INNER JOIN @FeeGeneralSetupBaseTmk sub ON main.KeyId = sub.KeyId

DELETE FROM @FeeGeneralSetupBaseTmk WHERE KeyId IN (SELECT KeyId FROM @FeeGeneralSetup)

--Process @FeeGeneralSetupBaseTmk - try to link to Client from TmkId/DDId
DECLARE @TempKeyId int, @TmkId int, @DDId int
DECLARE crs CURSOR FOR 
SELECT KeyId, ISNULL(TmkId, 0), ISNULL(DDId, 0)
FROM tblTmkCostEstimator WHERE KeyId IN (SELECT DISTINCT KeyId FROM @FeeGeneralSetupBaseTmk)
OPEN crs  
FETCH NEXT FROM crs INTO @TempKeyId, @TmkId, @DDId
WHILE @@FETCH_STATUS = 0  
BEGIN  
      --Check from InvId
	  IF (@TmkId > 0) 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.TmkCEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblTmkTrademark tmk 
		LEFT JOIN tblClient cl WITH(NOLOCK) ON tmk.ClientID = cl.ClientID
		LEFT JOIN tblTmkCEGeneralSetup ce WITH(NOLOCK) ON cl.TmkCEGeneralId = ce.CEGeneralId
		WHERE tmk.TmkId = @TmkId
	  END	  
	  --Check from DDId (Foreign Filing)
	  ELSE IF (@DDId > 0)
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.TmkCEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblTmkDueDate dd 
		INNER JOIN tblTmkActionDue ad WITH(NOLOCK) ON dd.ActId = ad.ActId		
		INNER JOIN tblTmkTrademark tmk WITH(NOLOCK) ON tmk.TmkId = ad.TmkId
		LEFT JOIN tblClient cl WITH(NOLOCK) ON tmk.ClientID = cl.ClientID
		LEFT JOIN tblTmkCEGeneralSetup ce WITH(NOLOCK) ON cl.TmkCEGeneralId = ce.CEGeneralId
		WHERE dd.DDId = @DDId
	  END
	  --If everything is null, use Default
	  ELSE 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		VALUES (@TempKeyId, 'Default', 'Default')
	  END

      FETCH NEXT FROM crs INTO @TempKeyId, @TmkId, @DDId 
END 
CLOSE crs  
DEALLOCATE crs 

--Use Default for non-ContactPerson
INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
SELECT DISTINCT c.KeyId, 'Default', 'Default'
FROM tblTmkCostEstimator c
INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
LEFT JOIN @FeeGeneralSetup fee ON fee.KeyId = c.KeyId
WHERE u.UserType <> 2 AND fee.KeyId IS NULL

--Get General costs from @FeeGeneralSetup
INSERT INTO @QuestionList
select clwr.KeyId, 'G', gc.CEGeneralId, gc.CostId, 0, clwr.Country, clwr.CountryName, gc.[Description], gc.DefaultValue AS Answer, gc.DataType, gc.DefaultValue
, gc.Cost, gc.AltCost, gc.MultCost, gc.Opts, 1 AS ExchangeRate
, 0 AS AllowanceRate, IsChild = 0, ActualCost = 0, ConvertedCost = 0, gc.CostType
From @CountryListWithRate clwr
INNER JOIN @FeeGeneralSetup qg ON clwr.KeyId=qg.KeyId
INNER JOIN tblTmkCEGeneralSetup gs WITH(NOLOCK) ON qg.GeneralSetupName = gs.CostSetup
INNER JOIN tblTmkCEGeneralCost gc WITH(NOLOCK) ON gs.CEGeneralId=gc.CEGeneralId
--FeeSetupName and GeneralSetupName END


--SELECT * FROM #QuestionList
--order by KeyId

--DataType is String(0) or Date(1)
Update @QuestionList
Set ActualCost = Cost
where DataType in (0, 1)

--DataType is DateRange(2)
UPDATE @QuestionList
SET ActualCost = CASE WHEN CAST(Answer AS datetime) = cast('1753-1-1' as datetime) Or DefaultValue LIKE '%null%' Then 0
					WHEN CAST(Answer AS datetime)>=CASE When LEFT(DefaultValue,11) NOT LIKE '%;%' THEN CAST(LEFT(DefaultValue,11) AS DATETIME) ELSE cast('1753-1-1' as datetime) END
AND CAST(Answer AS datetime)<=CASE When RIGHT(DefaultValue,11) NOT LIKE '%;%' THEN CAST(RIGHT(DefaultValue,11) AS DATETIME) ELSE cast('9999-12-31' as datetime) END THEN Cost ELSE AltCost END 
from @QuestionList Where DataType = 2 
AND ISNULL(Answer,'')<>'' AND ISNULL(DefaultValue,'')<>'' AND DefaultValue LIKE '%;%'

--DataType is Numeric(3)
UPDATE @QuestionList
SET ActualCost = CASE WHEN (Opts='=' AND CAST(Answer AS decimal) = CAST(DefaultValue AS decimal))
			OR (Opts='<' AND CAST(Answer AS decimal) < CAST(DefaultValue AS decimal))
			OR (Opts='<=' AND CAST(Answer AS decimal) <= CAST(DefaultValue AS decimal))
				Then
					CASE WHEN MultCost > 0 Then Cost + (CAST(Answer AS decimal)*MultCost) Else Cost End
			WHEN (Opts='>' AND CAST(Answer AS decimal) > CAST(DefaultValue AS decimal))
			OR (Opts='>=' AND CAST(Answer AS decimal) >= CAST(DefaultValue AS decimal))
				Then
					CASE WHEN MultCost > 0 Then Cost + ((CAST(Answer AS decimal) - CAST(DefaultValue AS decimal))*MultCost) Else Cost End
				Else
				AltCost
				End
from @QuestionList Where DataType = 3 AND ISNULL(Answer,'')<>''

--DataType is Boolean(4)
UPDATE @QuestionList
SET ActualCost = Case When IsChild = 0 
							Then Case When Answer = DefaultValue Then Cost Else AltCost End
				      When IsChild = 1 AND CostId > 0
							Then Case When ISNULL((SELECT top 1 Answer From @QuestionList t2 Where t2.CostId=t1.CostId AND t2.IsChild=0),'') <> ''
									Then Case When Answer = DefaultValue
										Then CASE WHEN ISNULL((SELECT top 1 Answer From @QuestionList t2 Where t2.CostId=t1.CostId AND t2.IsChild=0),'') <> 'yes'
												Then AltCost
												Else Cost End
									Else 0 End
							Else 0 End
					  Else 0 End
FROM @QuestionList t1 WHERE DataType = 4 AND ISNULL(Answer,'')<>''

--Get Specific Cost
--DataType is Selection(5)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					ISNULL(ccc.CCost, 0)					
				End
, ConvertedCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0))
				End
, cc.CostType
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId AND qc.Answer = ccc.CDescription
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 5

--DataType is NumericRange(6)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')<>''  THEN CAST(0 as float)
				ELSE 
					CASE WHEN ISNULL(ccc.CAltValue, '') = '' 
						THEN
							CASE WHEN (ccc.COpts='>' OR ccc.COpts='>=') AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal)
								THEN
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0))
								ELSE
									(ISNULL(ccc.CCost, 0) + CAST(qc.Answer AS decimal)*ISNULL(ccc.CMultCost,0))
								END
						ELSE
							CASE WHEN ccc.COpts='>' OR ccc.COpts='>='
								THEN 
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0))
								ELSE
									(ISNULL(ccc.CCost, 0) + (CAST(qc.Answer AS decimal)-CAST(ccc.CAltValue AS decimal))*ISNULL(ccc.CMultCost,0))
								END
						END
				END
, ConvertedCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')=''  THEN CAST(0 as float)
				ELSE 
					CASE WHEN ISNULL(ccc.CAltValue, '') = '' 
						THEN
							CASE WHEN (ccc.COpts='>' OR ccc.COpts='>=') AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal)
								THEN
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								ELSE
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + CAST(qc.Answer AS decimal)*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								END
						ELSE
							CASE WHEN ccc.COpts='>' OR ccc.COpts='>='
								THEN 
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								ELSE
									(ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)) + (CAST(qc.Answer AS decimal)-CAST(ccc.CAltValue AS decimal))*ISNULL(ccc.CMultCost,0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
								END
						END
				END
, cc.CostType
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId 
AND ISNULL(qc.Answer,'')<>''
AND ISNULL(ccc.CDefaultValue,'') <> ''
AND ((ISNULL(ccc.CAltValue, '') = '' 
		AND ((ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal))
			OR (ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal))
		))
OR (ISNULL(ccc.CAltValue, '') <> ''
		AND ((ccc.COpts = '>' AND ccc.CAltOpts = '<' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) < CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '>' AND ccc.CAltOpts = '<=' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) <= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '>=' AND ccc.CAltOpts = '<=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) <= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<' AND ccc.CAltOpts = '>' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) > CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<' AND ccc.CAltOpts = '>=' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) >= CAST(ccc.CAltValue AS decimal))
			OR (ccc.COpts = '<=' AND ccc.CAltOpts = '>=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) AND CAST(qc.Answer AS decimal) >= CAST(ccc.CAltValue AS decimal))
		)))
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 6 AND ccc.CActiveSwitch=1

-- Sub Numeric Cost

declare @SNCParentList table ( KeyId INT, CostId INT, Country varchar(5), CountryName varchar(50), Answer nvarchar(max))

INSERT INTO @SNCParentList
Select qc.KeyId, qc.CostId, cs.Country, c.CountryName, qc.Answer
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 AND qc.CCId is null AND ISNULL(qc.Answer,'')<>''


INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, ccc.CDescription, qc.Answer, ccc.CDataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1
, ActualCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					CASE WHEN ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+CAST(qc.Answer AS decimal)*ccc.CMultCost
						WHEN ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*ccc.CMultCost
						WHEN ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) 
							Then ccc.CCost+ccc.CAltCost+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*ccc.CMultCost
						Else 0
						End
				End
, ConvertedCost = CASE WHEN ISNULL(qc.Answer,'')='' OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					CASE WHEN ccc.COpts = '=' AND CAST(qc.Answer AS decimal) = CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+CAST(qc.Answer AS decimal)*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '>' AND CAST(qc.Answer AS decimal) > CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '>=' AND CAST(qc.Answer AS decimal) >= CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(qc.Answer AS decimal)-CAST(ccc.CDefaultValue AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '<' AND CAST(qc.Answer AS decimal) < CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						WHEN ccc.COpts = '<=' AND CAST(qc.Answer AS decimal) <= CAST(ccc.CDefaultValue AS decimal) 
							Then (ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(ISNULL(ccc.CAltCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))+(CAST(ccc.CDefaultValue AS decimal)-CAST(qc.Answer AS decimal))*(ISNULL(ccc.CMultCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0)))
						Else 0
						End
				End
, cc.CostType
From
tblTmkCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblTmkCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblTmkCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId 
LEFT JOIN tblTmkCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblTmkCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
INNER JOIN @SNCParentList p ON p.KeyId = qc.KeyId and p.CostId = qc.CostId
AND NOT (p.Answer = 'yes' AND ccc.CCost=0 AND ccc.CAltCost > 0) AND NOT (p.Answer = 'no' AND ccc.CCost>0 AND ccc.CAltCost = 0)
where --keyid
cc.DataType = 4 AND ccc.CDataType = 3 AND qc.CCId is not null


-- FEE COST
Declare @now datetime
Set @now = GETDATE()

INSERT INTO @QuestionList
SELECT c.KeyId, 'F', 0, 0, 0, c.Country, c.CountryName, Description = cef.CEFeeSetupName, 'Fee' AS Answer, 0 AS DataType, 0 AS DefaultValue
, 0 AS Cost, 0 AS AltCost, 0 AS MultCost, '' AS Opts, c.ExchangeRate
, c.AllowanceRate, IsChild = 0, ActualCost = cefd.Amount, ConvertedCost = 0, 'Fee' AS CostType 
FROM @CountryListWithRate c 
INNER JOIN tblTmkCEFee_Dtl cefd WITH(NOLOCK) ON c.Country=cefd.Country 
												AND (c.CaseType = cefd.CaseType OR ISNULL(cefd.CaseType,'') = '') 												
INNER JOIN tblTmkCEFee cef WITH(NOLOCK) ON  cef.FeeSetupId = cefd.FeeSetupId
INNER JOIN @FeeGeneralSetup fgl ON c.KeyId = fgl.KeyId AND cef.CEFeeSetupName = fgl.FeeSetupName
WHERE (cefd.EffFromDate is null or @now>=cefd.EffFromDate) 
AND (cefd.EffToDate is null or @now<=cefd.EffToDate) 




INSERT INTO @Result
SELECT KeyId, Source, CECountryId, CostId, CCId, IsChild, Country, CountryName, [Description], Answer, DataType, 
	Cost = Case When ActualCost <> 0 Then ActualCost*(ExchangeRate+AllowanceRate) Else ConvertedCost End,
	CostType
FROM @QuestionList

RETURN
END
GO
/* ty 20250125 end */

/* ronald 01262024*/

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordKey,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.RecordId=inv.InvId,lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPatInvention inv on inv.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'

		Update lg Set lg.RecordId=ca.AppId,lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=t4.CaseNumber and ca.Country=t4.Country and ca.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.RecordId=tmk.TmkId,lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Trademark') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=t4.CaseNumber and tmk.Country=t4.Country and tmk.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5],[6])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.Country=t4.Country and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.RecordId=gm.MatId,lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='General Matter') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '%~%' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMMatter gm on gm.CaseNumber=t4.CaseNumber and gm.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase,[3] as ActionType, [4] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMActionDue act on act.CaseNumber=t4.CaseNumber and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId,lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase,[3] as CostType, [4] as InvoiceNumber, [5] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, 
			Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
			From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Cost') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMCostTracking cost on cost.CaseNumber=t4.CaseNumber and cost.SubCase=t4.Subcase
		and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.RecordId=dms.DMSId,lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblDMSDisclosure dms on dms.DisclosureNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.RecordId=pac.PacId,lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPacClearance pac on pac.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Patent Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.RecordId=tc.TmcId,lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblTmcClearance tc on tc.CaseNumber=lg.RecordKey Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and 
		lg.DocLibraryFolder='Trademark Request'
	End

	
    --Declare @DriveItemIds as TVP_RecIdString
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) --Output inserted.DriveItemId Into @DriveItemIds          
	Select lg.DriveItemId,substring(lg.[FileName],charindex('.',lg.[FileName])+1,5),
	lg.[FileName],lg.IsImage,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

	Begin Tran
    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId)           
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1           
	
	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go


if not exists(SELECT 1 FROM sys.indexes WHERE name='IX_tblDocFile' AND object_id = OBJECT_ID('[dbo].[tblDocFile]'))
begin
  CREATE NONCLUSTERED INDEX [IX_tblDocFile] ON [dbo].[tblDocFile]
	(
		[DriveItemId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
end
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'DocId' AND Object_ID = Object_ID(N'dbo.tblFRIFWExtract'))
 begin
    ALTER TABLE tblFRIFWExtract
    Add DocId int
end
go

create or ALTER   PROC [dbo].[procFR_GenDoc_IDS] (
		@DocId int,
		@AppId int,
		@CreatedBy varchar(20)
)
As 
Begin
	Set NoCount On
	

	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table
	
    --US references
	Select xtrk.* into #IDSUSDocsCited1  From tblFRIFWExtract  cross apply openjson(replace(replace(FieldData,'\"','"'),char(10),''),'$.Data') 
				With (
				DocNo varchar(50) '$.DocNo',
				DocDate varchar(10) '$.Date',
				InventorName varchar(100) '$.Name',
				CPCClass varchar(100) '$.CPCClass',
				USClass varchar(100) '$.USClass'
				)
			as xtrk Where FieldName='USDocs' and FieldData > '' and DocId=@DocId

    Update #IDSUSDocsCited1 Set DocNo=Replace(DocNo,' ','-')
	
	Select * Into #IDSUSDocsCited From 
	 (Select * ,case when len(DocNo)- len(replace(DocNo,'-','')) > 1
					then Substring(DocNo, CharIndex('-', DocNo)+1,CharIndex('-', DocNo,CharIndex('-', DocNo)+1)-CharIndex('-', DocNo)-1) else 
					case when len(DocNo)- len(replace(DocNo,'-','')) = 1 then substring(Docno,4,len(DocNo)-3) else DocNo end
					end as DocNumber
					,case when len(DocNo)- len(replace(DocNo,'-','')) > 1 then Substring(DocNo, CharIndex('-', DocNo,4)+1,2) else '' end as KD
		   From #IDSUSDocsCited1) as xtrk Where DocNo > '' 

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPatNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate() From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
           Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1 and len(t.DocNumber) < 11) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate() From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
		   Left Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and (kd.DocNoTyp <> 'P' or kd.DocNoTyp is null or len(t.DocNumber) >= 11)

    --Foreign references
	 Select * Into #IDSForeignDocsCited1 From tblFRIFWExtract  cross apply openjson(replace(replace(FieldData,'\"','"'),char(10),''),'$.Data') 
			With (
			DocNo varchar(50) '$.DocNo',
            DocDate varchar(10) '$.Date',
			Country varchar(5) '$.Country',
			InventorName varchar(100) '$.Name',
			CPCClass varchar(100) '$.CPCClass'
			)
		as xtrk Where FieldName='ForeignDocs' and FieldData > '' and DocId=@DocId
    
	Update #IDSForeignDocsCited1 Set DocNo=Replace(DocNo,' ','-')

    Select * Into #IDSForeignDocsCited From 
    (Select * ,case when len(DocNo)- len(replace(DocNo,'-','')) > 1
                then Substring(DocNo, CharIndex('-', DocNo)+1,CharIndex('-', DocNo,CharIndex('-', DocNo)+1)-CharIndex('-', DocNo)-1) else 
				case when len(DocNo)- len(replace(DocNo,'-','')) = 1 then substring(Docno,4,len(DocNo)-3) else DocNo end
				end as DocNumber
				,case when len(DocNo)- len(replace(DocNo,'-','')) > 1 then Substring(DocNo, CharIndex('-', DocNo,4)+1,2) else '' end as KD
    From #IDSForeignDocsCited1) xtrk Where DocNo > ''

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPatNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate() From #IDSForeignDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country=t.Country and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country=t.Country
   		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry=t.Country)
           and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate() From #IDSForeignDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country=t.Country and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
		   Left Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country=t.Country
		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry=t.Country)
           and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and (kd.DocNoTyp <> 'P' or kd.DocNoTyp is null)

    -- NPL 
    Select replace(xtrk.DocNo,'~','"') as NPL Into #NPL From 
     (Select xtrk.*  From tblFRIFWExtract  cross apply openjson(replace(replace(FieldData,'\"','"'),char(10),''),'$.Data') 
			With (
			DocNo varchar(max) '$.NPL'
			)
		as xtrk Where FieldName='NPLDocs' and FieldData > '' and DocId=@DocId
    ) xtrk Where DocNo > ''

    Insert Into tblPatAppNonPatLiterature
       (AppId,NonPatLiteratureInfo, ActiveSwitch, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
    Select @AppId,t.NPL, 1, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate() From #NPL t
       Where Not Exists(Select 1 From tblPatAppNonPatLiterature l Where l.AppId=@AppId And l.NonPatLiteratureInfo = t.NPL)
    
	
	Select cast(0 as bit) As Error, 0 As ExistingActions, 1 as ActionsAdded
End
go


create or ALTER     PROC [dbo].[procFR_GenDocAction] (
		@DocId int,
		@AppId int,
		@CreatedBy varchar(20)
)
As 
Begin
	Set NoCount On
	Declare @ActId int, @DocTypeId int
	Declare @BaseDate as DateTime = null, @DueDate DateTime, @TermMonth int = null, @TermMonthStr varchar(100) = null
	Declare @DateNow DateTime = getdate()
	Declare @ExistingActions int, @ActionsAdded int
	Declare @AdvisoryActionModelId nvarchar(255)
	Declare @LastFinalRejectionDate as DateTime, @OrigBaseDate datetime, @ReplyDate datetime
	Declare @LastFinalRejectionDocId int 
	
	Declare @tmp as Table (AppId int, ActId int, CaseNumber nvarchar(25), Country varchar(5), SubCase nvarchar(8),
								ActionType nvarchar(60), BaseDate datetime, ActionDue nvarchar(60), DueDate datetime, Indicator nvarchar(20))

	--basedate = NotifyDate = final rejection/non-final rejection/Requirement for Restriction/Election  
	--Notice of Allowance and Fees Due (PTOL-85) ??

	--  basedate
	Select Top 1 @BaseDate = FieldData
		From tblFRIFWExtract Where DocId = @DocId and FieldName='NotifyDate' and IsDate(FieldData)=1
    
	If @BaseDate is null
	   return
 
	Select Top 1 @DocTypeId = DocTypeId From tblFRIFWExtract Where DocId = @DocId

    --only process Advisory Actions if 1Checkbox is checked
    If Exists(Select 1 From tblFRIFWExtract xtrk2 Where xtrk2.DocId=@DocId and xtrk2.FieldName = '1Checkbox' and xtrk2.FieldData is not null and xtrk2.FieldData <> ':unselected:')
	Begin
       Select @AdvisoryActionModelId=OptionValue from tblpuboptions where optionkey='PMS' and optionsubkey='AI_AdvisoryActionModelId'
   	   Select Top 1 @ReplyDate = case when IsDate(xtrk.FieldData)=1 then xtrk.FieldData else null end From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.DocId = @DocId) And (xtrk.FieldName = 'ReplyDate')
    End

    Select Top 1 @TermMonthStr = xtrk.FieldData From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.DocId = @DocId) And
	(
	    (xtrk.FieldName = 'TermMo') Or 
		(dt.ModelId=@AdvisoryActionModelId and xtrk.FieldName = '1aTerm' And xtrk.Confidence > .80 And Exists(Select 1 From tblFRIFWExtract xtrk2 Where xtrk2.DocId=@DocId and xtrk2.FieldName = '1aCheckbox' and xtrk2.FieldData is not null and xtrk2.FieldData <> ':unselected:')) 
	)

	--Advisory Action (1CheckBox is checked but neither a,b, or c checkboxes are checked - default to 2)
	If @TermMonthStr is null and @AdvisoryActionModelId is not null
	   and not Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.DocId=@DocId And (
	                  (xtrk.FieldName = '1aCheckbox' and xtrk.FieldData = ':selected:') or
					  (xtrk.FieldName = '1bCheckbox' and xtrk.FieldData = ':selected:') or
					  (xtrk.FieldName = '1cCheckbox' and xtrk.FieldData = ':selected:') 
					  ))
	   Set @TermMonthStr='2'

	if (IsNumeric(@TermMonthStr)=1)
	   Set @TermMonth = cast(@TermMonthStr as int)
    Else
	   Set @TermMonth = dbo.fnMonthWordToInt(@TermMonthStr)
	   

	If (@BaseDate Is Null Or @TermMonth Is Null Or @AppId Is Null Or @DocTypeId Is Null) Begin
		Select cast (1 as bit) As Error, 0 As ExistingActions, 0 as ActionsAdded
		Return
	End

	Set @OrigBaseDate=@BaseDate

	--Advisory Action (use Base Date from last Final Rejection before the mailing of Advisory Action)
	/*
	If Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.DocId=@DocId And dt.ModelId=@AdvisoryActionModelId)
	Begin
	   Declare @BaseDate1 datetime
	   Declare @ResponseFinalDocId int
	   Declare @ResponseNotifyDateStr varchar(100)
	   Declare @ResponseNotifyDate datetime

	   Set @BaseDate=null

	   --try to search the correct Final Rejection based on 'Response after Final Action'
	   if (@ReplyDate is not null)
	   Begin
   	      Select @ResponseFinalDocId = DocId from tblPLSearchUSIFW where PLAppid=@PLAppId and MailRoomDate=@ReplyDate and [Description] = 'Response After Final Action'
		  Select @ResponseNotifyDateStr = FieldData from tblFRIFWExtract where DocId=@ResponseFinalDocId and FieldName='NotifyDate'
	
		  Set @ResponseNotifyDateStr = Replace(@ResponseNotifyDateStr,',','')
	 	  If IsDate(@ResponseNotifyDateStr)=1
			 Set @ResponseNotifyDate=@ResponseNotifyDateStr

          Select Top 1 @LastFinalRejectionDate = MailRoomDate,@BaseDate=MailRoomDate,@LastFinalRejectionDocId=DocId from tblPLSearchUSIFW where PLAppid=@PLAppId and MailRoomDate=@ResponseNotifyDate and [Description] = 'Final Rejection'
	   End

       --if not found, use the closest one 
	   If (@LastFinalRejectionDate is null)
	   Begin
	   	   Set @BaseDate1=case when @ReplyDate is not null then @ReplyDate else @BaseDate end
	       Select Top 1 @LastFinalRejectionDate = MailRoomDate,@BaseDate=MailRoomDate,@LastFinalRejectionDocId=DocId from tblPLSearchUSIFW where PLAppid=@PLAppId and MailRoomDate < @BaseDate1 and [Description] = 'Final Rejection' Order By MailRoomDate Desc
	       If @BaseDate is null
	         Return
	   End


	End
	*/

	-- set term to 0 (default) if not in mapping table
	If Not Exists (Select 1 From tblFRIFWActMap map Inner Join tblFRIFWActMapPat mapPat On map.MapHdrId = mapPat.MapHdrId 
						Where map.DocTypeId = @DocTypeId And mapPat.Term = @TermMonth) Begin
		Set @TermMonth = 0
	End

	Insert Into @tmp ( AppId, ActionType, BaseDate, ActionDue, DueDate, Indicator ) 
	Select @AppId, mapPat.PMSActionType, @BaseDate, actParam.ActionDue, DateAdd(day, actParam.Dy, DateAdd(month, actParam.Mo, DateAdd(year, actParam.Yr, @BaseDate))), actParam.Indicator
		FROM dbo.tblPatActionParameter AS actParam INNER JOIN
             dbo.tblPatActionType AS act ON actParam.ActionTypeID = act.ActionTypeID INNER JOIN
             dbo.tblFRIFWActMap AS map INNER JOIN
             dbo.tblFRIFWActMapPat AS mapPat ON map.MapHdrId = mapPat.MapHdrId ON act.ActionType = mapPat.PMSActionType
		WHERE (map.DocTypeId = @DocTypeId) AND (mapPat.Term = @TermMonth)

	--Advisory Action 
	/*
	If Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.DocId=@DocId And dt.ModelId=@AdvisoryActionModelId and xtrk.FieldName = '1bCheckbox' and xtrk.FieldData is not null and xtrk.FieldData <> ':unselected:')
	Begin
	   Declare @NotifyDate datetime
	   Declare @LastFinalRejectionDueDate as DateTime
	   Declare @BaseDate2 datetime
	   

	   --** The basedate and duedate of the action should be the notifydate or duedate of the last Final Rejection whichever is later ** 
	   Select Top 1 @NotifyDate = case when IsDate(xtrk.FieldData)=1 then xtrk.FieldData else null end From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.DocId = @DocId) And (xtrk.FieldName = 'NotifyDate')
	   Set @BaseDate2 = @NotifyDate --default to notify date

       --get the term of the last Final Rejection
	   if @LastFinalRejectionDocId > 0 
	   Begin
		   Select Top 1 @TermMonthStr = xtrk.FieldData From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.DocId = @LastFinalRejectionDocId) And (xtrk.FieldName = 'TermMo')
		   if (IsNumeric(@TermMonthStr)=1)
			  Set @TermMonth = cast(@TermMonthStr as int)
		   Else
			  Set @TermMonth = dbo.fnMonthWordToInt(@TermMonthStr)

		   If @TermMonth > 0 
		   Begin
			  Set @LastFinalRejectionDueDate = DateAdd(month, @TermMonth, @LastFinalRejectionDate)

			  If @LastFinalRejectionDueDate > @NotifyDate
			  Set @BaseDate2 = @LastFinalRejectionDueDate
           End
	   End


	   If (@BaseDate2 is not null)
	   Begin
		   Insert Into @tmp ( AppId, ActionType, BaseDate, ActionDue, DueDate, Indicator ) 
		   Select @AppId, act.ActionType, @BaseDate2, actParam.ActionDue, @BaseDate2, actParam.Indicator
			FROM dbo.tblPatActionParameter AS actParam INNER JOIN
				 dbo.tblPatActionType AS act ON actParam.ActionTypeID = act.ActionTypeID 
			WHERE act.ActionType='US-Advisory Action Received'
	   End
	End
    */

	/*
	Advisory Action 
	Date 1 = get the mailing date of the last Advisory action + 1cTerm (number of months)
    Date 2 = Six months from the mailing date of the last final rejection office action

	Whatever date is the earliest, that's the basedate and duedate
	*/
	/*
	If Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.DocId=@DocId And dt.ModelId=@AdvisoryActionModelId and xtrk.FieldName = '1cCheckbox' and xtrk.FieldData is not null and xtrk.FieldData <>':unselected:')
	Begin
	   Declare @TermMonthStrAdvAct3 varchar(100) = null
	   Declare @TermMonthAdvAct3 int
	   Declare @BaseDate3 datetime
	   Declare @BaseDate4 datetime
	   Declare @BaseDate5 datetime

	   Select Top 1 @TermMonthStrAdvAct3 = xtrk.FieldData From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.DocId = @DocId) And (xtrk.FieldName = '1cTerm') And (xtrk.Confidence > .80)
	   if (IsNumeric(@TermMonthStrAdvAct3)=1)
	   Begin
		  Select Top 1 @BaseDate3 = BaseDate from tblPLSearchAction where PLAppid=@PLAppId and BaseDate < @OrigBaseDate and SearchAction like 'Mail Advisory Action%' Order By BaseDate Desc
		  If (@BaseDate3 is not null) 
		  Begin
		     Set @TermMonthAdvAct3 = cast(@TermMonthStrAdvAct3 as int)
			 Set @BaseDate3 = DateAdd(month, @TermMonthAdvAct3, @BaseDate3)
		  End

		  If (@LastFinalRejectionDate is not null)
		    Set @BaseDate4 = DateAdd(month, 6, @LastFinalRejectionDate)

		   If @BaseDate3 is null and @BaseDate4 is not null
		      Set @BaseDate5 = @BaseDate4
		   
		   Else If @BaseDate3 is not null and @BaseDate4 is null
		      Set @BaseDate5 = @BaseDate3

           Else If @BaseDate3 is not null and @BaseDate4 is not null
		   Begin
		       If @BaseDate3 < @BaseDate4
			     Set @BaseDate5 = @BaseDate3
               Else
			     Set @BaseDate5 = @BaseDate4
		   End
		   Insert Into @tmp ( AppId, ActionType, BaseDate, ActionDue, DueDate, Indicator ) 
		   Select @AppId, act.ActionType, @BaseDate5, actParam.ActionDue, @BaseDate5, actParam.Indicator
			FROM dbo.tblPatActionParameter AS actParam INNER JOIN
				 dbo.tblPatActionType AS act ON actParam.ActionTypeID = act.ActionTypeID 
			WHERE act.ActionType='US-Advisory Action Received'
	   End
	End
	*/
	------

	-- if no actions
	If Not Exists (Select 1 From @tmp) Begin
		Select cast (1 as bit) As Error, 0 As ExistingActions, 0 as ActionsAdded
			Return
	End

	-- set empty indicators to 'Due Date'
	Update t Set t.Indicator = 'Due Date'
		From @tmp t Left Join tblPatIndicator i On t.Indicator = i.Indicator 
		Where i.Indicator Is Null

	-- set case key fields
	Update t Set t.CaseNumber = ca.CaseNumber, t.Country = ca.Country, t.SubCase = ca.SubCase
		From @tmp t Inner Join tblPatCountryApplication ca On t.AppId = ca.AppId

    --delete existing from transaction history mapping
	Delete act From tblPatActionDue act Where act.AppId=@AppId and BaseDate=@BaseDate and CreatedBy='PO'
	  And 
	  (
	     Exists(Select 1 From tblPLMapActionDue m Where m.PMSActionType=act.ActionType and m.MapCountry=act.Country and m.IncludeUpdate=1) or
		 Exists(
		   Select 1 From tblPLSearchAction a Inner Join tblPLSearch s on s.PLAppId=a.PLAppId Where s.PMSAppId=act.AppId and  a.SearchAction=act.ActionType and a.BaseDate = act.BaseDate)
       )
	  And Exists(Select 1 From @Tmp t Where t.AppId=act.AppId and t.BaseDate=act.BaseDate) -- make sure that extracted data has mapping
	  And Not  Exists(Select 1 From @Tmp t Where t.AppId=act.AppId and t.ActionType=act.ActionType and t.BaseDate=act.BaseDate)

    Declare @Remarks varchar(100)
	Set @Remarks = 'Appended from Public Data - ' + @CreatedBy + ' - ' + convert(char(10), @DateNow, 101) 

	-- append 
	Insert Into tblPatActionDue ( AppId, CaseNumber, Country, SubCase, ActionType, BaseDate, ComputerGenerated, [Source], IsElectronic,Remarks, IsOfficeAction,CreatedBy, UpdatedBy, DateCreated, LastUpdate )
		Select Distinct t.AppId, t.CaseNumber, t.Country, t.SubCase, t.ActionType, t.BaseDate, 0, 'AI', 1,@Remarks, 1, @CreatedBy, @CreatedBy, @DateNow, @DateNow
		From @tmp t Left Join tblPatActionDue ad On t.AppId = ad.AppId And t.ActionType = ad.ActionType And t.BaseDate = ad.BaseDate
			Where ad.ActId Is Null


	Update t Set t.ActId = ad.ActId
		From @tmp t Inner Join tblPatActionDue ad On t.AppId = ad.AppId And t.ActionType = ad.ActionType And t.BaseDate = ad.BaseDate

	Select @ExistingActions = Count(*) 
		From @tmp t Inner Join tblPatDueDate dd On t.ActId = dd.ActId And t.ActionDue = dd.ActionDue And t.DueDate = dd.DueDate

	Insert Into tblPatDueDate ( ActId, ActionDue, DueDate, Indicator, [Source], CreatedBy, UpdatedBy, DateCreated, LastUpdate )
		Select Distinct t.ActId, t.ActionDue, t.DueDate, t.Indicator, 'AI', @CreatedBy, @CreatedBy, @DateNow, @DateNow
		From @tmp t Left Join tblPatDueDate dd On t.ActId = dd.ActId And t.ActionDue = dd.ActionDue And t.DueDate = dd.DueDate
			Where dd.DDId Is Null
	Set @ActionsAdded = @@ROWCOUNT
	
	Select cast(0 as bit) As Error, @ExistingActions As ExistingActions, @ActionsAdded as ActionsAdded
End
go

/* ronald 01262024 end*/

/* jay 01/26/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-01-26'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 01/26/2024 end */