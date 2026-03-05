/* jay 7/9/2024 begin */
UPDATE tblCPiMenuPages
SET [Policy]= REPLACE([Policy], 'CostTracking', 'Auxiliary')
where [Controller] = 'CostType'

UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessGeneralMattersAuxiliary'
where [Policy] = 'CanAccessGeneralMatterAuxiliary'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] = 'CostType'

GO

UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessInventorAwardAuxiliary'
where [Controller] = 'InventorAwardCriteria'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] = 'InventorAwardCriteria'

GO

UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessESignatureAuxiliary'
where [Controller] = 'DocuSignAnchor'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] = 'DocuSignAnchor'

GO

UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessTimeTrackerAuxiliary'
where [Name] like 'Time Tracker' AND [Controller] = 'Attorney'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Name] like 'Time Tracker' AND [Controller] = 'Attorney'

GO

UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessDeDocketAuxiliary'
where [Controller] = 'DeDocketInstruction'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] = 'DeDocketInstruction'

GO

UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessShared'
where [Controller] = 'QuickEmailSetup'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] = 'QuickEmailSetup'

GO

UPDATE tblCPiMenuPages
SET [Policy]= 'InternalFullModifyPatent'
where [Controller] = 'PatDelegationUtility'

UPDATE tblCPiMenuPages
SET [Policy]= 'InternalFullModifyTrademark'
where [Controller] = 'TmkDelegationUtility'

UPDATE tblCPiMenuPages
SET [Policy]= 'InternalFullModifyGeneralMatter'
where [Controller] = 'GMDelegationUtility'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] like '%DelegationUtility'

GO
UPDATE tblCPiMenuPages
SET [Policy]= 'CanAccessESignatureAuxiliary'
where [Controller] = 'EFS' AND [Action] = 'eSignatureSetup'

UPDATE tblCPiMenuItems
SET [Policy]=p.[Policy]
FROM  tblCPiMenuItems i LEFT OUTER JOIN tblCPiMenuPages p ON i.PageId = p.Id
where [Controller] = 'EFS' AND [Action] = 'eSignatureSetup'

GO
/* jay 7/9/2024 end */

/* ty 20240711 */
UPDATE tblCPiWidgets
SET CanDrillDown = 1, CanExportPpt = 1, ExportViewModel = 'DMSPatentPortfolioByStatusExportViewModel'
WHERE ViewName = '_DmsPortfolioByStatus' AND RepositoryMethodName = 'PortfolioByStatus'
GO
/* ty 20240711 */

/* ronald 20240712*/
ALTER           PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@LastModifiedDateTime datetime=null,
		@MainRecordOnly bit=0,
		@SingleNode bit=0,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)
  Declare @LastUpdate datetime

  Set @LastUpdate = getdate()
  Select Top 1 @DocLibrary=DocLibrary From @List

  Update lg Set lg.FileName=lst.Name,lg.LastUpdate=@LastUpdate From tblSharePointToAzureBlobSyncLog lg Inner Join @List lst 
  On lg.DriveItemId=lst.Id Where lg.DocLibrary=@DocLibrary and lg.FileName <> lst.Name

  Update f Set f.UserFileName=lst.Name, f.LastUpdate=@LastUpdate From tblDocFile f Inner Join @List lst 
  On f.DriveItemId=lst.Id and f.UserFileName <> lst.Name

  Update d Set d.DocName=f.UserFileName, d.LastUpdate=@LastUpdate From tblDocDocument d Inner Join tblDocFile f On f.FileId=d.FileId
  Where f.LastUpdate=@LastUpdate

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordKey,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],CheckAct,
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],CheckAct,
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
		Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id and lg.DocLibrary=@DocLibrary)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'

		If @MainRecordOnly=1
		Begin
			 If @SingleNode=1
						Update lg Set lg.RecordId=ca.AppId,lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg
						Inner Join tblPatCountryApplication ca on ca.CaseNumber + '-' + ca.Country + case when ca.SubCase > '' then '-' + ca.SubCase else '' end=lg.RecordKey
						Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application'
			 Else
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
		End
		Else
		Begin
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

			Update lg Set lg.RecordId=act.ActId,lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From tblSharePointToAzureBlobSyncLog lg
			Inner Join
				(Select LogId, [1] as CaseNumber,[2] as ActionType, [3] as BaseDate From 
				(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
				From (Select LogId, 
				Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=2 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
				From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Invention Action') t1
				Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
				) t3 Pivot(
						MAX(KeyColumn)
						FOR rn IN([1],[2],[3])  
					) as pvt
			) t4 On lg.LogId=t4.LogId
			Inner Join tblPatActionDueInv act on act.CaseNumber=t4.CaseNumber and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

			Update lg Set lg.RecordId=cost.CostTrackInvId,lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From tblSharePointToAzureBlobSyncLog lg
			Inner Join
				(Select LogId, [1] as CaseNumber,[2] as CostType, [3] as InvoiceNumber, [4] as InvoiceDate From 
				(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
				From (Select LogId, 
				Case when dbo.fnCountNumberCharacterInString(recordkey,'~')=3 then STUFF(recordkey, CHARINDEX('~', recordkey), LEN('~'), '~~') else recordkey end as RecordKey
				From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibrary='Patent' and DocLibraryFolder='Invention Cost') t1
				Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
				) t3 Pivot(
						MAX(KeyColumn)
						FOR rn IN([1],[2],[3],[4])  
					) as pvt
			) t4 On lg.LogId=t4.LogId
			Inner Join tblPatCostTrackingInv cost on cost.CaseNumber=t4.CaseNumber 	and cost.CostType=t4.CostType and cost.InvoiceNumber=t4.InvoiceNumber and cost.InvoiceDate=t4.InvoiceDate

		End
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'

		If @MainRecordOnly=1
		Begin
			 If @SingleNode=1
			    Update lg Set lg.RecordId=tmk.TmkId,lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg
						Inner Join tblTmkTrademark tmk on tmk.CaseNumber + '-' + tmk.Country + case when tmk.SubCase > '' then '-' + tmk.SubCase else '' end=lg.RecordKey
						Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Trademark'
			 Else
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
		End
		Else
		Begin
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


	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'

		If @MainRecordOnly=1
		Begin
			 If @SingleNode=1
			     Update lg Set lg.RecordId=gm.MatId,lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg
				        Inner Join tblGMMatter gm on gm.CaseNumber + '-' +  case when gm.SubCase > '' then '-' + gm.SubCase else '' end=lg.RecordKey
						Where lg.RecordID is null and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='General Matter'
			 Else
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

		End
		Else
		Begin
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
	getdate(),getdate() From tblSharePointToAzureBlobSyncLog lg Where lg.RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and not exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

    Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
    Select Distinct lg.Author,@SystemType,lg.DataKey,lg.RecordId,'Documents',0,0,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),lg.ScreenCode From
	(Select *, Row_Number() Over (Partition By DataKey,RecordId Order By RecordId) as RowNum From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary) lg
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1 and lg.RowNum=1
	and not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=lg.DataKey and f.DataKeyValue=lg.RecordId and f.FolderName='Documents')
	
	Declare @DocTypeId int
	Select @DocTypeId=DocTypeId from tbldoctype Where DocTypeName='File'

	Begin Tran
    Declare @DocIds as TVP_RecId

    Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],CheckAct,DocTypeId) Output inserted.DocId Into @DocIds                    
	Select lg.Author,lg.[FileName],fd.FolderId, f.FileId,lg.Remarks,lg.IsPrivate, lg.IsDefault,lg.IsPrintOnReport,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	case when lg.Author like '%@%' then substring(lg.Author,1,charindex('@',lg.Author)-1) else lg.Author end,
	getdate(),getdate(),
	lg.Tags,lg.IsVerified,lg.IncludeInWorkflow,lg.IsActRequired,lg.[Source],lg.CheckAct,@DocTypeId From tblSharePointToAzureBlobSyncLog lg
	Inner Join tblDocFile f on f.DriveItemId = lg.DriveItemId
	Inner Join tblDocFolder fd on fd.SystemType=@SystemType and fd.DataKey=lg.DataKey and fd.DataKeyValue=lg.RecordId
	Where lg.RecordId is not null	And lg.SyncInsertToDoc <> 1  and lg.DocLibrary=@DocLibrary         
	and not exists(Select 1 From tblDocDocument doc Where doc.FolderId=fd.FolderId and doc.FileId=f.FileId)
	
	Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
    Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
	From tblDocDocument doc 
    Cross apply (Select Value From string_split(Tags,';')) tags
    Where doc.Tags > '' and Exists(Select 1 From @DocIds ids Where ids.Id=doc.DocId )

	Update lg Set lg.SyncInsertToDoc=1 From tblSharePointToAzureBlobSyncLog lg Where RecordId is not null and lg.DocLibrary=@DocLibrary
	And SyncInsertToDoc <> 1 and exists(Select 1 From tblDocFile f Where f.DriveItemId=lg.DriveItemId)

	if @LastModifiedDateTime is not null
	begin
	   declare @SubKey varchar(100)
	   declare @DateStamp varchar(100)
	   
	   set @SubKey='SharePointLastSync-' + @DocLibrary
	   Set @DateStamp = convert(varchar, @LastModifiedDateTime, 23) + 'T' + convert(varchar, @LastModifiedDateTime, 24)

	   if not exists(select 1 from tblPubOptions Where Optionkey='General' and OptionSubkey=@SubKey)
	      insert into tblPubOptions(OptionKey,OptionSubKey,Optionvalue) values('General',@SubKey,@DateStamp)
	   else
	      Update tblPubOptions set OptionValue = @DateStamp Where optionkey='General' and OptionSubkey=@SubKey
	end

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
go

/* ronald 20240712 end*/

/* jay 07/12/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-07-12'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 07/12/2024 end */