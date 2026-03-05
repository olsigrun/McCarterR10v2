/* ronald 11/20/2023*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'TaxAgentID' AND Object_ID = Object_ID(N'dbo.tblPatCountryApplication'))
BEGIN
    ALTER TABLE tblPatCountryApplication
	ADD  TaxAgentID int,
	LegalRepresentativeID int
END
go

if not exists(select 1 from tblpuboptions where optionsubkey='LabelTaxAgent')
begin
   insert into tblpuboptions(optionkey,optionsubkey,optionvalue,optionremarks)
   values('General','LabelTaxAgent','Tax Agent','Screen & report caption - Tax Agent field')

   insert into tblpuboptions(optionkey,optionsubkey,optionvalue,optionremarks)
   values('General','LabelTaxAgentName','Tax Agent Name','Screen & report caption - Tax Agent Name field')
end

if not exists(select 1 from tblpuboptions where optionsubkey='LabelLegalRepresentative')
begin
   insert into tblpuboptions(optionkey,optionsubkey,optionvalue,optionremarks)
   values('General','LabelLegalRepresentative','Legal Representative','Screen & report caption - Legal Representative field')

   insert into tblpuboptions(optionkey,optionsubkey,optionvalue,optionremarks)
   values('General','LabelLegalRepresentativeName','Legal Representative Name','Screen & report caption - Legal Representative Name field')
end
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Indicators' AND Object_ID = Object_ID(N'dbo.tblDeDocketInstruction'))
BEGIN
    ALTER TABLE tblDeDocketInstruction
	ADD  Indicators nvarchar(max)
	
END
go

/* ronald 11/20/2023 end*/


/* fix for idempotency */
DROP PROC IF EXISTS procDataImport_Inv_Product
GO
DROP PROC IF EXISTS procDataImport_CountryApp_Product
GO
DROP PROC IF EXISTS procDataImport_Tmk_Product
GO
DROP PROC IF EXISTS procDataImport_GM_Product
GO

/* ty 20231120 */

IF NOT EXISTS (SELECT 1 FROM tblDataImportType WHERE DataType = 'Invention Products' AND SystemType = 'P')
BEGIN
	INSERT INTO tblDataImportType (DataType, [Description], SystemType, DisplayOrder, DataGroup, TableType, TableLoader, OptionsView, KeyColumns, InUse, IsUpdate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
	VALUES ('Invention Products', 'Invention Products import', 'P', 7, 'Transaction', 'TVP_DataImport_InvProduct', 'procDataImport_Inv_Product', '_ImportOptions', 'CaseNumber+ProductCode', 0, 0, 'tnguyen', GETDATE(), 'tnguyen', GETDATE())

	INSERT INTO tblDataImportType (DataType, [Description], SystemType, DisplayOrder, DataGroup, TableType, TableLoader, OptionsView, KeyColumns, InUse, IsUpdate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
	VALUES ('Country Application Products', 'Country Application Products import', 'P', 8, 'Transaction', 'TVP_DataImport_AppProduct', 'procDataImport_CountryApp_Product', '_ImportOptions', 'CaseNumber+Country+SubCase+ProductCode', 1, 0, 'tnguyen', GETDATE(), 'tnguyen', GETDATE())

	INSERT INTO tblDataImportType (DataType, [Description], SystemType, DisplayOrder, DataGroup, TableType, TableLoader, OptionsView, KeyColumns, InUse, IsUpdate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
	VALUES ('Trademark Products', 'Trademark Products import', 'T', 6, 'Transaction', 'TVP_DataImport_TmkProduct', 'procDataImport_Tmk_Product', '_ImportOptions', 'CaseNumberCountry+SubCase+ProductCode', 1, 0, 'tnguyen', GETDATE(), 'tnguyen', GETDATE())

	INSERT INTO tblDataImportType (DataType, [Description], SystemType, DisplayOrder, DataGroup, TableType, TableLoader, OptionsView, KeyColumns, InUse, IsUpdate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
	VALUES ('Matter Products', 'Matter Products import', 'G', 6, 'Transaction', 'TVP_DataImport_GMProduct', 'procDataImport_GM_Product', '_ImportOptions', 'CaseNumber+SubCase+ProductCode', 1, 0, 'tnguyen', GETDATE(), 'tnguyen', GETDATE())
END
GO


IF TYPE_ID(N'TVP_DataImport_InvProduct') IS NOT NULL 
BEGIN
	/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvProduct]    Script Date: 11/20/2023 4:22:43 PM ******/
	DROP TYPE [dbo].[TVP_DataImport_InvProduct]
END
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_InvProduct]    Script Date: 11/20/2023 4:22:43 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_InvProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL
)
GO


IF TYPE_ID(N'TVP_DataImport_AppProduct') IS NOT NULL 
BEGIN
	/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_AppProduct]    Script Date: 11/20/2023 4:29:19 PM ******/
	DROP TYPE [dbo].[TVP_DataImport_AppProduct]
END
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_AppProduct]    Script Date: 11/20/2023 4:29:19 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_AppProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL
)
GO


IF TYPE_ID(N'TVP_DataImport_TmkProduct') IS NOT NULL 
BEGIN
	/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkProduct]    Script Date: 11/20/2023 4:30:05 PM ******/
	DROP TYPE [dbo].[TVP_DataImport_TmkProduct]
END
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkProduct]    Script Date: 11/20/2023 4:30:05 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL
)
GO

IF TYPE_ID(N'TVP_DataImport_GMProduct') IS NOT NULL 
BEGIN
	/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMProduct]    Script Date: 11/20/2023 4:30:49 PM ******/
	DROP TYPE [dbo].[TVP_DataImport_GMProduct]
END
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_GMProduct]    Script Date: 11/20/2023 4:30:49 PM ******/
CREATE TYPE [dbo].[TVP_DataImport_GMProduct] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ProductCode] [nvarchar](10) NOT NULL,
	[ProductName] [nvarchar](50) NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_Inv_Product]    Script Date: 11/20/2023 4:32:06 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      PROCEDURE [dbo].[procDataImport_Inv_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_InvProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_InvProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s',dupes.CaseNumber,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s',CaseNumber),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatInvention Inv Where Inv.CaseNumber=list.CaseNumber)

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
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatOwnerInv oa Where oa.InvId=inv.InvId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber =inv.CaseNumber 
			   Where not Exists(Select 1 From tblPatInventorInv oa Where oa.InvId=inv.InvId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

	       Else 
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You are not allowed to import product records',0 
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End




	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran

	   Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
       Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
       Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 
	   
	   Insert Into tblPatProductInv(InvId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select Inv.InvId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	       (Select *,Row_Number() Over (Partition By CaseNumber,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
		  	Inner Join tblPatInvention Inv on Inv.CaseNumber=list.CaseNumber 
			Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblPatProductInv Where invid=inv.invId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblPatProductInv Where InvId=Inv.InvId and ProductId=prd.ProductId)   

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp_Product]    Script Date: 11/20/2023 4:50:22 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      PROCEDURE [dbo].[procDataImport_CountryApp_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_AppProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_AppProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,
	   ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCountryApplication ca Where ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase_)
	   	   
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
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	    
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where ca.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		
           Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatOwnerApp oa Where oa.AppId=ca.AppId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End
			   
           
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
			   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatInvention inv on list.CaseNumber=inv.CaseNumber 
			   Where inv.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
	       Else If @EntityFilterType=5
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Inventor is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblPatCountryApplication ca on list.CaseNumber =ca.CaseNumber and list.Country =ca.Country and list.SubCase =ca.SubCase
			   Where not Exists(Select 1 From tblPatInventorApp oa Where oa.AppId=ca.AppId And oa.InventorID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End


	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

		Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
		Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
		Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 	   

		Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	    Select ca.AppId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  	    (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase_
		Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
		Outer Apply (Select max(OrderofEntry) as Maxs from tblPatProduct Where AppId=ca.AppId) currentMax           
		Where list.RowNum=1 And Not Exists(Select 1 From tblPatProduct Where AppId=ca.AppId and ProductId=prd.ProductId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_Tmk_Product]    Script Date: 11/20/2023 4:56:34 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      PROCEDURE [dbo].[procDataImport_Tmk_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_TmkProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,Country,SubCase_,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,Country,SubCase_,ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and tmp.Country=list.Country and  tmp.SubCase_=list.SubCase_ and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s,%s',dupes.CaseNumber,Country,SubCase_,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,Country,SubCase_,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,Country,SubCase_,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s,%s',CaseNumber,Country,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademark tmk Where tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_)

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
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber =tmk.CaseNumber and list.Country =tmk.Country and list.SubCase =tmk.SubCase
			   Where tmk.AgentID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=3
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Owner is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where not Exists(Select 1 From tblTmkOwner oa Where oa.TmkId=tmk.TmkId And oa.OwnerID in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy)))
		   End

		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 1',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase			   
			   Where tmk.Attorney1ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 2',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney2ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 3',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney3ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 4',list.RowNo+1 From #tmpDataImportList list
   			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney4ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

			   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney 5',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblTmkTrademark tmk on list.CaseNumber=tmk.CaseNumber and list.Country=tmk.Country and list.SubCase=tmk.Subcase
			   Where tmk.Attorney5ID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End

		    If Exists(Select 1 From @tmpError)
	        Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		

	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran
	   	   
			Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
			Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 	   

			Insert Into tblTmkProduct(TmkId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Select tmk.TmkId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  			(Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
			Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_
			Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkProduct Where TmkId=tmk.TmkId) currentMax           
			Where list.RowNum=1 And Not Exists(Select 1 From tblTmkProduct Where TmkId=tmk.TmkId and ProductId=prd.ProductId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO



/****** Object:  StoredProcedure [dbo].[procDataImport_GM_Product]    Script Date: 11/20/2023 4:59:39 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      PROCEDURE [dbo].[procDataImport_GM_Product] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_GMProduct readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_GMProduct 
   Select * From @Structure
End
Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

	   -- log duplicate entries
	   Select CaseNumber,SubCase_,ProductCode, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList Group By CaseNumber,SubCase_,ProductCode Having Count(*) > 1
	   Select tmp.CaseNumber,tmp.SubCase_,tmp.ProductCode,list.RowNo Into #dupes From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	      tmp.CaseNumber=list.CaseNumber and  tmp.SubCase_=list.SubCase_ and tmp.ProductCode=list.ProductCode 

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	  
		  If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicates: %s,%s,%s',dupes.CaseNumber,SubCase_,dupes.ProductCode),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,SubCase_,ProductCode,Max(RowNo) as MaxRowNo From #dupes group by CaseNumber,SubCase_,ProductCode) dupes
			  Set @WithError=1
		  End

		 If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	   End
   
       /* Validation */
       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Record is not on file: %s,%s',CaseNumber,SubCase_),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblGMMatter GM Where GM.CaseNumber=list.CaseNumber and GM.SubCase=list.SubCase_)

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
			   Inner Join tblGMMatter mat on list.CaseNumber=mat.CaseNumber and list.SubCase_=mat.SubCase
			   Where mat.ClientID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	
		   End
		   Else If @EntityFilterType=2
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'Agent is empty or you don''t have permission',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter mat on list.CaseNumber=mat.CaseNumber and list.SubCase_=mat.SubCase
			   Where mat.AgentID  Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   Else If @EntityFilterType=4
		   Begin
		       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			   Select @ImportId,2, 'You don''t have permission to add record for Attorney ',list.RowNo+1 From #tmpDataImportList list
			   Inner Join tblGMMatter mat on list.CaseNumber=mat.CaseNumber and list.SubCase_=mat.SubCase
			   Inner Join tblGMMatterAttorney atty on mat.MatId = atty.MatId
			   Where atty.AttorneyID Not in (Select EntityId from dbo.fnEntityFilter_List(@CreatedBy))	

		   End
		   
		   If Exists(Select 1 From @tmpError)
	       Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Entity filter  issues',12,1)
			 Return
	       End		
	   End

	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
   
	   Begin Tran	   
	   
		   Insert Into tblPrdProduct(ProductCode,ProductName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct trim(src.ProductCode), ISNULL(trim(src.ProductName), trim(src.ProductCode)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From #tmpDataImportList src 
			Where Not Exists(Select 1 From tblPrdProduct dtn Where dtn.ProductCode=trim(src.ProductCode)) 	   

			Insert Into tblGMProduct(MatId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Select gm.MatId,prd.ProductId, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)), @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From 
  			(Select *,Row_Number() Over (Partition By CaseNumber,SubCase,ProductCode Order By RowNo) as RowNum From #tmpDataImportList) list
			Inner Join tblGMMatter gm on gm.CaseNumber=list.CaseNumber and gm.SubCase=list.SubCase_
			Inner Join tblPrdProduct prd on prd.ProductCode=list.ProductCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblGMProduct Where MatId=gm.MatId) currentMax           
			Where list.RowNum=1 And Not Exists(Select 1 From tblGMProduct Where MatId=gm.MatId and ProductId=prd.ProductId)

	    Update tblDataImportHistory Set NoOfRecordsImported=@@RowCount,Status='Imported', Error='' Where ImportId=@ImportId
	   Commit Tran
	   
   End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		Update tblDataImportHistory Set Status='Import Failed',Error=@error Where ImportId=@ImportId
		RaisError (@error,12,1)
  End Catch

End
GO
/* ty 20231120 */

/* jack 11212023 start */
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EligibleForBasicAward' AND Object_ID = Object_ID(N'dbo.tblPatInventorApp'))
ALTER TABLE [tblPatInventorApp] Add [EligibleForBasicAward] bit default 1
GO

Update tblPatInventorApp
Set EligibleForBasicAward = 1
Where EligibleForBasicAward is null
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EligibleForBasicAward' AND Object_ID = Object_ID(N'dbo.tblPatInventorInv'))
ALTER TABLE [tblPatInventorInv] Add [EligibleForBasicAward] bit default 1
GO

Update tblPatInventorInv
Set EligibleForBasicAward = 1
Where EligibleForBasicAward is null
GO

CREATE OR ALTER     PROC [dbo].[procDQ_RunQuery] (
		@sql varchar(max),
		@SourceTables nvarchar(2000),
		@SelectList nvarchar(max),
		@UserName nvarchar(256),
		@HasRespOfficeOn bit,
		@HasEntityFilterOn bit,
		@SortExpr varchar(2000) = null,
        @PageSize int = 10, 
		@Page int = 0, 
		@RowCount int = 0 Output
)
As 
Begin
	Declare @sqlCount varchar(max)
	Declare @tblCount Table (RecCount int)
	Declare @tmpTable Table (Id int Identity, DataValue varchar(100), IsProcessed bit)
	Declare @queryName varchar(100), @tmpName varchar(110)
	Declare @querySuffix varchar(50) = ''
	Declare @Id int, @pos int		--, @strLen int
	Declare @HasRecordFilter bit

	Set NoCount On

	-- remove double spaces
	Set @sql = Trim(@sql)
	While CharIndex('  ', @sql) > 0
		Set @sql = Replace(@sql, '  ', ' ')
	
	If LEN(@sql) = 0 Or CharIndex(';', @sql) > 0
			Or CharIndex('Execute (', @sql) > 0 Or CharIndex('Exec ( ', @sql) > 0 Or CharIndex('Execute(', @sql) > 0 Or CharIndex('Exec(', @sql) > 0
			Or CharIndex('SP_ExecuteSQL', @sql) > 0 
			Or IsNull(@SourceTables,'') = ''
	Begin
		Select 'Sorry, ERROR encountered when running the query: Please enter a valid Select query.' As Err_Message
		Return
	End

	
	If @HasEntityFilterOn = 1 Or @HasRespOfficeOn = 1 Begin
		-- set entityfilter/respoffice session variables for the queries
		Exec procSysSetSession @UserName=@UserName,@HasRespOfficeOn=@HasRespOfficeOn ,@HasEntityFilterOn=@HasEntityFilterOn

		-- replace base query with proper entityfilter/respoffice queries
		-- get the entityfilter/RO suffix to append to the original query name
		If @HasEntityFilterOn = 1 Begin
			Declare @EntityFilterType varchar(10) = IsNull(Cast(SESSION_CONTEXT(N'EntityFilterType') as varchar), '') 
			Set @querySuffix = 
				Case @EntityFilterType 
					When '1' Then '_client'
					When '2' Then '_agent'
					When '3' Then '_owner'
					When '4' Then '_attorney'
					When '5' Then '_inventor'
					Else ''
				End
		End
		--CHECK RESP OFFICE PER SYSTEM
		--If @HasRespOfficeOn = 1 Set @querySuffix += '_RO'
		-- replace table names, add suffix
		Insert Into @tmpTable (DataValue, IsProcessed)
			Select [value], 0 From STRING_SPLIT(@SourceTables, '|')

		While Exists(Select 1 From @tmpTable Where IsProcessed = 0) Begin
			Select Top 1 @Id = Id, @queryName = DataValue From @tmpTable Where IsProcessed = 0 
			
			Declare @systemId varchar(20)
			Declare @userId varchar(450)

			Select @systemId = SystemId FROM [tblDQControl]  WHERE SqlView = @queryName
			Select @userId = Id FROM tblCPiUsers  WHERE Email = @UserName
			
			if dbo.fnIsAdmin(@userId) = 0 And @systemId In('Patent', 'Trademark', 'GeneralMatter') And Not Exists(Select 1 From [tblCPiUserSystemRoles] Where UserId=@userId AND SystemId=@systemId And (RoleId IN ('CustomQueryModify','CustomQueryReadOnly')))			
				Throw 50000, 'The user account does not have the required privilege to run this query.', 1
						
			Declare @suffix varchar(50) = @querySuffix

			--CHECK RESP OFFICE BY SYSTEM
			If @HasRespOfficeOn = 1 And (select IsRespOfficeOn from tblCPiSystems where [Id] = (select SystemId from tblDQControl where SqlView = @queryName)) = 1
				Set @suffix = @querySuffix + '_RO'


			Set @HasRecordFilter=0
			if (@suffix > '' and Exists(Select 1 From sys.views where name = @queryName+@suffix))
			   Set @HasRecordFilter=1
			
			Set @tmpName = Left(@queryName,5) + '|||||' + RIGHT(@queryName, len(@queryName)-5) + case when @HasRecordFilter=1 then @suffix else '' end

			Set @sql = Replace(@sql, @queryName, @tmpName)
			--Set @sql = Replace(@sql, @queryName + ' ', @tmpName + ' ')
			--Set @sql = Replace(@sql, @queryName + '.', @tmpName + '.')

			Update @tmpTable Set IsProcessed = 1 Where Id = @Id
		End
		Set @sql = Replace(@sql, '|||||', '')					-- '|||||' solves double replace of names that are substring of another

	End

	Set @sqlCount = 'Select Count(*) From (' + @sql + ') as xxxxx0yyyy1zzz2'

	-- pageSize = 0 means return only 1 record for the result kendo model/header 
	If @pageSize = 0		
		Set @sql = 'Select Top 1 ' + @SelectList + ' From (' + @sql + ') as xxxxx1yyyy2zzz3'
	Else Begin
		Set @SortExpr = IsNull(@SortExpr,'')
		If @SortExpr = '' Begin
			Set @SortExpr = '1'
		End
		Else If CHARINDEX('.', @SortExpr, 1) > 0 Begin
			-- add sort fields to inner sql, remove the table names from the @SortExpr
			Declare @sqlSelect varchar(1000), @sortField varchar(100), @sortCheck varchar(100)	-- , @sql2 varchar(1000)

			Set @pos = CharIndex('From', @sql, 1)
			Set @sqlSelect = Left(@sql, @pos-1)
			Delete From @tmpTable
			Insert Into @tmpTable (DataValue, IsProcessed)
				Select Ltrim(Rtrim([value])), 0 From STRING_SPLIT(@SortExpr, ',')
			
			Set @SortExpr = ''
			While Exists(Select 1 From @tmpTable Where IsProcessed = 0) Begin
				Select Top 1 @Id = Id, @sortField = DataValue From @tmpTable Where IsProcessed = 0

				Set @sortCheck = Ltrim(Rtrim(Replace(Replace(@sortField, 'Desc', ''), 'Asc', '')))
				If CHARINDEX(@sortCheck, @sqlSelect, 1) = 0							-- add sort field
					Set @sqlSelect = @sqlSelect + ', ' + @sortCheck
			
				Set @SortExpr = @SortExpr + Right(@SortField, len(@SortField) -  CHARINDEX('.',@sortField, 1) ) + ','

				Update @tmpTable Set IsProcessed = 1 Where Id = @Id
			End



			Set @sql = @sqlSelect + ' ' + Right(@sql, Len(@sql) - @pos + 1)
			Set @SortExpr = Left(@SortExpr, Len(@SortExpr) - 1)
		End
		Set @sql = 'Select ' + @SelectList + ' From (' + @sql + ') as xxxxx1yyyy2zzz3 ' +
						'Order By ' + @SortExpr + ' ' +
						'Offset ' + cast((@Page-1) * @PageSize as varchar) + ' Rows ' + 
						'Fetch Next ' + cast(@PageSize as varchar) + ' Rows Only'
	End

	--print @sql
	Begin Try
		Insert @tblCount Exec(@sqlcount)                   -- get total rows
		Select @RowCount = RecCount From @tblCount

		-- run query
		If @RowCount > 0 
			Exec(@sql)                          
		Else
			Select 'Your query did not return any data.' As NoData

	End Try 
	Begin Catch
		Select 'Sorry, ERROR encountered when running the query: ' + ERROR_MESSAGE() AS Err_Message, ERROR_NUMBER() AS Err_Number
						-- , ERROR_SEVERITY() AS Err_Severity, ERROR_STATE() AS Err_State
		Set @RowCount = 1
	End Catch

End

GO


CREATE OR ALTER                                     PROCEDURE [dbo].[procWebPatInventorAwardsGenerate]
	(	
	@AwardCriteriaId int,	
	@UserName nvarchar(20)
)
AS

Set NoCount ON

Declare @CurrentTime datetime2(7) = GetDate()
Declare @BasedOn varchar(20)
Declare @AwardType varchar(20)

Select @BasedOn = BasedOn, @AwardType = AwardType
from [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
inner join [tblPatInventorAwardType] [at] WITH (NOLOCK) ON ac.AwardTypeId = [at].AwardTypeId
WHERE ac.AwardCriteriaId = @AwardCriteriaId

if @BasedOn = 'Filing'
begin
INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
SELECT Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = Case When ac.FirstFiled = 1 Then caFirstFiled.FilDate Else ca.FilDate End
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
LEFT JOIN [tblPatCountryApplication] caFirstFiled WITH (NOLOCK) ON ac.FirstFiled = 1 AND caFirstFiled.AppId in (select * From dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.FirstFiled, 0)))
INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) INNER JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt.AppId
LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate is null or ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.FilDate <= ac.EffEndDate))
	    OR (ac.FirstFiled = 1 AND (ac.EffStartDate is null or caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstFiled.FilDate <= ac.EffEndDate)))
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.AppId is null AND st.ActiveSwitch = 1

end
else if @BasedOn = 'Issue'
begin
INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
SELECT Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = Case When ac.FirstGranted = 1 Then caFirstGranted.IssDate Else ca.IssDate End
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
LEFT JOIN [tblPatCountryApplication] caFirstGranted WITH (NOLOCK) ON ac.FirstGranted = 1 AND caFirstGranted.AppId in (select * From dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.FirstGranted, 0)))
INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt.AppId
LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	   AND ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate))
		OR (ac.FirstGranted = 1 AND (ac.EffStartDate is null or caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstGranted.IssDate <= ac.EffEndDate)))
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.AppId is null AND st.ActiveSwitch = 1

end
else if @BasedOn = 'Disclosure'
begin
INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
SELECT ca.AppId, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = i.DisclosureDate
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1) as invt ON ca.AppId = invt.AppId
INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate)
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.AppId is null AND st.ActiveSwitch = 1

end
else if @BasedOn = 'Submission'
begin
INSERT INTO [tblPatInventorDMSAward] ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
select d.DMSId, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = d.SubmittedDate
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.SubmittedDate is not null AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
LEFT JOIN tblPatInventorDMSAward iaa ON d.DMSId = iaa.DMSId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND d.SubmittedDate IS NOT NULL AND (ac.EffStartDate is null or d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.SubmittedDate <= ac.EffEndDate)
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.DMSId is null
end

else if @BasedOn = 'Recommendation'
begin
INSERT INTO [tblPatInventorDMSAward] ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
select d.DMSId, invt.InventorID
, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
, AwardType = @AwardType
, AwardDate = d.RecommendationDate
, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
, ac.AwardCriteriaId
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId 
INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.RecommendationDate is not null and (ac.Recommendation is null or ac.Recommendation=d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
LEFT JOIN tblPatInventorDMSAward iaa ON d.DMSId = iaa.DMSId AND invt.InventorID = iaa.InventorId And iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
WHERE ac.AwardCriteriaId = @AwardCriteriaId
	  AND d.RecommendationDate IS NOT NULL AND (ac.EffStartDate is null or d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.RecommendationDate <= ac.EffEndDate)
	  AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND iaa.DMSId is null
end

GO


CREATE OR ALTER                                     PROCEDURE [dbo].[procWebPatInventorAwardsUpdate]
	(
	@System varchar(3),
	@BasedOn nvarchar(20),
	@Id int,	
	@UserName nvarchar(20)
)
AS

Set NoCount ON

Declare @CurrentTime datetime2(7) = GetDate()

if @System = 'Pat'
begin
	if @BasedOn = 'Filing'
	begin
		--Filed Awards
		SELECT Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End AS AppId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = Case When ac.FirstFiled = 1 Then caFirstFiled.FilDate Else ca.FilDate End
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #FiledAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Filing'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
		LEFT JOIN [tblPatCountryApplication] caFirstFiled WITH (NOLOCK) ON ac.FirstFiled = 1 AND caFirstFiled.AppId in (select * From dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.FirstFiled, 0)))
		INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt.AppId
		where ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate is null or ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.FilDate <= ac.EffEndDate))
	    OR (ac.FirstFiled = 1 AND (ac.EffStartDate is null or caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstFiled.FilDate <= ac.EffEndDate)))
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstFiled = 1 Then caFirstFiled.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND st.ActiveSwitch = 1

		--Delete old unpaid that should not award anymore
		Delete old
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		INNER JOIN [tblPatInventorAwardCriteria] ac WITH (NOLOCK) ON old.AwardCriteriaId = ac.AwardCriteriaId
		where new.AppId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #FiledAwards) and (ac.FirstFiled <> 1 Or (ac.FirstFiled = 1 and old.AppId in (SELECT * from dbo.fnGetFamilyAppIds(old.AppId))))

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[AppId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		Right Join #FiledAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where old.AppId is null
	end
	if @BasedOn = 'Issue'
	begin
		--Issued Awards
		SELECT Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End AS AppId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = Case When ac.FirstGranted = 1 Then caFirstGranted.IssDate Else ca.IssDate End
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #IssuedAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Issue'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
		LEFT JOIN [tblPatCountryApplication] caFirstGranted WITH (NOLOCK) ON ac.FirstGranted = 1 AND caFirstGranted.AppId in (select * From dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.FirstGranted, 0)))
		INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1) as invt ON Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt.AppId
		where ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate))
		OR (ac.FirstGranted = 1 AND (ac.EffStartDate is null or caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or caFirstGranted.IssDate <= ac.EffEndDate)))
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND Case When ac.FirstGranted = 1 Then caFirstGranted.AppId Else ca.AppId End = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND st.ActiveSwitch = 1

		--Delete old unpaid that should not award anymore
		Delete old
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		INNER JOIN [tblPatInventorAwardCriteria] ac WITH (NOLOCK) ON old.AwardCriteriaId = ac.AwardCriteriaId
		where new.AppId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #IssuedAwards) and (ac.FirstFiled <> 1 Or (ac.FirstGranted = 1 and old.AppId in (SELECT * from dbo.fnGetFamilyAppIds(old.AppId))))

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[AppId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		Right Join #IssuedAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where old.AppId is null
	end
	if @BasedOn = 'Disclosure'
	begin
		--Disclosure Awards
		SELECT ca.AppId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = i.DisclosureDate
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #DisclosureAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Disclosure'
		INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON @Id = ca.AppId AND (ac.Country is null or ac.Country = ca.Country) AND (ac.CaseType is null or ac.CaseType = ca.CaseType)
		INNER JOIN (SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() over (partition by AppId order by OrderOfEntry) FROM [tblPatInventorApp] invtapp WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID Where invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1) as invt ON ca.AppId = invt.AppId
		INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
		INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(i.ClientID as varchar(20)) + ',%')
		where (ac.EffStartDate is null or ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate is null or ca.IssDate <= ac.EffEndDate)
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblPatInventorApp] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End)) AND st.ActiveSwitch = 1

		--Delete old unpaid that should not award anymore
		Delete old
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #DisclosureAwards) and old.AppId = @Id

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		LEFT Join #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where new.AppId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO [tblPatInventorAppAward] ([AppId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[AppId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From [tblPatInventorAppAward] old WITH (NOLOCK)
		Right Join #DisclosureAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.AppId = new.AppId
		where old.AppId is null
	end
end
else if @System = 'DMS'
begin
	if @BasedOn = 'Submission'
	begin
		--Submission Awards
		select d.DMSId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = d.SubmittedDate
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #SubmissionAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Submission'
		INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON @Id = d.DMSId AND d.SubmittedDate is not null AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
		INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
		where d.SubmittedDate IS NOT NULL AND (ac.EffStartDate is null or d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.SubmittedDate <= ac.EffEndDate)
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))

		--Delete old unpaid that should not award anymore
		Delete old
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #SubmissionAwards) and old.DMSId = @Id

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO tblPatInventorDMSAward ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[DMSId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From tblPatInventorDMSAward old WITH (NOLOCK)
		Right Join #SubmissionAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where old.DMSId is null
	end
	if @BasedOn = 'Recommendation'
	begin
		--Submission Awards
		select d.DMSId, invt.InventorID
		, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))
		, AwardType = aty.AwardType
		, AwardDate = d.RecommendationDate
		, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime
		, ac.AwardCriteriaId
		into #RecommendationAwards 
		FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK) 
		INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) on ac.AwardTypeId = aty.AwardTypeId AND aty.BasedOn='Recommendation'
		INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON @Id = d.DMSId AND d.RecommendationDate is not null and (ac.Recommendation is null or ac.Recommendation=d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' like '%,' + Cast(d.ClientID as varchar(20)) + ',%')
		INNER JOIN (SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() over (partition by DMSId order by OrderOfEntry) FROM [tblDMSInventor] invtdms WITH (NOLOCK) LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID Where invt.EligibleForBasicAward = 1) as invt ON d.DMSId = invt.DMSId
		where d.RecommendationDate IS NOT NULL AND (ac.EffStartDate is null or d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate is null or d.RecommendationDate <= ac.EffEndDate)
		AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (Case When (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) <= ac.NoOfInventors Then (Select Count(invt2.InventorId) FROM [tblDMSInventor] invt2 WITH (NOLOCK) INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID=invt3.InventorID Where invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId) Else ac.NoOfInventors End), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (Case When invt.OrderOfEntry = 1 Then 1 Else 0 End))

		--Delete old unpaid that should not award anymore
		Delete old
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is null and old.PaymentDate is null and old.AwardCriteriaId in (Select AwardCriteriaId From #RecommendationAwards) and old.DMSId = @Id

		--Update old if amount or award date change
		Update old
		Set Amount = new.[Amount], AwardType = new.[AwardType], AwardDate = new.[AwardDate],UpdatedBy = @UserName,LastUpdate = @CurrentTime
		From tblPatInventorDMSAward old WITH (NOLOCK)
		LEFT Join #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where new.DMSId is not null and old.PaymentDate is null and (old.Amount <> new.Amount or old.AwardDate <> new.AwardDate)

		--Insert new awards
		INSERT INTO tblPatInventorDMSAward ([DMSId],[InventorId],[Amount],[AwardType],[AwardDate],[CreatedBy],[UpdatedBy],[DateCreated],[LastUpdate],[AwardCriteriaId])
		select new.[DMSId],new.[InventorId],new.[Amount],new.[AwardType],new.[AwardDate],new.[CreatedBy],new.[UpdatedBy],new.[DateCreated],new.[LastUpdate],new.[AwardCriteriaId]
		From tblPatInventorDMSAward old WITH (NOLOCK)
		Right Join #RecommendationAwards new ON old.AwardCriteriaId = new.AwardCriteriaId and old.InventorId = new.InventorID and old.DMSId = new.DMSId
		where old.DMSId is null
	end
end

GO



/* jack 12212023 end */

/* ty 20231122 */
/****** Object:  StoredProcedure [dbo].[procAudBuildTrigger]    Script Date: 11/21/2023 6:25:46 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-----------------------------------------------
-- AUDIT TRAIL proc to create audit triggers 
--   one table at a time
-----------------------------------------------
ALTER PROC [dbo].[procAudBuildTrigger] (
   @SchemaName VARCHAR(50),
   @TableName VARCHAR(50)
) 
AS 

   SET NoCount ON

   DECLARE 
      @sql NVARCHAR(max)

   ------------------------------------------
   -- drop existing audit update & delete trigger
   ------------------------------------------
   Set @sql = 'Drop Trigger If Exists ' + @SchemaName + '.' + @TableName + '_Audit_Update'
   EXEC (@sql)

   Set @sql = 'Drop Trigger If Exists ' + @SchemaName + '.' + @TableName + '_Audit_Delete'
   EXEC (@sql)

   ------------------------------------------
   -- build update trigger 
   ------------------------------------------
   Set @sql = 
			  'CREATE TRIGGER ' + @SchemaName + '.' + @TableName + '_Audit_Update' + ' ON '+ @SchemaName + '.' + @TableName + Char(13) + Char(10)
			+ '   AFTER Update' + Char(13) + Char(10)
			+ '   NOT FOR REPLICATION AS' + Char(13) + Char(10) + Char(13) + Char(10)

			+ 'Begin' + Char(13) + Char(10)
			+ '   -- generated by procAudBuildTrigger (R9) on ' + Cast(GetDate() as varchar)  + Char(13) + Char(10) + Char(13) + Char(10)
			+ '   Declare' + Char(13) + Char(10)
			+ '      @audTableId int, ' + Char(13) + Char(10)
			+ '      @audIdentityField varchar(50), ' + Char(13) + Char(10)
			+ '      @audLogTable varchar(50), ' + Char(13) + Char(10)
			+ '      @audParamOK bit, ' + Char(13) + Char(10)
			+ '      @Column_Name varchar(50), ' + Char(13) + Char(10)
			+ '      @Ordinal_Position int, ' + Char(13) + Char(10)
			+ '      @IsInAudit bit, ' + Char(13) + Char(10)
			+ '      @IsInPKey bit, ' + Char(13) + Char(10)
			+ '      @PKeyValue varchar(Max) = '''', ' + Char(13) + Char(10)
			+ '      @PKeyExpr varchar(max), ' + Char(13) + Char(10)
			+ '      @ParentIdField varchar(50), ' + Char(13) + Char(10)
			+ '      @UpdatedFields varchar(Max) = '''',  ' + Char(13) + Char(10)
			+ '      @OldValues varchar(Max) = '''', ' + Char(13) + Char(10)
			+ '      @NewValues varchar(Max) = '''', ' + Char(13) + Char(10)
			+ '      @FieldType varchar(20), ' + Char(13) + Char(10)
			+ '      @bit int, ' + Char(13) + Char(10)
			+ '      @char int, ' + Char(13) + Char(10)
			+ '      @sql varchar(Max) ' + Char(13) + Char(10)

			+ '   Set NoCount On ' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- check if audit param ok, EXIT if not ok' + Char(13) + Char(10)
			+ '   Exec ' + @SchemaName + '.procAudParamCheck ''' + @TableName + ''', @audParamOK Output, @audTableId Output, @audIdentityField Output, @audLogTable Output, ' + Char(13) + Char(10)
			+ '                                    @ParentIdField Output, @PKeyExpr Output' + Char(13) + Char(10)
			+ '   If @audParamOK = 0' + Char(13) + Char(10)
			+ '      Return' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- dump deleted & inserted values to local tmptables' + Char(13) + Char(10)
			+ '   Drop Table If Exists #tmpOldData' + Char(13) + Char(10)
			+ '   Drop Table If Exists #tmpNewData' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   Select * Into #tmpOldData FROM deleted' + Char(13) + Char(10)
			+ '   Select * Into #tmpNewData FROM inserted' + Char(13) + Char(10) + Char(13) + Char(10)
   
			+ '   -- then, derive the values for the audit log table, building only from the fields in vwAudFields' + Char(13) + Char(10)
			+ '   -- use a cursor to process proper fields' + Char(13) + Char(10)
			+ '   Declare table_cursor Cursor Local Fast_Forward For' + Char(13) + Char(10)

			--https://learn.microsoft.com/en-us/sql/t-sql/functions/columns-updated-transact-sql?view=sql-server-ver16
			--The ORDINAL_POSITION column of the INFORMATION_SCHEMA.COLUMNS view is not compatible with the bit pattern of columns returned by COLUMNS_UPDATED.
			--+ '	       Select FieldName, Ordinal_Position, FieldType, IsInAudit, IsInPKey' + Char(13) + Char(10)
			+ '	       Select FieldName, COLUMNPROPERTY(OBJECT_ID(TABLE_SCHEMA + ''.'' + TABLE_NAME),COLUMN_NAME, ''ColumnID'') AS Ordinal_Position, FieldType, IsInAudit, IsInPKey' + Char(13) + Char(10)  

			+ '	         From Information_Schema.Columns Inner Join ' + @SchemaName + '.vwAudFields ON TABLE_NAME = TableName AND COLUMN_NAME = FieldName' + Char(13) + Char(10)
			+ '               Where TableName = ''' + @TableName + ''' AND (IsInAudit <> 0 OR IsInPKey <> 0)' + Char(13) + Char(10)
			+ '                  Order By Ordinal_Position' + Char(13) + Char(10) + Char(13) + Char(10)
	
			+ '   Open table_Cursor' + Char(13) + Char(10)
			+ '   Fetch Next From table_cursor Into @Column_Name, @Ordinal_Position, @FieldType, @IsInAudit, @IsInPkey					-- fetch first record' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   While @@fetch_status = 0 Begin' + Char(13) + Char(10)
			+ '      -- log column if it is set for audit and if it was updated ...' + Char(13) + Char(10)
			+ '      If @IsInAudit <> 0 Begin' + Char(13) + Char(10)
			+ '         -- get proper position of the column updated flag (a bit) in the Columns_Updated bitarray' + Char(13) + Char(10)
			+ '         Set @bit = (@Ordinal_Position - 1 )% 8 + 1' + Char(13) + Char(10)
			+ '         Set @bit = power(2,@bit - 1)' + Char(13) + Char(10)
			+ '         Set @char = ((@Ordinal_Position - 1) / 8) + 1' + Char(13) + Char(10)
			+ '         If substring(Columns_Updated(),@char, 1) & @bit > 0 Begin' + Char(13) + Char(10)
			+ '            -- build the expression for it to be added to the audit log table fields' + Char(13) + Char(10)
			+ '            Set @UpdatedFields = @UpdatedFields + ''|'' + @Column_Name' + Char(13) + Char(10)
			+ '            Set @OldValues = @OldValues + ''+ ''''|'''' + '' + ' + @SchemaName + '.fnAudConcatField (''#tmpOldData'', @Column_Name, @FieldType) + '' ''' + Char(13) + Char(10)
			+ '            Set @NewValues = @NewValues + ''+ ''''|'''' + '' + ' + @SchemaName + '.fnAudConcatField (''#tmpNewData'', @Column_Name, @FieldType) + '' ''' + Char(13) + Char(10)
			+ '         End' + Char(13) + Char(10)
			+ '      End ' + Char(13) + Char(10)

			+ '      -- check if column is specified as part of the primary key ...' + Char(13) + Char(10) 
			+ '      If @IsInPKey <> 0' + Char(13) + Char(10)
			+ '         -- build the expression for it to be added to the audit log table PKey field' + Char(13) + Char(10)
			+ '         Set @PKeyValue = @PKeyValue + ''+ ''''|'' + @Column_Name + ''~'''' + ''' + Char(13) + Char(10)
			+ '                              + ' + @SchemaName + '.fnAudConcatField (''#tmpNewData'', @Column_Name, @FieldType) + '' ''' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '		-- fetch next record' + Char(13) + Char(10)
			+ '		Fetch Next From table_cursor INTO @Column_Name, @Ordinal_Position, @FieldType, @IsInAudit, @IsInPkey' + Char(13) + Char(10)
			+ '   End' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- close and deallocate cursor' + Char(13) + Char(10)
			+ '   Close table_cursor' + Char(13) + Char(10)
			+ '   Deallocate table_cursor' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- clean up the derived value strings' + Char(13) + Char(10)
			+ '   Set @UpdatedFields = '''''''' + substring(@UpdatedFields, 2, Len(@UpdatedFields)) + ''''''''' + Char(13) + Char(10)
			+ '   Set @OldValues = substring(@OldValues, 9, Len(@OldValues))' + Char(13) + Char(10)
			+ '   Set @NewValues = substring(@NewValues, 9, Len(@NewValues))' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- check if there are updates to monitored columns!' + Char(13) + Char(10)
			+ '   If @NewValues <> '''' Begin' + Char(13) + Char(10)
			+ '      -- log to the audit trail table' + Char(13) + Char(10)
			+ '      If @PKeyExpr = '''' Begin' + Char(13) + Char(10)
			+ '         Set @PKeyValue = '''' + substring(@PKeyValue, 5, Len(@PKeyValue))' + Char(13) + Char(10)
			+ '         Set @sql = ''INSERT INTO '' + @audLogTable + '' ( TableID, TranxType, PKey, UpdatedFields, OldValues, NewValues, UserName ) ''' + Char(13) + Char(10)
			+ '                     + ''SELECT '' +  CAST(@audTableId AS varchar(10)) + '', ''''upd'''', ''' + Char(13) + Char(10)
			+ '                           + '''''''' + @PkeyValue + '', '' + @UpdatedFields + '', '' + @OldValues + '', '' + @NewValues ' + Char(13) + Char(10)
			+ '                              + '', '''''' + IsNull(Cast(session_context(N''UserName'') as nvarchar),'''') + '''''' ''' + Char(13) + Char(10)
			+ '                              + ''FROM #tmpOldData Inner Join #tmpNewData On #tmpOldData.'' + @audIdentityField + '' = #tmpNewData.'' + @audIdentityField + '';''' + Char(13) + Char(10)
			+ '      End' + Char(13) + Char(10)
			+ '      Else Begin' + Char(13) + Char(10)
			+ '         Set @PkeyExpr = Replace(@PKeyExpr, ''@IdentityField'', ''#tmpOldData.'' + @audIdentityField )' + Char(13) + Char(10)
			+ '         Set @sql = ''INSERT INTO '' + @audLogTable + '' ( TableId, TranxType, PKey, UpdatedFields, OldValues, NewValues, UserName ) ''' + Char(13) + Char(10)
			+ '                     + ''SELECT '' +  CAST(@audTableId AS varchar(10)) + '', ''''upd'''', ''' + Char(13) + Char(10)
			+ '                           + ''tmp.PKeyExpr + '' + @PkeyValue + '', '' + @UpdatedFields + '', '' + @OldValues + '' '' + '', '' + @NewValues' + Char(13) + Char(10)
			+ '                              + '', '''''' + IsNull(Cast(session_context(N''UserName'') as nvarchar),'''') + '''''' ''' + Char(13) + Char(10)
			+ '                              + ''FROM #tmpOldData Inner Join #tmpNewData On #tmpOldData.'' + @audIdentityField + '' = #tmpNewData.'' + @audIdentityField + ' + Char(13) + Char(10)
			+ '										'' Inner Join ('' + @PKeyExpr + '') As tmp On #tmpOldData.'' + @ParentIdField + '' = tmp.tmpId;''' + Char(13) + Char(10)
			+ '      End' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '      -- insert into _tmp(data) values (@sql)' + Char(13) + Char(10)
			+ '      Exec (@sql)' + Char(13) + Char(10)
			+ '   End' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   Drop Table If Exists #tmpOldData' + Char(13) + Char(10)
			+ '   Drop Table If Exists #tmpNewData' + Char(13) + Char(10) + Char(13) + Char(10)

			+ 'End	-- end of audit trail' + Char(13) + Char(10)
			 
	EXEC (@sql)


    ------------------------------------------
    -- build delete trigger 
    ------------------------------------------
	Set @sql = 'CREATE TRIGGER ' + @SchemaName + '.' + @TableName + '_Audit_Delete' + ' ON '+ @SchemaName + '.' + @TableName + Char(13) + Char(10)
			+ '   AFTER Delete' + Char(13) + Char(10)
			+ '   NOT FOR REPLICATION AS' + Char(13) + Char(10) + Char(13) + Char(10)

			+ 'Begin' + Char(13) + Char(10)
			+ '   -- generated by procAudBuildTrigger (R9) on ' + Cast(GetDate() as varchar)  + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   Declare' + Char(13) + Char(10)
			+ '      @audTableId int,' + Char(13) + Char(10)
			+ '      @audIdentityField varchar(50),' + Char(13) + Char(10)
			+ '      @audLogTable varchar(50),' + Char(13) + Char(10)
			+ '      @Column_Name varchar(50),' + Char(13) + Char(10)
			+ '      @IsInPKey bit,' + Char(13) + Char(10)
			+ '      @IsInAudit bit,' + Char(13) + Char(10)
			+ '      @PKeyValue varchar(Max) = '''',' + Char(13) + Char(10)
			+ '      @PKeyExpr varchar(max),' + Char(13) + Char(10)
			+ '      @ParentIdField varchar(50),' + Char(13) + Char(10)
			+ '      @UpdatedFields varchar(Max) = '''',' + Char(13) + Char(10)
			+ '      @OldValues varchar(Max) = '''',' + Char(13) + Char(10)
			+ '      @FieldType varchar(20),' + Char(13) + Char(10)
			+ '      @audParamOK bit,' + Char(13) + Char(10)
			+ '      @bit int,' + Char(13) + Char(10)
			+ '      @char int,' + Char(13) + Char(10)
			+ '      @sql varchar(Max)' + Char(13) + Char(10)  + Char(13) + Char(10)

			+ '   Set NoCount On' + Char(13) + Char(10)

			+ '   -- check if audit param ok, EXIT if not ok' + Char(13) + Char(10)
			+ '   Exec ' + @SchemaName + '.procAudParamCheck ''' + @TableName + ''', @audParamOK Output, @audTableId Output, @audIdentityField Output, @audLogTable Output, ' + Char(13) + Char(10)
			+ '                              @ParentIdField Output, @PKeyExpr Output' + Char(13) + Char(10)

			+ '   If @audParamOK = 0' + Char(13) + Char(10)
			+ '      Return' + Char(13) + Char(10)

			+ '   -- dump deleted values to local tmptables' + Char(13) + Char(10)
			+ '   Drop Table If Exists #tmpOldData' + Char(13) + Char(10)
			+ '   Select * INTO #tmpOldData FROM deleted' + Char(13) + Char(10)

			+ '   -- then, derive the values for the audit log table, building only from the fields in vwAudFields' + Char(13) + Char(10)
			+ '   -- use a cursor to process proper fields' + Char(13) + Char(10)
			+ '   Declare table_cursor Cursor Local Fast_Forward For' + Char(13) + Char(10)
			+ '            Select FieldName, FieldType, IsInAudit, IsInPKey' + Char(13) + Char(10)
			+ '               From dbo.vwAudFields' + Char(13) + Char(10)
			+ '                  Where TableName = ''' + @TableName + ''' AND (IsInAudit <> 0 OR IsInPKey <> 0)' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   Open table_Cursor' + Char(13) + Char(10)
			+ '   -- fetch first record' + Char(13) + Char(10)
			+ '   Fetch Next From table_cursor Into @Column_Name, @FieldType, @IsInAudit, @IsInPkey' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   While @@fetch_status = 0 Begin' + Char(13) + Char(10)
			+ '      -- check if column is set for audit and it was updated ...' + Char(13) + Char(10)
			+ '      If @IsInAudit <> 0 Begin' + Char(13) + Char(10)
			+ '      -- build the expression for it to be added to the audit log table fields' + Char(13) + Char(10)
			+ '         Set @UpdatedFields = @UpdatedFields + ''|'' + @Column_Name' + Char(13) + Char(10)
			+ '         Set @OldValues = @OldValues + ''+ ''''|'''' + '' + dbo.fnAudConcatField (''#tmpOldData'', @Column_Name, @FieldType) + '' ''' + Char(13) + Char(10)
			+ '      End' + Char(13) + Char(10)
			+ '      -- check if column is specified as part of the primary key ...' + Char(13) + Char(10)
			+ '      If @IsInPKey <> 0' + Char(13) + Char(10)
			+ '         -- build the expression for it to be added to the audit log table PKey field' + Char(13) + Char(10)
			+ '         Set @PKeyValue = @PKeyValue + ''+ ''''|'' + @Column_Name + ''~'''' + ''' + Char(13) + Char(10)
			+ '                           + dbo.fnAudConcatField (''#tmpOldData'', @Column_Name, @FieldType) + '' ''' + Char(13) + Char(10)
			+ '      -- fetch next record' + Char(13) + Char(10)
			+ '      Fetch Next From table_cursor Into @Column_Name, @FieldType, @IsInAudit, @IsInPkey' + Char(13) + Char(10)
			+ '   End' + Char(13) + Char(10)
			+ '   -- close and deallocate cursor' + Char(13) + Char(10)
			+ '   Close table_cursor' + Char(13) + Char(10)
			+ '   DeAllocate table_cursor' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- clean up the derived value strings' + Char(13) + Char(10)
			+ '   Set @UpdatedFields = '''''''' + substring(@UpdatedFields, 2, Len(@UpdatedFields)) + ''''''''' + Char(13) + Char(10)
			+ '   Set @OldValues = substring(@OldValues, 9, Len(@OldValues))' + Char(13) + Char(10) + Char(13) + Char(10)

			+ '   -- log to the audit trail table' + Char(13) + Char(10)
			+ '   If @PKeyExpr = '''' Begin' + Char(13) + Char(10)
			+ '      Set @PKeyValue = '''''''' + substring(@PKeyValue, 5, Len(@PKeyValue))' + Char(13) + Char(10)
			+ '      Set @sql = ''INSERT INTO '' + @audLogTable + '' ( TableId, TranxType, PKey, UpdatedFields, OldValues, UserName )''' + Char(13) + Char(10)
			+ '                     + ''SELECT '' +  CAST(@audTableId AS varchar(10)) + '', ''''del'''', ''' + Char(13) + Char(10)
			+ '                              + @PkeyValue + '', '' + @UpdatedFields + '', '' + @OldValues + ' + Char(13) + Char(10)
			+ '                              + '', '''''' + IsNull(Cast(session_context(N''UserName'') as nvarchar),'''') + '''''' ''' + Char(13) + Char(10)
			+ '                     + ''FROM #tmpOldData''' + Char(13) + Char(10)
			+ '   End' + Char(13) + Char(10)
			+ '   Else Begin' + Char(13) + Char(10)
			+ '      Set @PkeyExpr = Replace(@PKeyExpr, ''@IdentityField'', ''#tmpOldData.'' + @audIdentityField )' + Char(13) + Char(10)
			+ '      Set @sql = ''INSERT INTO '' + @audLogTable + '' ( TableID, TranxType, PKey, UpdatedFields, OldValues, UserName ) ''' + Char(13) + Char(10)
			+ '                     + ''SELECT '' +  CAST(@audTableId AS varchar(10)) + '', ''''del'''', ''' + Char(13) + Char(10)
			+ '                              + ''tmp.PKeyExpr + '' + @PkeyValue + '', '' + @UpdatedFields + '', '' + @OldValues + ' + Char(13) + Char(10)
			+ '                              + '', '''''' + IsNull(Cast(session_context(N''UserName'') as nvarchar),'''') + '''''' ''' + Char(13) + Char(10)
			+ '                     + ''FROM #tmpOldData Inner Join ('' + @PKeyExpr + '') As tmp On #tmpOldData.'' + @ParentIdField + '' = tmp.tmpId;''' + Char(13) + Char(10)
			+ '   End' + Char(13) + Char(10)
			+ '   Exec (@sql)' + Char(13) + Char(10)
			+ '   Drop Table If Exists #tmpOldData' + Char(13) + Char(10)
			+ 'End -- end of audit' + Char(13) + Char(10)

    EXEC (@sql)

RETURN -- END OF SPROC

GO

/****** Object:  StoredProcedure [dbo].[procAudWebLogHeader]    Script Date: 11/21/2023 3:28:44 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-----------------------------------------------------------------
-- AUDIT TRAIL proc for web front-end log header
-----------------------------------------------------------------
-- 25-feb-2019 (fsn) - R9
-----------------------------------------------------------------

ALTER PROC [dbo].[procAudWebLogHeader] (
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
	--@pageSize int = 100,
	--@page int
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

	Set @sql = 'Select [log].AudTrailId, tbl.SystemType, tbl.DisplayName as [TableName], [log].UserName, [log].TranxDate, ' +
					--'Case [log].TranxType When ''upd'' Then ''Update'' When ''del'' Then ''Delete'' Else '''' End As TranxType ' + 
					'[log].TranxType' +
					', UpdatedFields, OldValues, NewValues ' +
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
	Set @sql += ' Order By TranxDate desc'

	-- apply paging
	--If @pageSize > 0 Begin
	--	Set @offsetRows = (@page - 1) * @pageSize
	--	Set @sql += ' Offset ' + cast(@offsetRows as varchar) + ' Rows Fetch Next ' + cast(@pageSize as varchar) + ' Rows Only'
	--End

	Declare @tmpTable Table (AudTrailId int, SystemType nvarchar(5), TableName nvarchar(25), UserName nvarchar(150), TranxDate DateTime2(7), TranxType nvarchar(15), UpdatedFields nvarchar(max), OldValues nvarchar(max), NewValues nvarchar(max))        

	Insert into @tmpTable (AudTrailId, SystemType, TableName, UserName, TranxDate, TranxType, UpdatedFields, OldValues, NewValues)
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

		Select tmp.AudTrailId, SystemType, TableName, UserName, TranxDate, TranxType 
		From @tmpTable tmp
		Inner Join (select distinct AudTrailId from @tmpIds) id on tmp.AudTrailId = id.AudTrailId		
	End
	Else 
	Begin
		Select AudTrailId, SystemType, TableName, UserName, TranxDate, TranxType From @tmpTable		
	End	
End

GO

exec procAudRemoveTriggerAll
go

exec procAudBuildTriggerAll @Schema_Name='dbo'
go
/* ty 20231122 HAPPY THANKSGIVING, ALL!*/

/* jack 11/22/2023 start */
EXECUTE sp_refreshview N'vwPatCountryApplicationWithScore';
GO



CREATE OR ALTER                                                         PROCEDURE [dbo].[procWebPatCountryApplicationPrintScreen]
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='Report
	FieldDelimiter')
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
								FROM [tblPatCountryApplication] WITH (NOLOCK) WHERE AppId in (SELECT AppId FROM @t)) p  
								UNPIVOT  
								([ColumnValue] FOR [ColumnName] IN   
								(CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6)  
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
   FROM [tblPatCountryApplication] WITH (NOLOCK) WHERE AppId in (SELECT AppId FROM @t)) p  
UNPIVOT  
   ([ColumnValue] FOR [ColumnName] IN   
      (CustomField1, CustomField2, CustomField3, CustomField4, CustomField5, CustomField6)  
)AS unpvt) As unpvt ON cfs.ColumnName = unpvt.ColumnName AND [TableName] = 'tblPatCountryApplication' AND Visible = 1 AND @PrintCustomFields = 1 AND @ElementOutput<>1 
) AS CustomFields

		ON 1=0
	) AS SubTable
	ON MainTable.CA_AppID = SubTable.DATA_AppID
	) AS DataTable
GO



/* jack 11/22/2023 end */

/* ronald 11/22/2023*/

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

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

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpDataImportList  from @List 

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

		Insert Into @Inventor(CaseNumber,LastName,FirstName,MiddleInitial)		   
		Select Distinct CaseNumber, LastName,FirstName,MiddleInitial From 
		(Select CaseNumber, [1] AS LastName,[2] AS FirstName,[3] AS MiddleInitial From 
		(
			Select CaseNumber, list2.Inventor,InvtrFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list2.Inventor Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Inventors,Row_Number() Over (Partition By CaseNumber,Inventors Order By RowNo) as RowNum From  #tmpDataImportList Where Inventors is not null) list
			Cross apply (Select Value as Inventor FROM STRING_SPLIT(list.Inventors, '`')) list2
			Cross apply (Select Value as InvtrFldValue FROM STRING_SPLIT(Inventor, '~')) list3
			Where list.RowNum=1 
		) Asgmt Pivot(
			MAX(InvtrFldValue)
			FOR rn IN([1],[2],[3])  
		) as pvt) src 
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
	   Select inv.InvId,invtr.InventorID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Inventor list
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


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER TRIGGER [dbo].[tblPatCountryApplication_IU_Trig]
ON [dbo].[tblPatCountryApplication]
FOR INSERT,UPDATE AS
Begin	

    Set Nocount On;

	If Exists(Select 1 from inserted Where inserted.CaseType='UEP') and 
	   Exists(Select 1 From inserted Inner Join tblPatInvention insertedInv on inserted.InvID=insertedInv.InvId 
	   Where Not Exists(Select 1 From tblPatCountryApplication ca Inner Join tblPatInvention inv on inv.InvId=ca.InvId 
	   Where ca.Country='UP' and (inv.CaseNumber=inserted.CaseNumber or (inv.FamilyNumber=insertedInv.FamilyNumber and insertedInv.FamilyNumber > ''))))
	Begin
	   Declare @msgUP nvarchar(100)
       Set @msgUP = 'UP country application record is required'
 	   RaisError (@msgUP,18,1)
	   If @@trancount > 0 Rollback Tran
	   Return
    End

    --auto add priority data 
	Declare @ValidCaseTypes varchar(max)
	Select @ValidCaseTypes = '|' + OptionValue + '|' From tblPubOptions where OptionKey='PMS' and OptionSubKey='PrioCaseType_AutoPopulate'

	Declare @CurrentDate datetime
	Set @CurrentDate = getdate()
	
	Delete prio From tblPatPriority prio Inner Join inserted on prio.InvId=inserted.InvId and prio.ParentAppId=inserted.AppId
	Insert into tblPatPriority (InvId, Country, CaseType, AppNumber, FilDate, ParentAppid, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	Select InvId, Country, CaseType, AppNumber, FilDate, Appid, CreatedBy, UpdatedBy, DateCreated, LastUpdate From 
	(Select inserted.InvId,inserted.Country,inserted.CaseType,inserted.AppNumber,inserted.FilDate,inserted.AppId,inserted.CreatedBy,inserted.UpdatedBy,@CurrentDate as DateCreated,
	  @CurrentDate as LastUpdate,  row_number() over(partition by invid, country,casetype, appnumber,fildate order by appid) as rowno
	   From inserted Where @ValidCaseTypes like '%|' + inserted.CaseType + '|%' and inserted.AppNumber is not null and inserted.AppNumber <> '' and inserted.FilDate is not null
			And Not Exists(Select 1 from tblPatPriority prio where prio.InvId=inserted.InvId and prio.AppNumber = inserted.AppNumber and prio.FilDate = inserted.FilDate 
			                             And prio.CaseType=inserted.CaseType And prio.Country=inserted.Country)) t1 Where rowno=1

	If @@ROWCOUNT > 0 and Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsRelatedCasesMassCopyOn' And OptionValue in ('yes','true','1')) 
     begin
	      Declare @Ids as TVP_AppInvId
		  Declare @UpdatedBy varchar(20)
		  Select Top 1 @UpdatedBy = UpdatedBy from inserted

          Insert into @Ids(Appid,Invid) Select AppId,InvId From inserted
		  Exec  procPatRelatedCasesMassCopyFamily @InvId=0,  @CreatedBy=@UpdatedBy,  @Ids=@Ids
     end

    --compute status and  date
	Update ca Set ca.ApplicationStatus = Case 
				When (inserted.IssDate Is Not Null Or (inserted.PatNumber Is Not Null and inserted.PatNumber <> '')) Then 'Granted'
				When inserted.ApplicationStatus = 'Allowed' Then 'Allowed'
				When (inserted.PubDate Is Not Null Or (inserted.PubNumber Is Not Null and inserted.PubNumber <> '')) Then 'Published'
				When (inserted.FilDate Is Not Null Or (inserted.AppNumber Is Not Null and inserted.AppNumber <> '')) Then 'Pending'
				Else 'Unfiled' End,
				ca.UpdatedBy = case when ca.UpdatedBy is null then ca.CreatedBy else ca.UpdatedBy end 
    From tblPatCountryApplication ca Inner Join inserted on ca.AppId=inserted.AppId
	Where inserted.ApplicationStatus is null or inserted.ApplicationStatus='' or Exists(Select 1 From tblPatApplicationStatus Where ApplicationStatus = inserted.ApplicationStatus And CPiAppStatus = 1)

	Update ca Set ca.ApplicationStatusDate=case when ca.ApplicationStatus = 'Granted' and inserted.IssDate Is Not Null then inserted.IssDate
	                                when ca.ApplicationStatus = 'Published' and inserted.PubDate Is Not Null then inserted.PubDate
	                                when ca.ApplicationStatus = 'Pending' and inserted.FilDate Is Not Null then inserted.FilDate

                                    --status is modified, use current date if new status date is not supplied
									Else case when deleted.AppId is not null and (
									      (inserted.ApplicationStatusDate is not null and deleted.ApplicationStatusDate is not null
									      and inserted.ApplicationStatusDate=deleted.ApplicationStatusDate)
									      or inserted.ApplicationStatusDate is null) then [dbo].[fnGetDate](getdate(),1) else  ca.ApplicationStatusDate end end     
	                                
	From tblPatCountryApplication ca Inner Join inserted on ca.AppId=inserted.AppId
	Left Join deleted on deleted.AppId=inserted.AppId
	Where deleted.AppId is null or deleted.ApplicationStatus <> ca.ApplicationStatus

	Update tblPatInvention Set DisclosureStatus = 'Filed' From tblPatInvention Inner Join Inserted ON tblPatInvention.InvID = Inserted.InvID
					Where Inserted.FilDate IS NOT NULL	AND tblPatInvention.DisclosureStatus = 'Open'

	Update ca Set ca.UPCStatusDate=[dbo].[fnGetDate](getdate(),1)
	From tblPatCountryApplication ca Inner Join inserted on ca.AppId=inserted.AppId Where inserted.UPCStatus is not null and inserted.UPCStatus <> '' and inserted.UPCStatusDate is null
         

End
go
/* ronald 11/22/2023 end*/

/* jay 11/28/2023 begin */
IF NOT EXISTS (SELECT 1 FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblCPiUsers]') AND name = 'WebApiAccessOnly')
	ALTER TABLE [tblCPiUsers] ADD [WebApiAccessOnly] [bit] NULL
GO
/* jay 11/28/2023 end */

/* ronald 11/29/2023*/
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
	@NoCLRecords varchar(max) OUTPUT								-- list of records with no country law (not copied)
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
			Select @ToFields = concat(@ToFields, ',[', f.FieldName,']') from tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName <> 'OwnerID'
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

       If Exists(Select 1 From tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName = 'OwnerID')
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

		If @CopyOwners=1 and not Exists(Select 1 From tblTmkTrademarkCopySetting f Where f.[Copy] = 1 And f.FieldName = 'OwnerID')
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
	Set @AddedRecords = ''; Set @ExistingRecords = ''; Set @NoCLRecords = ''

	Select @AddedRecords = @AddedRecords + '; ' + CaseNumber + '/' + Country + case IsNull(SubCase, '') When '' Then '' Else '-' + [SubCase] End
							From #tmpTmk t Where t.TmkId <> 0 And t.IsExists = 0
	
	Select @ExistingRecords = @ExistingRecords + '; ' + CaseNumber + '/' + Country + case IsNull(SubCase, '') When '' Then '' Else '-' + [SubCase] End
							From #tmpTmk t Where t.IsExists <> 0

	Select @NoCLRecords = @NoCLRecords + '; ' + CaseNumber + '/' + Country + case IsNull(SubCase, '') When '' Then '' Else '-' + [SubCase] End
							From #tmpTmk t Where t.IsExists =  0 And t.IsValidCLaw = 0 

	If @AddedRecords > '' Set @AddedRecords = Substring(@AddedRecords, 3, len(@AddedRecords)-2)
	If @ExistingRecords > '' Set @ExistingRecords = Substring(@ExistingRecords, 3, len(@ExistingRecords)-2)
	If @NoCLRecords > '' Set @NoCLRecords = Substring(@NoCLRecords, 3, len(@NoCLRecords)-2)

END
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procPatIDSNonPatLiteratureCopyFamily]
  @NonPatLiteratureIDs as TVP_RecId readonly,
  @UpdatedBy varchar(20),
  @AppIds as TVP_CopyIDSToFamily readonly,
  @ActionToGenerate varchar(60)=null,
  @BaseDate date=null,
  @DueDate date=null,
  @Indicator varchar(20)=null
As

Set NoCount On

-- source
Select inv.CaseNumber, inv.FamilyNumber, ca.AppId as SrcAppId, 
ids.NonPatLiteratureInfo, ids.DocFilePath, ids.RelatedDateFiled, ids.ReferenceDate, ids.ReferenceSrc, ids.ActiveSwitch, ids.FileId, ids.HasTranslation,ids.DataSource Into #tmpIdsCopyFamily
From tblPatAppNonPatLiterature ids 
Inner Join tblPatCountryApplication ca on ids.AppId=ca.AppId 
Inner Join tblPatInvention inv on ca.InvId=inv.InvId
Inner Join @NonPatLiteratureIDs sourceIds on sourceIds.Id=ids.NonPatLiteratureId

Declare @SrcAppId int
Select @SrcAppId=SrcAppId From #tmpIdsCopyFamily
Select dtn.AppId, @SrcAppId as SrcAppID Into #tmpIdsCopyDtn From @AppIds as dtn


Declare @AddedAppIds as TVP_RecId
Begin Transaction
Insert into tblPatAppNonPatLiterature(AppId, NonPatLiteratureInfo, DocFilePath, ReferenceDate, ReferenceSrc, ActiveSwitch, FileId, HasTranslation, DataSource,CreatedBy, UpdatedBy,DateCreated,LastUpdate)
    Output inserted.AppId Into @AddedAppIds 
	Select dtn.AppID, src.NonPatLiteratureInfo, src.DocFilePath, src.ReferenceDate, src.ReferenceSrc, src.ActiveSwitch, src.FileId, src.HasTranslation, src.DataSource,@UpdatedBy, @UpdatedBy,getdate(),getdate()
	From #tmpIdsCopyFamily src
	Inner Join #tmpIdsCopyDtn dtn on src.SrcAppId=dtn.SrcAppId
	And Not Exists(Select 1 from tblPatAppNonPatLiterature np Where  
				np.AppId = dtn.AppId and src.NonPatLiteratureInfo = np.NonPatLiteratureInfo)

Declare @CurrentDate datetime
Set @CurrentDate = getdate()

Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
Select ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionToGenerate,@BaseDate,0, @UpdatedBy,@UpdatedBy,@CurrentDate,@CurrentDate 
	From tblPatCountryApplication ca Inner Join @AppIds dtn On dtn.AppId=ca.AppId Inner Join @AddedAppIds added On dtn.AppId=added.Id Where dtn.GenAction=1
	And Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionToGenerate) -- and hdr.BaseDate=@BaseDate

Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
Select hdr.ActId, hdr.ActionType, @DueDate, @Indicator, @UpdatedBy,@UpdatedBy,@CurrentDate,@CurrentDate From tblPatActionDue hdr
	Inner Join @AddedAppIds dtn On dtn.Id=hdr.AppId Where hdr.ActionType=@ActionToGenerate and hdr.BaseDate=@BaseDate 
	And Not Exists(Select 1 From tblPatDueDate due Where due.ActId=hdr.ActId and due.ActionDue=@ActionToGenerate and due.DueDate=@DueDate)

Commit Transaction
go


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
	       RelatedPatNumber nvarchar(20),RelatedPubNumber nvarchar(20),RelatedActiveSwitch bit, ActiveSwitch bit,RelatedCaseType varchar(3),CaseType varchar(3),Country varchar(5),
		   ApplicationStatus nvarchar(15))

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
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus 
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
	   Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
       Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus   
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
		Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus   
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
	    Insert Into @Tmp (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber,RelatedPubNumber,RelatedActiveSwitch,ActiveSwitch,RelatedCaseType,CaseType,Country,ApplicationStatus)
		Select Distinct ca.AppId, f.AppId as RelatedAppId, f.CaseNumber, f.Country,f.Subcase, f.PatNumber,f.PubNumber,f.ActiveSwitch,st.ActiveSwitch,f.CaseType,ca.CaseType,ca.Country,ca.ApplicationStatus   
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
		Select * Into #tmp From @Tmp Where Country='US' and RelatedCountry='US' and CaseType <> 'PRO' and RelatedCaseType <> 'PRO' And ActiveSwitch=1 and RelatedActiveSwitch=1 and ApplicationStatus not in('Issued','Granted')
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
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted')
		  and related.Country='US' and related.CaseType <> 'PRO' and st2.ActiveSwitch=1 and rc.RelationshipType in('Family','Subject Matter')
		  and not exists(Select 1 From tblPatIDSRelatedCases ids Where ids.AppId=t1.AppId and ids.RelatedAppId=rc.RelatedAppId)
         
		  Insert Into #tmp3(AppId,RelatedAppId,CaseNumber,Country, SubCase,MatchTypeUsed,PatNumber)
          Select t1.AppId, rc.RelatedAppId, rc.RelatedCaseNumber, rc.RelatedCountry,rc.RelatedSubCase,'Cited' as MatchTypeUsed,rc.RelatedPatNumber
		  From @Tmp t1 Inner Join tblPatCountryApplication ca on ca.AppId=t1.AppId
		  Inner Join tblPatAppRelatedCases rc on rc.AppId=ca.AppId Inner Join 
		  tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus 
		  Where ca.Country='US' and ca.CaseType <> 'PRO' and st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted') and (rc.RelatedAppId is null or rc.RelatedAppId=0)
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

/* ronald 11/29/2023 end*/

/* ronald 11/30/2023*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'UserName' AND Object_ID = Object_ID(N'dbo.tblPatInventionCopySetting'))
BEGIN
    ALTER TABLE tblPatInventionCopySetting
	ADD  UserName varchar(20)
	
END
go

drop index IF EXISTS IX_tblPatInventionCopySetting on tblPatInventionCopySetting
go

CREATE UNIQUE INDEX IX_tblPatInventionCopySetting
ON tblPatInventionCopySetting (FieldName, UserName);
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'UserName' AND Object_ID = Object_ID(N'dbo.tblPatCountryApplicationCopySetting'))
BEGIN
    ALTER TABLE tblPatCountryApplicationCopySetting
	ADD  UserName varchar(20)
	
END
go

drop index IF EXISTS IX_tblPatCountryApplicationCopySetting on tblPatCountryApplicationCopySetting
go

CREATE UNIQUE INDEX IX_tblPatCountryApplicationCopySetting
ON tblPatCountryApplicationCopySetting (FieldName, UserName);
go

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'UserName' AND Object_ID = Object_ID(N'dbo.tblTmkTrademarkCopySetting'))
BEGIN
    ALTER TABLE tblTmkTrademarkCopySetting
	ADD  UserName varchar(20)
	
END
go

drop index IF EXISTS IX_tblTmkTrademarkCopySetting on tblTmkTrademarkCopySetting
go

CREATE UNIQUE INDEX IX_tblTmkTrademarkCopySetting
ON tblTmkTrademarkCopySetting (FieldName, UserName);
go
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'UserName' AND Object_ID = Object_ID(N'dbo.tblGMMatterCopySetting'))
BEGIN
    ALTER TABLE tblGMMatterCopySetting
	ADD  UserName varchar(20)
	
END
go

drop index IF EXISTS IX_tblGMMatterCopySetting on tblGMMatterCopySetting
go

CREATE UNIQUE INDEX IX_tblGMMatterCopySetting
ON tblGMMatterCopySetting (FieldName, UserName);
go
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'UserName' AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureCopySetting'))
BEGIN
    ALTER TABLE tblDMSDisclosureCopySetting
	ADD  UserName varchar(20)
	
END
go

drop index IF EXISTS IX_tblDMSDisclosureCopySetting on tblDMSDisclosureCopySetting
go

CREATE UNIQUE INDEX IX_tblDMSDisclosureCopySetting
ON tblDMSDisclosureCopySetting (FieldName, UserName);
go

/* ronald 11/30/2023 end */

DECLARE @ReleaseDate varchar(10) = '2023-12-01'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO