/* ronald 12/18/2023 */

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO





ALTER       PROCEDURE [dbo].[procTmkCostImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_TmkCostImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_TmkCostImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  

   Update tblTmkCostImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpTmkCostImportList  from @List 
   
	   UPDATE #tmpTmkCostImportList
	   SET CurrencyType = 'USD'
	   WHERE CurrencyType IS NULL OR CurrencyType LIKE ''

	   /* Validation  */	   
	   --1. Check for required fields: CaseNumber, Country, CostType, InvoiceDate, and InvoiceNumber 
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Cost Type, Invoice Date, or Invoice Number is empty',RowNo+1 From #tmpTmkCostImportList
			Where (CaseNumber is null or CaseNumber = '') OR (Country is null or Country = '') OR (CostType is null or CostType = '') OR (InvoiceDate is null) OR (InvoiceNumber is null or InvoiceNumber = '')			   

	   --2. validate currency type
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Currency type is not on file: %s',list.CurrencyType),list.RowNo+1 From #tmpTmkCostImportList list 
	   Where Not Exists(Select 1 From tblCurrencyType ct Where ct.CurrencyType=list.CurrencyType)

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblTmkCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate, Count(*) as DupeCount Into #tmpTmkCostImportDupes From #tmpTmkCostImportList 
			 Group By CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_, tmp.CostType, tmp.InvoiceNumber, tmp.InvoiceDate, list.RowNo Into #dupes 
		From #tmpTmkCostImportDupes tmp 
		Inner Join #tmpTmkCostImportList list On tmp.CaseNumber=list.CaseNumber 
												and tmp.Country=list.Country 
												and tmp.SubCase_=list.SubCase_ 
												and tmp.CostType=list.CostType 
												and tmp.InvoiceNumber=list.InvoiceNumber
												and tmp.InvoiceDate=list.InvoiceDate

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpTmkCostImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),dupes.RowNo+1 
			From  (Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,Min(RowNo) As MinRowNo 
												From #dupes group by CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber) noDupe
										Where dupe.CaseNumber=noDupe.CaseNumber 
											and dupe.Country=noDupe.Country 
											and dupe.SubCase_=noDupe.SubCase_ 
											and dupe.CostType=noDupe.CostType 
											and dupe.InvoiceDate=noDupe.InvoiceDate 
											and dupe.InvoiceNumber=noDupe.InvoiceNumber 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					 Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),RowNo+1 
				From #tmpTmkCostImportList list
				Where Exists(Select 1 From (Select tmk.CaseNumber,tmk.Country, tmk.SubCase,ct.CostType, ct.InvoiceDate, ct.InvoiceNumber
											From tblTmkTrademark tmk 
												Inner Join tblTmkCostTracking ct On tmk.TmkId=ct.TmkId) existing 
								Where existing.CaseNumber=list.CaseNumber 
								and existing.Country=list.Country 
								And existing.SubCase=list.SubCase_ 
								And existing.CostType=list.CostType 
								and existing.InvoiceDate=list.InvoiceDate
								and existing.InvoiceNumber=list.InvoiceNumber
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblTmkCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		  
	   End

	   --Records from import list match with existing main record
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('No existing entry: %s, %s %s',list.CaseNumber,list.Country,list.SubCase_),RowNo+1 
				From #tmpTmkCostImportList list
				Left Join tblTmkTrademark tmk ON list.CaseNumber = tmk.CaseNumber AND list.Country = tmk.Country AND list.SubCase_ = tmk.SubCase
				Where tmk.CaseNumber IS NULL AND tmk.Country IS NULL AND tmk.SubCase IS NULL
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblTmkCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Missing Entry',12,1)
			 Return
		  End

   
	   Begin Tran

	   -- auto add aux tables  
		Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpTmkCostImportList 
				Where AgentCode is not null and AgentCode <> '' And Not Exists(Select 1 From tblAgent Where tblAgent.Agent=#tmpTmkCostImportList.AgentCode)
	
		Insert Into tblTmkCostType(CostType,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate,DefaultCost) 
			Select Distinct CostType, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate, 0.00  
			From #tmpTmkCostImportList 
			  Where CostType is not null and CostType <> '' And Not Exists(Select 1 From tblTmkCostType Where tblTmkCostType.CostType=#tmpTmkCostImportList.CostType)
	 
       
	   --Append to tblTmkCostTracking	  

	   Insert Into tblTmkCostTracking
	       (TmkId,CaseNumber,Country,SubCase,
			CostType,InvoiceDate,InvoiceNumber,PayDate,InvoiceAmount,AgentID,Remarks,ExchangeRate,CurrencyType,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate)         
		   
			Select 
				tmk.TmkId,tmk.CaseNumber,tmk.Country,tmk.SubCase,
				ct.CostType,cost.InvoiceDate,cost.InvoiceNumber,cost.PayDate,ISNULL(cost.InvoiceAmount, 0.00),ag.AgentID,cost.Remarks,ISNULL(cost.ExchangeRate,1), cost.CurrencyType,
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,CostType,InvoiceDate,InvoiceNumber Order By RowNo) as RowNum 
						From #tmpTmkCostImportList) cost
				Inner Join tblTmkTrademark tmk on tmk.CaseNumber=cost.CaseNumber and tmk.Country=cost.Country and  tmk.SubCase=cost.SubCase_
				Left Join tblAgent ag on ag.Agent=cost.AgentCode
				Left Join tblTmkCostType ct on ct.CostType=cost.CostType
				Where cost.CostType is not null 
					and cost.InvoiceDate is not null 
					and cost.InvoiceNumber is not null 
					and cost.RowNum = 1 And Not Exists(Select 1 From tblTmkCostTracking 
																Where CaseNumber=cost.CaseNumber 
																and Country=cost.Country 
																and SubCase=cost.SubCase_ 
																and CostType=cost.CostType 
																and InvoiceDate=cost.InvoiceDate
																and InvoiceNumber=cost.InvoiceNumber);
       Set @RowCount=@@RowCount     

		Update tblTmkCostImportHistory Set NoOfRecordsImported=@RowCount,Status='Imported',Error='' Where ImportId=@ImportId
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

		Update tblTmkCostImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End
GO


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO




ALTER     PROCEDURE [dbo].[procPatCostImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_PatCostImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_PatCostImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  

   Update tblPatCostImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpPatCostImportList  from @List 
	  
	   UPDATE #tmpPatCostImportList
	   SET CurrencyType = 'USD'
	   WHERE CurrencyType IS NULL OR CurrencyType LIKE ''

	   /* Validation  */	   
	   --1. Check for required fields: CaseNumber, Country, CostType, InvoiceDate, and InvoiceNumber 
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Cost Type, Invoice Date, or Invoice Number is empty',RowNo+1 From #tmpPatCostImportList
			Where (CaseNumber is null or CaseNumber = '') OR (Country is null or Country = '') OR (CostType is null or CostType = '') OR (InvoiceDate is null) OR (InvoiceNumber is null or InvoiceNumber = '')			   
	   
	   --2. validate currency type
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Currency type is not on file: %s',list.CurrencyType),list.RowNo+1 From #tmpPatCostImportList list 
	   Where Not Exists(Select 1 From tblCurrencyType ct Where ct.CurrencyType=list.CurrencyType)

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate, Count(*) as DupeCount Into #tmpPatCostImportDupes From #tmpPatCostImportList 
			 Group By CaseNumber,Country,SubCase_,CostType, InvoiceNumber, InvoiceDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.Country,tmp.SubCase_, tmp.CostType, tmp.InvoiceNumber, tmp.InvoiceDate, list.RowNo Into #dupes 
		From #tmpPatCostImportDupes tmp 
		Inner Join #tmpPatCostImportList list On tmp.CaseNumber=list.CaseNumber 
												and tmp.Country=list.Country 
												and tmp.SubCase_=list.SubCase_ 
												and tmp.CostType=list.CostType 
												and tmp.InvoiceNumber=list.InvoiceNumber
												and tmp.InvoiceDate=list.InvoiceDate

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpPatCostImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),dupes.RowNo+1 
			From  (Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber,Min(RowNo) As MinRowNo 
												From #dupes group by CaseNumber,Country,SubCase_,CostType, InvoiceDate, InvoiceNumber) noDupe
										Where dupe.CaseNumber=noDupe.CaseNumber 
											and dupe.Country=noDupe.Country 
											and dupe.SubCase_=noDupe.SubCase_ 
											and dupe.CostType=noDupe.CostType 
											and dupe.InvoiceDate=noDupe.InvoiceDate 
											and dupe.InvoiceNumber=noDupe.InvoiceNumber 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s',CaseNumber,Country,SubCase_,CostType, 
					 Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),RowNo+1 
				From #tmpPatCostImportList list
				Where Exists(Select 1 From (Select ca.CaseNumber,ca.Country, ca.SubCase,ct.CostType, ct.InvoiceDate, ct.InvoiceNumber
											From tblPatCountryApplication ca 
												Inner Join tblPatCostTracking ct On ca.AppId=ct.AppId) existing 
								Where existing.CaseNumber=list.CaseNumber 
								and existing.Country=list.Country 
								And existing.SubCase=list.SubCase_ 
								And existing.CostType=list.CostType 
								and existing.InvoiceDate=list.InvoiceDate
								and existing.InvoiceNumber=list.InvoiceNumber
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		   
	   End

	   --Records from import list match with existing main record
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('No existing entry: %s, %s %s',list.CaseNumber,list.Country,list.SubCase_),RowNo+1 
				From #tmpPatCostImportList list
				Left Join tblPatCountryApplication app ON list.CaseNumber = app.CaseNumber AND list.Country = app.Country AND list.SubCase_ = app.SubCase
				Where app.CaseNumber IS NULL AND app.Country IS NULL AND app.SubCase IS NULL
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Missing Entry',12,1)
			 Return
		  End
		  
   
	   Begin Tran

	   -- auto add aux tables  
		Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPatCostImportList 
				Where AgentCode is not null and AgentCode <> '' And Not Exists(Select 1 From tblAgent Where tblAgent.Agent=#tmpPatCostImportList.AgentCode)
	
		Insert Into tblPatCostType(CostType,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate,DefaultCost) 
			Select Distinct CostType, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate, 0.00  
			From #tmpPatCostImportList 
			  Where CostType is not null and CostType <> '' And Not Exists(Select 1 From tblPatCostType Where tblPatCostType.CostType=#tmpPatCostImportList.CostType)
	 
       
	   --Append to tblPatCostTracking

	   Insert Into tblPatCostTracking
	       (AppId,CaseNumber,Country,SubCase,
			CostType,InvoiceDate,InvoiceNumber,PayDate,InvoiceAmount,AgentID,Remarks,ExchangeRate,CurrencyType,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate)         
		   
			Select 
				ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,
				ct.CostType,cost.InvoiceDate,cost.InvoiceNumber,cost.PayDate,ISNULL(cost.InvoiceAmount, 0.00),ag.AgentID,cost.Remarks,ISNULL(cost.ExchangeRate,1), cost.CurrencyType,
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,CostType,InvoiceDate,InvoiceNumber Order By RowNo) as RowNum 
						From #tmpPatCostImportList) cost
				Inner Join tblPatCountryApplication ca on ca.CaseNumber=cost.CaseNumber and ca.Country=cost.Country and  ca.SubCase=cost.SubCase_
				Left Join tblAgent ag on ag.Agent=cost.AgentCode
				Left Join tblPatCostType ct on ct.CostType=cost.CostType
				Where cost.CostType is not null 
					and cost.InvoiceDate is not null 
					and cost.InvoiceNumber is not null 
					and cost.RowNum = 1 And Not Exists(Select 1 From tblPatCostTracking 
																Where CaseNumber=cost.CaseNumber 
																and Country=cost.Country 
																and SubCase=cost.SubCase_ 
																and CostType=cost.CostType 
																and InvoiceDate=cost.InvoiceDate
																and InvoiceNumber=cost.InvoiceNumber);
       Set @RowCount=@@RowCount     
				   
		Update tblPatCostImportHistory Set NoOfRecordsImported=@RowCount,Status='Imported',Error='' Where ImportId=@ImportId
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

		Update tblPatCostImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End
GO


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO





ALTER       PROCEDURE [dbo].[procGmCostImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_GMCostImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_GMCostImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  

   Update tblGMCostImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  

	   Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(SubCase,'') as SubCase_  Into #tmpGMCostImportList  from @List 
   
	   UPDATE #tmpGMCostImportList
	   SET CurrencyType = 'USD'
	   WHERE CurrencyType IS NULL OR CurrencyType LIKE ''

	   /* Validation  */	   
	   --1. Check for required fields: CaseNumber, CostType, InvoiceDate, and InvoiceNumber 
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Cost Type, Invoice Date, or Invoice Number is empty',RowNo+1 From #tmpGMCostImportList
			Where (CaseNumber is null or CaseNumber = '') OR (CostType is null or CostType = '') OR (InvoiceDate is null) OR (InvoiceNumber is null or InvoiceNumber = '')			   

	   --2. validate currency type
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Currency type is not on file: %s',list.CurrencyType),list.RowNo+1 From #tmpGMCostImportList list 
	   Where Not Exists(Select 1 From tblCurrencyType ct Where ct.CurrencyType=list.CurrencyType)

	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblGMCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select CaseNumber,SubCase_,CostType, InvoiceNumber, InvoiceDate, Count(*) as DupeCount Into #tmpGMCostImportDupes From #tmpGMCostImportList 
			 Group By CaseNumber,SubCase_,CostType, InvoiceNumber, InvoiceDate Having Count(*) > 1 

	   Select tmp.CaseNumber,tmp.SubCase_, tmp.CostType, tmp.InvoiceNumber, tmp.InvoiceDate, list.RowNo Into #dupes 
		From #tmpGMCostImportDupes tmp 
		Inner Join #tmpGMCostImportList list On tmp.CaseNumber=list.CaseNumber 												
												and tmp.SubCase_=list.SubCase_ 
												and tmp.CostType=list.CostType 
												and tmp.InvoiceNumber=list.InvoiceNumber
												and tmp.InvoiceDate=list.InvoiceDate

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpGMCostImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s, %s %s, %s, %s, %s',CaseNumber,SubCase_,CostType, 
					Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),dupes.RowNo+1 
			From  (Select CaseNumber,SubCase_,CostType, InvoiceDate, InvoiceNumber,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select CaseNumber,SubCase_,CostType, InvoiceDate, InvoiceNumber,Min(RowNo) As MinRowNo 
												From #dupes group by CaseNumber,SubCase_,CostType, InvoiceDate, InvoiceNumber) noDupe
										Where dupe.CaseNumber=noDupe.CaseNumber 											
											and dupe.SubCase_=noDupe.SubCase_ 
											and dupe.CostType=noDupe.CostType 
											and dupe.InvoiceDate=noDupe.InvoiceDate 
											and dupe.InvoiceNumber=noDupe.InvoiceNumber 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s, %s %s, %s, %s, %s',CaseNumber,SubCase_,CostType, 
					 Case When InvoiceDate is null then '' else Replace(Convert(Char(11), InvoiceDate, 113),' ', '-') end, InvoiceNumber),RowNo+1 
				From #tmpGMCostImportList list
				Where Exists(Select 1 From (Select mat.CaseNumber, mat.SubCase,ct.CostType, ct.InvoiceDate, ct.InvoiceNumber
											From tblGMMatter mat 
												Inner Join tblGMCostTracking ct On mat.MatId=ct.MatId) existing 
								Where existing.CaseNumber=list.CaseNumber 
								And existing.SubCase=list.SubCase_ 
								And existing.CostType=list.CostType 
								and existing.InvoiceDate=list.InvoiceDate
								and existing.InvoiceNumber=list.InvoiceNumber
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblGMCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		  
	   End


	   --Records from import list match with existing main record
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('No existing entry: %s, %s %s',list.CaseNumber,list.SubCase_),RowNo+1 
				From #tmpGMCostImportList list
				Left Join tblGMMatter mat ON list.CaseNumber = mat.CaseNumber AND list.SubCase_ = mat.SubCase
				Where mat.CaseNumber IS NULL AND mat.SubCase IS NULL
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPatCostImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Missing Entry',12,1)
			 Return
		  End
		  

   
	   Begin Tran

	   -- auto add aux tables  
		Insert Into tblAgent(Agent,AgentName,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct AgentCode, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpGMCostImportList 
				Where AgentCode is not null and AgentCode <> '' And Not Exists(Select 1 From tblAgent Where tblAgent.Agent=#tmpGMCostImportList.AgentCode)
	
		Insert Into tblGMCostType(CostType,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate,DefaultCost) 
			Select Distinct CostType, 'Added from Cost Tracking import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate, 0.00  
			From #tmpGMCostImportList 
			  Where CostType is not null and CostType <> '' And Not Exists(Select 1 From tblGMCostType Where tblGMCostType.CostType=#tmpGMCostImportList.CostType)
	 
       
	   --Append to tblGMCostTracking	  

	   Insert Into tblGMCostTracking
	       (MatId,CaseNumber,SubCase,
			CostType,InvoiceDate,InvoiceNumber,PayDate,InvoiceAmount,AgentID,Remarks,ExchangeRate,CurrencyType,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate)         
		   
			Select 
				mat.MatId,mat.CaseNumber,mat.SubCase,
				ct.CostType,cost.InvoiceDate,cost.InvoiceNumber,cost.PayDate,ISNULL(cost.InvoiceAmount, 0.00),ag.AgentID,cost.Remarks,ISNULL(cost.ExchangeRate,1), cost.CurrencyType,
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By CaseNumber,SubCase_,CostType,InvoiceDate,InvoiceNumber Order By RowNo) as RowNum 
						From #tmpGMCostImportList) cost
				Inner Join tblGMMatter mat on mat.CaseNumber=cost.CaseNumber and  mat.SubCase=cost.SubCase_
				Left Join tblAgent ag on ag.Agent=cost.AgentCode
				Left Join tblGMCostType ct on ct.CostType=cost.CostType
				Where cost.CostType is not null 
					and cost.InvoiceDate is not null 
					and cost.InvoiceNumber is not null 
					and cost.RowNum = 1 And Not Exists(Select 1 From tblGMCostTracking 
																Where CaseNumber=cost.CaseNumber 																
																and SubCase=cost.SubCase_ 
																and CostType=cost.CostType 
																and InvoiceDate=cost.InvoiceDate
																and InvoiceNumber=cost.InvoiceNumber);
       Set @RowCount=@@RowCount     

		Update tblGMCostImportHistory Set NoOfRecordsImported=@RowCount,Status='Imported',Error='' Where ImportId=@ImportId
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

		Update tblGMCostImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End
GO

/* ronald 12/18/2023 end */


/* ty 20231218 start */
/****** Object:  StoredProcedure [dbo].[procGMGlobalUpdate]    Script Date: 12/18/2023 9:43:44 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

------------------------------------
-- R9 General Matter Global Update
--   adapted from R8 with changes
-------------------------------------
ALTER   Procedure [dbo].[procGMGlobalUpdate]
	( 
		@UpdateField nvarchar(20) = '' 
	    , @DataFrom int = null
		, @DataTo int = null
		, @DateDataFrom datetime = null 
		, @DateDataTo datetime = null 
		, @CaseNumber nvarchar(25) = null
		--, @Attorney nvarchar(20) = null, @AttorneyName nvarchar(120) = null
		
		, @Client nvarchar(20) = null, @ClientName nvarchar(120) = null
		, @Agent nvarchar(20) = null, @AgentName nvarchar(120) = null		
		
		, @EffectiveOpenDateFrom datetime = null, @EffectiveOpenDateTo datetime = null
		, @TerminationEndDateFrom datetime = null, @TerminationEndDateTo datetime = null
		
		, @MatterStatuses nvarchar(max) = null		
		, @ActiveSwitch int = null 
		, @UserName nvarchar(20) 
		, @Remarks nvarchar(max) = null	
		, @RespOffice nvarchar(10) = null
		, @DeDocketActions bit = null
		, @DeDocketTakenDateFrom int = null
		, @DeDocketTakenDate datetime = null
		, @UpdateStatusDate bit = null
		, @StatusDate datetime = null
		, @Keywords nvarchar(max) = null
		, @InvoiceNumber nvarchar(50) = null 
		, @InvoiceDateFrom datetime = null, @InvoiceDateTo datetime = null
		, @KeyIds as TVP_RecId readonly
		, @RowCount int = Null Output 		
	)

As Begin
	Set NoCount On

	Declare @ActiveSwitchBit bit = null
	Declare @DataFromCode nvarchar(100), @DataToCode nvarchar(100)
	Declare @sql nvarchar(max) 

	-- exit if datafrom = datato, or trying to blank out: matter status
	Set @UpdateField = UPPER(@UpdateField)
	If (@DataFrom = @DataTo) Or 
		((@UpdateField = 'MATTERSTATUS') And @DataTo = 0) Begin
		Raiserror ('Sorry, you cannot clear this field!', 11, 1)
		Return
	End

	Set @DataTo = iif(@DataTo = 0, NULL, @DataTo)

	-- active switch convert
	If @ActiveSwitch <> 2 Set @ActiveSwitchBit = cast(@ActiveSwitch as bit)

	-- create tmp table
	DECLARE @t TABLE([Id] int, MatId int )

	-- add single quotes
	DECLARE @tempCaseNumber nvarchar(120)	
	DECLARE @tempClientName nvarchar(120)
	DECLARE @tempAgentName nvarchar(120)
	DECLARE @tempKeywords nvarchar(max)
	DECLARE @tempInvoiceNumber nvarchar(120)
	
	SET @tempCaseNumber = REPLACE(@CaseNumber, '''', '''''')	
	SET @tempClientName = REPLACE(@ClientName, '''', '''''')
	SET @tempAgentName = REPLACE(@AgentName, '''', '''''')
	SET @tempKeywords = REPLACE(@Keywords, '''', '''''')
	SET @tempInvoiceNumber = REPLACE(@InvoiceNumber, '''', '''''')
	

	Exec @sql = dbo.fnGMGlobalUpdate_BuildSql  
							@UpdateField = @UpdateField, @DataFrom = @DataFrom, 
							@CaseNumber = @tempCaseNumber,
							--@Attorney = @Attorney, @AttorneyName = @tempAttyName, 							
							@Client = @Client, @ClientName = @tempClientName, 
							@Agent = @Agent, @AgentName = @tempAgentName, 
							@EffectiveOpenDateFrom = @EffectiveOpenDateFrom, @EffectiveOpenDateTo = @EffectiveOpenDateTo, 
							@TerminationEndDateFrom = @TerminationEndDateFrom, @TerminationEndDateTo = @TerminationEndDateTo, 							
							@MatterStatuses = @MatterStatuses, 
							@Keywords = @tempKeywords,
							@ActiveSwitch = @ActiveSwitchBit, @RespOffice = @RespOffice,
							@DateDataFrom = @DateDataFrom, 
							@InvoiceNumber=@tempInvoiceNumber,@InvoiceDateFrom=@InvoiceDateFrom,
							@InvoiceDateTo=@InvoiceDateTo
--print @sql
--return

	Insert Into @t
	EXECUTE sp_executesql @sql

	Delete From @t Where Id Not In(Select Id From @KeyIds)

	----------------------------------------- Get Possible Conflicts -------------------------------- remove them from the temp table
	DECLARE @IsClientMatter_On AS bit
	DECLARE @ClientMatter_Divider AS nvarchar(1)
	Declare @ConflictIDs nvarchar(max) = ''
	Declare @ClientCode nvarchar(max)

	-- attorney conflict
	If @UpdateField = 'ATTORNEY' Begin			-- attorney conflict
		Select @ConflictIDs = @ConflictIDs + '|' + cast (tTo.MatId as nvarchar) 
			From 
				(Select Distinct t.Matid from tblGMMatterAttorney atty With (NoLock) Inner Join @t t On atty.MatId = t.MatId where AttorneyID = @DataTo) as tTo
		If @ConflictIDs <> '' Set @ConflictIDs += '|'
	End

	-- client-matter conflict
	If @UpdateField = 'CLIENT' Begin
		Set @IsClientMatter_On = IIF(dbo.fnGetPubOption('GMS','IsClientMatterOn')  = 'YES' , 1, 0)

		If @IsClientMatter_On = 1 Begin
			Set @ClientMatter_Divider = dbo.fnGetPubOption('GMS','ClientMatter_Divider') 
			If @ClientMatter_Divider = '' Set @ClientMatter_Divider = '.'

			Select @ClientCode = client from tblclient where clientid = @datato

			Select @ConflictIDs = @ConflictIDs + '|' + cast (gm.MatId as nvarchar) 
				From [tblGMMatter] [gm] With (NoLock) 
					Inner Join @t [t] ON [gm].[MatId] = [t].[Id]
					Inner Join [tblGMMatter] [e] With (NoLock) ON @ClientCode + @ClientMatter_Divider + [gm].[MatterNumber] = [e].CaseNumber
					--Inner Join [tblGMMatter] [e] With (NoLock) ON @DataTo + @ClientMatter_Divider + [gm].[MatterNumber] = [e].CaseNumber
			-- remove conflicts from tmptable
			Delete From @t Where @ConflictIDs Like '''%|' + cast(MatId as nvarchar) + '|%'''
		End
	End
	If @ConflictIDs <> '' Set @ConflictIDs += '|'
	

	----------------------------------------- Update Records --------------------------------
	Declare @RunDate datetime = GetDate()
	Set @Remarks = IsNull(@Remarks,'')
	If @Remarks > '' Set @Remarks += CHAR(13) + CHAR(10)

	Begin Tran
		-- Action Due
		If @UpdateField = 'RESPATTY' Begin
			Update ad 
				Set	ad.UpdatedBy = @UserName
					, ad.LastUpdate = @RunDate
					, ad.ResponsibleId = @DataTo
					, ad.Remarks = @Remarks + IsNull(ad.Remarks, '')
				From tblGMActionDue ad Inner Join @t t on ad.ActId = t.Id
			Select @RowCount = @@ROWCOUNT 
		End 	
		
		Else If  @UpdateField = 'AGENT' Begin
			Update gm 
				Set	gm.UpdatedBy = @UserName
					, gm.LastUpdate = @RunDate
					, gm.AgentId = @DataTo
					, gm.Remarks = @Remarks + IsNull(gm.Remarks, '')
				From tblGMMatter gm Inner Join @t t on gm.MatId = t.Id
			Select @RowCount = @@ROWCOUNT 
		End 
		
		Else If  @UpdateField = 'MATTERSTATUS' Begin
			IF @DataFrom=-1
            	Set @DataFromCode = '[Active Status]'
            Else
             	Select @DataFromCode = MatterStatus From tblGMMatterStatus Where MatterStatusId = @DataFrom
			
			Select @DataToCode = MatterStatus From tblGMMatterStatus Where MatterStatusId = @DataTo
			If @DataToCode Is Not Null
				Update gm 
					Set	gm.UpdatedBy = @UserName
						, gm.LastUpdate = @RunDate
						, gm.MatterStatus = @DataToCode
						, gm.Remarks = @Remarks + IsNull(gm.Remarks, '')
					From tblGMMatter gm Inner Join @t t on gm.MatId = t.Id
			Select @RowCount = @@ROWCOUNT 

			If (@DeDocketActions=1 and not (@DeDocketTakenDateFrom=3 and @DeDocketTakenDate is null))
			Begin
			   If (@DataFrom=-1 or Exists(Select 1 From tblGMMatterStatus Where MatterStatusID = @DataFrom And ActiveSwitch=1)) And
			      Exists(Select 1 From tblGMMatterStatus Where MatterStatusID = @DataTo And ActiveSwitch=0)
				  Update dd Set dd.DateTaken = case @DeDocketTakenDateFrom 
				                                  when  1 Then getdate()
												  when  2 Then dd.DueDate
												  when  3 Then @DeDocketTakenDate end,
                                dd.UpdatedBy = @UserName,dd.LastUpdate = @RunDate
												  From tblGMDueDate dd Inner Join tblGMActionDue act on act.ActId=dd.ActId 
												  Where  dd.DateTaken is null and act.MatId In (Select Id From @t)
			End

			If (@UpdateStatusDate=1 and not @StatusDate is null)
			Begin
			   --If Exists(Select 1 From tblGMMatterStatus Where MatterStatusID = @DataFrom And ActiveSwitch=1) And
			   --   Exists(Select 1 From tblGMMatterStatus Where MatterStatusID = @DataTo And ActiveSwitch=0)
				  Update mat 
					Set	mat.MatterStatusDate = @StatusDate,mat.UpdatedBy = @UserName,mat.LastUpdate = @RunDate
					From tblGMMatter mat Inner Join @t t on mat.MatId = t.Id
			End
		End 

		Else If @UpdateField = 'ATTORNEY' Begin
			Update atty
				Set atty.UpdatedBy = @UserName
					, atty.LastUpdate = @RunDate
					, atty.AttorneyID = @DataTo 
					--, tmk.Remarks = @Remarks + IsNull(tmk.[Remarks],'')
				From tblGMMatterAttorney atty 
				Inner Join @t t ON atty.AttID = t.Id
				Where CharIndex(Cast([atty].MatId as nvarchar), @ConflictIDs) = 0	-- update only when there's no conflict
			Select @RowCount = @@ROWCOUNT 
		End	

		Else If @UpdateField = 'CLIENT' and @IsClientMatter_On =0 Begin
			Update gm
				Set gm.UpdatedBy = @UserName
					, gm.LastUpdate = @RunDate
					, gm.ClientID = @DataTo 
					, gm.Remarks = @Remarks + IsNull(gm.[Remarks],'')					
				From tblGMMatter gm Inner Join @t t ON gm.MatId = t.Id
			Select @RowCount = @@ROWCOUNT 
		End	
		
		Else If @UpdateField = 'CLIENT' and @IsClientMatter_On =1 Begin
			Update gm
				Set gm.UpdatedBy = @UserName
					, gm.LastUpdate = @RunDate
					, gm.ClientID = @DataTo 
					, gm.Remarks = @Remarks + IsNull(gm.[Remarks],'')
					, gm.CaseNumber = @ClientCode + @ClientMatter_Divider + gm.MatterNumber
				From tblGMMatter gm Inner Join @t t ON gm.MatId = t.Id
			Select @RowCount = @@ROWCOUNT 
		End		

		Else If @UpdateField = 'PAYDATE' Begin
		    Set @DataFromCode = case when @DateDataFrom is not null then convert(varchar, @DateDataFrom, 106) else '' end
		    Set @DataToCode = case when @DateDataTo is not null then convert(varchar, @DateDataTo, 106) else '' end
		
			Update cost
					SET cost.[UpdatedBy] = @UserName
					  , cost.[LastUpdate] = @RunDate
					  , cost.PayDate = @DateDataTo
					  , cost.Remarks = @Remarks + IsNull(cost.Remarks, '')
				From tblGMCostTracking cost Inner Join @t t ON cost.CostTrackId = t.Id
			Select @RowCount = @@ROWCOUNT 
			Update mat 
					Set	mat.UpdatedBy = @UserName
						, mat.LastUpdate = @RunDate
					From tblGMCostTracking cost Inner Join @t t ON cost.CostTrackId = t.Id
					Inner Join tblGMMatter mat on mat.MatId=cost.MatId
		End

	Commit Tran


	----------------------------------------- Log Update --------------------------------

	--set labels for Client, Agent
	Declare @lblClient nvarchar(25) 
	Declare @lblClientName nvarchar(25)	
	Declare @lblAgent nvarchar(25)
	Declare @lblAgentName nvarchar(25)

	select @lblClient = OptionValue FROM tblPubOptions WHERE OptionKey = 'GMS' AND OptionSubKey = 'LabelClient'
	select @lblClientName = OptionValue FROM tblPubOptions WHERE OptionKey = 'GMS' AND OptionSubKey = 'LabelClientName'
	
	select @lblAgent = OptionValue FROM tblPubOptions WHERE OptionKey = 'GMS' AND OptionSubKey = 'LabelAgent'
	select @lblAgentName = OptionValue FROM tblPubOptions WHERE OptionKey = 'GMS' AND OptionSubKey = 'LabelAgentName'
	
	-- get codes for id
	If @UpdateField IN ('ATTORNEY', 'RESPATTY') Begin
		Select @DataFromCode = Attorney From tblAttorney Where AttorneyId = @DataFrom
		Select @DataToCode = Attorney From tblAttorney Where AttorneyId = @DataTo
	End
	Else If @UpdateField = 'AGENT' Begin
		Select @DataFromCode = Agent From tblAgent Where AgentId = @DataFrom
		Select @DataToCode = Agent From tblAgent Where AgentId = @DataTo

		if ISNULL(@lblAgent, '') <> ''
			Select @UpdateField = UPPER(@lblAgent)
	End
	Else If @UpdateField = 'CLIENT' Begin
		Select @DataFromCode = Client From tblClient Where ClientId = @DataFrom
		Select @DataToCode = Client From tblClient Where ClientId = @DataTo

		if ISNULL(@lblClient, '') <> ''
			Select @UpdateField = UPPER(@lblClient)
	End

	-- concat criteria
	Set @sql = @UpdateField + ' = ' 
	If @DataFrom = 0 Set @sql += '''''' Else Set @sql += @DataFromCode
	If IsNull(@CaseNumber, '') <> '' Set @sql += ' And (CaseNumber Like ' + @CaseNumber + ')'

	--If IsNull(@Attorney, '') <> '' Set @sql += ' And (Attorney Like ' + @Attorney + ')'
	--If IsNull(@AttorneyName, '') <> '' Set @sql += ' And (Attorney-Name Like ' + @AttorneyName + ')'
	
	If IsNull(@Client, '') <> '' Set @sql += ' And (' + ISNULL(@lblClient, 'Client') + ' Like ' + @Client + ')'
	If IsNull(@ClientName, '') <> '' Set @sql += ' And (' + ISNULL(@lblClientName, 'ClientName') + ' Like ' + @ClientName + ')'
	If IsNull(@Agent, '') <> '' Set @sql += ' And (' + ISNULL(@lblAgent, 'Agent') + ' Like ' + @Agent + ')'
	If IsNull(@AgentName, '') <> '' Set @sql += ' And (' + ISNULL(@lblAgentName, 'AgentName') + ' Like ' + @AgentName + ')'
	
	If @EffectiveOpenDateFrom Is Not Null Set @sql += ' And (EffectiveOpenDate >= ' + Cast(@EffectiveOpenDateFrom AS nvarchar) + ')'
	If @EffectiveOpenDateTo Is Not Null Set @sql += ' And (EffectiveOpenDate <= ' + Cast(@EffectiveOpenDateTo AS nvarchar) + ')'
	If @TerminationEndDateFrom Is Not Null Set @sql += ' And (TerminationEndDate >= ' + Cast(@TerminationEndDateFrom AS nvarchar) + ')'
	If @TerminationEndDateTo Is Not Null Set @sql += ' And (TerminationEndDate <= ' + Cast(@TerminationEndDateTo AS nvarchar) + ')'
	
	If IsNull(@MatterStatuses, '') <> '' Set @sql += ' And (MatterStatus IN ( ' + @MatterStatuses + ' ))'
	If @ActiveSwitch Is Not Null Set @sql += ' And (ActiveSwitch = ' + Cast(@ActiveSwitchBit AS nvarchar) + ')'
	If IsNull(@Keywords, '') <> '' Set @sql += ' And (Keyword IN ( ' + @Keywords + ' ))'

	If @InvoiceNumber Is Not Null
	   Set @sql += ' And (InvoiceNumber Like N''' + @InvoiceNumber + ''')'
	If @InvoiceDateFrom Is Not Null
	   Set @sql += ' And (InvoiceDate >= ''' + cast(@InvoiceDateFrom as nvarchar) + ''')'
    If @InvoiceDateTo Is Not Null
	   Set @sql += ' And (InvoiceDate <= ''' + cast(@InvoiceDateTo as nvarchar) + ''')'

	If @RespOffice Is Not Null Set @sql += ' And (RespOffice Like ' + @RespOffice + ')'
	
	-- log
	Insert Into tblGMGlobalUpdateLog ( UpdateField, DataFrom, DataTo, Criteria, Remarks, RecCount, UpdatedOn, UpdatedBy, UpdateIds )
		Select @UpdateField, @DataFromCode, @DataToCode, @sql, Case When @Remarks = '' Then Null Else @Remarks End, @RowCount, @RunDate, @UserName, 
				(select CAST(Id as nvarchar) AS Id from @t AS [Tmk] for xml auto)

	Set NoCount Off
	
End

GO

/****** Object:  StoredProcedure [dbo].[procGMGlobalUpdate_RecordsAffected]    Script Date: 12/18/2023 9:58:18 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

------------------------------------
-- R9 General Matter Global Update
--   adapted from R8 with massive changes
-------------------------------------
ALTER   Procedure [dbo].[procGMGlobalUpdate_RecordsAffected]
	( 
		@UpdateField varchar(20) = '' 
	    , @DataFrom int = null
		, @DataTo int = null
		, @DateDataFrom datetime = null 
		, @DateDataTo datetime = null 
		, @CaseNumber varchar(25) = null		
		--, @Attorney varchar(20) = null, @AttorneyName varchar(120) = null
		, @Client varchar(20) = null, @ClientName varchar(120) = null
		, @Agent varchar(20) = null, @AgentName varchar(120) = null	
		
		, @EffectiveOpenDateFrom datetime = null, @EffectiveOpenDateTo datetime = null
		, @TerminationEndDateFrom datetime = null, @TerminationEndDateTo datetime = null		
		
		, @MatterStatuses varchar(max) = null		
		, @ActiveSwitch int = null 
		, @UserName varchar(20) = null
		, @Remarks varchar(max) = null	
		, @RespOffice varchar(10) = null
		, @DeDocketActions bit = null
		, @DeDocketTakenDateFrom int = null
		, @DeDocketTakenDate datetime = null
		, @UpdateStatusDate bit = null
		, @StatusDate datetime = null
		, @Keywords varchar(max) = null
		, @InvoiceNumber nvarchar(50) = null 
		, @InvoiceDateFrom datetime = null, @InvoiceDateTo datetime = null
		, @KeyIds nvarchar(max) = null
		,@Page int = 1
		,@PageSize int = 20
		,@RowCount int = Null Output 		
	)

As Begin
	Set NoCount On

	Declare @IsAct_updt bit = 0
	Declare @IsAttorney_updt bit = 0
	Declare @IsCost_updt bit = 0

	Declare @ActiveSwitchBit bit = null	
	Declare @sql nvarchar(max) 
	Declare @Offset int = (@Page -1) * @PageSize

	Set @UpdateField = UPPER(@UpdateField)
	
	-- active switch convert
	If @ActiveSwitch <> 2 Set @ActiveSwitchBit = cast(@ActiveSwitch as bit)
	
	-- mark update level
	If @UpdateField = 'RESPATTY' Set @IsAct_updt = 1
	ELSE IF @UpdateField = 'ATTORNEY' Set @IsAttorney_updt = 1
	Else If @UpdateField = 'PAYDATE' Set @IsCost_updt = 1

	-- create tmp table
	DECLARE @t TABLE([Id] int, MatId int )

	-- add single quotes
	--SET @AttorneyName = REPLACE(@AttorneyName, '''', '''''')
	SET @CaseNumber = REPLACE(@CaseNumber, '''', '''''')
	SET @ClientName = REPLACE(@ClientName, '''', '''''')
	SET @AgentName = REPLACE(@AgentName, '''', '''''')
	SET @Keywords = REPLACE(@Keywords, '''', '''''')
	SET @InvoiceNumber = REPLACE(@InvoiceNumber, '''', '''''')

	Exec @sql = dbo.fnGMGlobalUpdate_BuildSql  
							@UpdateField = @UpdateField, @DataFrom = @DataFrom, 
							@CaseNumber = @CaseNumber,
							--@Attorney = @Attorney, @AttorneyName = @AttorneyName, 							
							@Client = @Client, @ClientName = @ClientName, 
							@Agent = @Agent, @AgentName = @AgentName, 	
							@EffectiveOpenDateFrom = @EffectiveOpenDateFrom, @EffectiveOpenDateTo =@EffectiveOpenDateTo, 
							@TerminationEndDateFrom = @TerminationEndDateFrom, @TerminationEndDateTo = @TerminationEndDateTo,
							@MatterStatuses = @MatterStatuses, 
							@Keywords = @Keywords,
							@ActiveSwitch = @ActiveSwitchBit, @RespOffice = @RespOffice,
							@DateDataFrom = @DateDataFrom, 
							@InvoiceNumber=@InvoiceNumber,@InvoiceDateFrom=@InvoiceDateFrom,
							@InvoiceDateTo=@InvoiceDateTo

--print '--- sql ---'
--print @sql
--return

	Insert Into @t
	EXECUTE sp_executesql @sql

	----------------------------------------- Get Possible Conflicts --------------------------------
	DECLARE @IsClientMatter_On AS bit
	DECLARE @ClientMatter_Divider AS varchar(1)
	Declare @ConflictIDs varchar(max) = ''	
	Declare @ClientCode nvarchar(max)

	-- Attorney conflict
	If @IsAttorney_updt = 1 Begin					-- Attorney conflict
		Select @ConflictIDs = @ConflictIDs + '|' + cast (tTo.MatId as varchar)  + '|' 
			From 
				(Select Distinct t.MatId From tblGMMatterAttorney matAtty With (NoLock)
						Inner Join @t t On matAtty.MatId = t.MatId 
						Inner Join tblAttorney atty With (NoLock) On matAtty.AttorneyID = atty.AttorneyID 
						where matAtty.AttorneyID = @DataTo) as tTo
	
	End

	-- client-matter conflict
	ELSE If @UpdateField = 'CLIENT' Begin
		Set @IsClientMatter_On = IIF(dbo.fnGetPubOption('GMS','IsClientMatterOn')  = 'YES' , 1, 0)

		If @IsClientMatter_On = 1 Begin
			Set @ClientMatter_Divider = dbo.fnGetPubOption('GMS','ClientMatter_Divider') 
			If @ClientMatter_Divider = '' Set @ClientMatter_Divider = '.'

			Select @ClientCode = client from tblclient where clientid = @datato

			Select @ConflictIDs = @ConflictIDs + '|' + cast (gm.MatId as varchar) 
				From [tblGMMatter] [gm] With (NoLock) 
					Inner Join @t [t] ON [gm].[MatId] = [t].[Id]
					Inner Join [tblGMMatter] [e] With (NoLock) ON @ClientCode + @ClientMatter_Divider + [gm].[MatterNumber] = [e].CaseNumber
					--Inner Join [tblGMMatter] [e] With (NoLock) ON @DataTo + @ClientMatter_Divider + [gm].[MatterNumber] = [e].CaseNumber
		End
	End

	If @ConflictIDs <> '' Set @ConflictIDs += '|'

	
	----------------------------------------- Return Select --------------------------------
	-- Action Due
	If @IsAct_updt = 1 Begin
		Select Distinct
			-- Top 100
			tmp.CaseNumber, tmp.SubCase, tmp.MatterType, tmp.MatterTitle, tmp.MatterStatus, stat.ActiveSwitch
				, clt.Client, agt.Agent, tmp.ReferenceNumber
				, tmp.EffectiveOpenDate, tmp.TerminationEndDate
				, tmp.RespOffice 
				, tmp.KeyId
				, tmp.ActionType, tmp.BaseDate, respAtty.Attorney as Responsible
				, '' as InvoiceNumber, null as InvoiceDate, null as PayDate
				, '' As ErrorConflict
			From (
					Select gm.CaseNumber, gm.SubCase, gm.MatterType
							, gm.MatterTitle
							, gm.MatterStatus
							, gm.ClientID 
							, gm.AgentID, gm.ReferenceNumber							
							, gm.EffectiveOpenDate, gm.TerminationEndDate
							, IsNull(gm.RespOffice,'') As RespOffice
							, gm.MatId	
							, ad.ActId As KeyId
							, ad.ActionType
							, ad.ResponsibleID 
							, ad.BaseDate
					From tblGMMatter gm With (NoLock)							
							Inner Join tblGMActionDue [ad] With (NoLock) on gm.MatId = ad.MatId
							Inner Join @t [t] On ad.ActId = t.Id 
				) as tmp
				Inner Join tblGMMatterStatus stat on tmp.MatterStatus = stat.MatterStatus				
				Left Join tblAttorney respAtty With (NoLock) on tmp.ResponsibleID = respAtty.AttorneyId
				Left Join tblClient clt With (NoLock) on tmp.ClientID = clt.ClientID
				Left Join tblAgent agt With (NoLock) on tmp.AgentID = agt.AgentID				
		Order By tmp.CaseNumber, tmp.SubCase, tmp.ActionType, tmp.BaseDate 
			--Offset @OffSet Rows Fetch Next @PageSize Rows Only
	END	

	Else If @IsAttorney_updt = 1 Begin
		Select 
			-- Top 100
			tmp.CaseNumber, tmp.SubCase, tmp.MatterType, tmp.MatterTitle, tmp.MatterStatus, stat.ActiveSwitch
				, clt.Client, agt.Agent, tmp.ReferenceNumber
				, tmp.EffectiveOpenDate, tmp.TerminationEndDate
				, tmp.RespOffice 
				, tmp.KeyId
				, '' As ActionType, Null As BaseDate, '' As Responsible		
				, '' as InvoiceNumber, null as InvoiceDate, null as PayDate
				, Case 
						When CharIndex(Cast(tmp.MatId as varchar), @ConflictIDs) > 0 Then 'Attorney Conflict'
						Else '' 
  					End as ErrorConflict
			From (
					Select gm.CaseNumber, gm.SubCase, gm.MatterType
							, gm.MatterTitle
							, gm.MatterStatus
							, gm.ClientID 
							, gm.AgentID, gm.ReferenceNumber							
							, gm.EffectiveOpenDate, gm.TerminationEndDate
							, IsNull(gm.RespOffice,'') As RespOffice
							, gm.MatId	
							, matAtty.AttID As KeyId								
					From tblGMMatter gm With (NoLock)							
							Inner Join tblGMMatterAttorney [matAtty] With (NoLock) on gm.MatId = matAtty.MatId
							Inner Join tblAttorney atty With (NoLock) on matAtty.AttorneyID = atty.AttorneyID
							Inner Join @t [t] On [matAtty].AttID = t.Id 
				) as tmp
				Inner Join tblGMMatterStatus stat on tmp.MatterStatus = stat.MatterStatus
				Left Join tblClient clt With (NoLock) on tmp.ClientID = clt.ClientID
				Left Join tblAgent agt With (NoLock) on tmp.AgentID = agt.AgentID				
		Order By tmp.CaseNumber, tmp.SubCase
			--Offset @OffSet Rows Fetch Next @PageSize Rows Only
	END

	-- Cost
	Else If @IsCost_updt = 1 Begin
		Select Distinct
			-- Top 100
			tmp.CaseNumber, tmp.SubCase, tmp.MatterType, tmp.MatterTitle, tmp.MatterStatus, stat.ActiveSwitch
				, clt.Client, agt.Agent, tmp.ReferenceNumber							
				, tmp.EffectiveOpenDate, tmp.TerminationEndDate
				, tmp.RespOffice 
				, tmp.KeyId				
				, '' As ActionType, Null As BaseDate, '' As Responsible
				, tmp.InvoiceNumber, tmp.InvoiceDate,tmp.PayDate
				, '' As ErrorConflict
			From (
				Select gm.CaseNumber, gm.SubCase, gm.MatterType
						, gm.MatterTitle
						, gm.MatterStatus
						, gm.ClientID, gm.AgentID
						, gm.ReferenceNumber
						, gm.EffectiveOpenDate, gm.TerminationEndDate
						, IsNull(gm.RespOffice,'') As RespOffice
						, gm.MatId
						, cost.CostTrackId As KeyId
						, cost.InvoiceNumber
						, cost.InvoiceDate
						,cost.PayDate
				From tblGMMatter gm With (NoLock)						
						Inner Join [tblGMCostTracking] [cost] With (NoLock) on gm.MatId = cost.MatId
						Inner Join @t [t] On cost.CostTrackId = t.Id 
				) as tmp
				Inner Join tblGMMatterStatus stat on tmp.MatterStatus = stat.MatterStatus									
				Left Join tblClient clt With (NoLock) on tmp.ClientID = clt.ClientID
				Left Join tblAgent agt With (NoLock) on tmp.AgentID = agt.AgentID
		Order By tmp.CaseNumber, tmp.SubCase, tmp.InvoiceNumber, tmp.InvoiceDate 
			--Offset @OffSet Rows Fetch Next @PageSize Rows Only

	END
		
	-- GeneralMatter Level Update
	Else Begin
		Select 
			-- Top 100
			gm.CaseNumber, gm.SubCase, gm.MatterType, gm.MatterTitle, gm.MatterStatus, stat.ActiveSwitch
					, clt.Client, agt.[Agent], gm.ReferenceNumber
					, gm.EffectiveOpenDate, gm.TerminationEndDate
					, gm.RespOffice
					, gm.MatId As KeyId
					, '' as ActionType
					, Null as BaseDate
					, '' as Responsible
					, '' as InvoiceNumber, null as InvoiceDate, null as PayDate
					, Case 
							When CharIndex(Cast(gm.MatId as varchar), @ConflictIDs) > 0 Then 'Client Matter Conflict'
							Else '' 
  					  End as ErrorConflict

			From tblGMMatter gm With (NoLock)
					Inner Join @t t On t.Id = gm.MatId
					Inner Join tblGMMatterStatus stat on gm.MatterStatus = stat.MatterStatus									
					Left Join tblClient clt With (NoLock) on gm.ClientID = clt.ClientID
					Left Join tblAgent agt With (NoLock) on gm.AgentID = agt.AgentID
					
			Order By gm.CaseNumber
				--Offset @OffSet Rows Fetch Next @PageSize Rows Only
	END

	Select @RowCount = Count(*) From @t

	Set NoCount Off
	
End

GO
/* ty 20231218 end */

/* ronald 12/20/2023 */
ALTER   PROCEDURE [dbo].[procSharePointToAzureBlobProcess] (
  @DocLibrary varchar(255)
)
As 
Begin
    Declare @FileExtensionsToProcess varchar(255)
	Select @FileExtensionsToProcess = OptionValue From tblPubOptions WHERE OptionKey='General' AND OptionSubKey='SharePointToAzureBlobExtensions'
	
	Update lg Set lg.SyncToAzure=1  From tblSharePointToAzureBlobSyncLog lg Where DocLibrary=@DocLibrary and (SyncToAzure is null or  SyncToAzure=0) 
	And Exists(Select 1 From (select value From STRING_SPLIT( @FileExtensionsToProcess ,'|') where value > '') as ext Where FileName like '%' + Value)
	
	If @DocLibrary='Patent'
	Begin
		Update lg Set lg.RecordId=inv.InvId From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPatInvention inv on inv.CaseNumber=lg.RecordKey Where lg.SyncToAzure=1 and lg.Processed <> 1 and 
		lg.DocLibraryFolder='Invention'

		Update lg Set lg.RecordId=ca.AppId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibraryFolder='Application') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=t4.CaseNumber and ca.Country=t4.Country and ca.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibrary='Patent' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblPatActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibrary='Patent' and DocLibraryFolder='Cost') t1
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
		Update lg Set lg.RecordId=tmk.TmkId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibraryFolder='Trademark') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=t4.CaseNumber and tmk.Country=t4.Country and tmk.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblTmkActionDue act on act.CaseNumber=t4.CaseNumber and act.Country=t4.Country and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibrary='Trademark' and DocLibraryFolder='Cost') t1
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
		Update lg Set lg.RecordId=gm.MatId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as SubCase From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibraryFolder='General Matter') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMMatter gm on gm.CaseNumber=t4.CaseNumber and gm.SubCase=t4.Subcase
		
		Update lg Set lg.RecordId=act.ActId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as ActionType, [5] as BaseDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Action') t1
			Cross apply (Select Value as KeyColumn FROM STRING_SPLIT(replace(t1.RecordKey + case when t1.RecordKey not like '~' then '~' else '' end,'~','`'), '`')) t2
			) t3 Pivot(
					MAX(KeyColumn)
					FOR rn IN([1],[2],[3],[4],[5])  
				) as pvt
		) t4 On lg.LogId=t4.LogId
		Inner Join tblGMActionDue act on act.CaseNumber=t4.CaseNumber and act.SubCase=t4.Subcase
		and act.ActionType=t4.ActionType and act.BaseDate=t4.BaseDate

		Update lg Set lg.RecordId=cost.CostTrackId From tblSharePointToAzureBlobSyncLog lg
		Inner Join
			(Select LogId, [1] as CaseNumber,[2] as Country,[3] as SubCase,[4] as CostType, [5] as InvoiceNumber, [6] as InvoiceDate From 
			(Select LogId, KeyColumn,Row_Number() Over(Partition By LogId Order By (Select NULL)) as rn
			From (Select LogId, RecordKey From tblSharePointToAzureBlobSyncLog lg Where SyncToAzure=1 and Processed <> 1 and DocLibrary='General Matter' and DocLibraryFolder='Cost') t1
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
		Update lg Set lg.RecordId=dms.DMSId From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblDMSDisclosure dms on dms.DisclosureNumber=lg.RecordKey Where lg.SyncToAzure=1 and lg.Processed <> 1 and 
		lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
		Update lg Set lg.RecordId=pac.PacId From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblPacClearance pac on pac.CaseNumber=lg.RecordKey Where lg.SyncToAzure=1 and lg.Processed <> 1 and 
		lg.DocLibraryFolder='Patent Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
		Update lg Set lg.RecordId=tc.TmcId From tblSharePointToAzureBlobSyncLog lg
		Inner Join tblTmcClearance tc on tc.CaseNumber=lg.RecordKey Where lg.SyncToAzure=1 and lg.Processed <> 1 and 
		lg.DocLibraryFolder='Trademark Request'
	End

    Select LogId,DriveItemId,DocLibrary,DocLibraryFolder, RecordId,UpdateType,FileName,Processed From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary and 
        SyncToAzure=1 and Processed <> 1 and RecordID > 0  Order by RecordId

End
go

update tblPubOptions set OptionValue='|pdf|docx|doc|rtf|txt|' WHERE OptionKey='General' AND OptionSubKey='SharePointToAzureBlobExtensions'
go
/* ronald 12/20/2023 end */

/* ty 20231220 start */

/****** Object:  View [dbo].[vwWebSysDocResponsible]    Script Date: 12/19/2023 3:45:53 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   VIEW [dbo].[vwWebSysDocResponsible]
AS
	SELECT DocId,
	[Responsible] = STUFF((SELECT ( '; ' + 
							CASE WHEN ISNULL(resp.UserId, '') > '' THEN [usr].[FirstName] + ' ' + usr.[LastName] 
								 WHEN ISNULL(resp.GroupId, 0) > 0 THEN grp.[Name] ELSE '' END
						)
							FROM [tblDocResponsible] [resp] WITH (NOLOCK)
							LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
							LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
							WHERE [resp].DocId = doc.DocId
							ORDER BY [resp].RespId
							FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
	FROM tblDocResponsible doc WITH (NOLOCK)
	WHERE DocId > 0 
	GROUP BY DocId
GO


/****** Object:  View [dbo].[vwWebSysSPDocResponsible]    Script Date: 12/19/2023 3:45:53 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   VIEW [dbo].[vwWebSysSPDocResponsible]
AS
	SELECT SPFileId,
	[Responsible] = STUFF((SELECT ( '; ' + 
							CASE WHEN ISNULL(resp.UserId, '') > '' THEN [usr].[FirstName] + ' ' + usr.[LastName] 
								 WHEN ISNULL(resp.GroupId, 0) > 0 THEN grp.[Name] ELSE '' END
						)
							FROM [tblDocResponsible] [resp] WITH (NOLOCK)
							LEFT JOIN dbo.tblCPiUsers [usr] WITH (NOLOCK) ON resp.UserId = usr.Id
							LEFT JOIN dbo.tblCPiGroups [grp] WITH (NOLOCK) ON [resp].[GroupId] = [grp].[Id]
							WHERE [resp].SPFileId = doc.SPFileId
							ORDER BY [resp].RespId
							FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, '')
	FROM tblDocResponsible doc WITH (NOLOCK)
	WHERE SPFileId > 0
	GROUP BY SPFileId
GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationNewView]    Script Date: 12/18/2023 1:49:26 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[procSysDocumentVerificationNewView]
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
	Declare @IsOrphanage_On bit = 0
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
		If Charindex('|O|', @SystemTypes) > 0 Set @IsOrphanage_On = 1 Else Set @IsOrphanage_On = 0
	End
	
	Set NoCount ON	
	
	Create Table #tmpDV (RowID int IDENTITY, DocId int, [System] nvarchar(1), [DocName] nvarchar(255), [DocFileName] nvarchar(41), [ParentId] int, [CreatedBy] nvarchar(20), [UploadedDate] datetime2, [CaseNumber] nvarchar(25), [Country] nvarchar(5), [SubCase] nvarchar(8), [Responsible] nvarchar(max), [Source] nvarchar(15))
	
    Declare @EntityFilterType char(1)
	Declare @EntityFilter varchar(max)

	Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)
	Set @EntityFilter = cast(SESSION_CONTEXT(N'EntityFilter') as varchar(max))

	Declare @RespOfficePatFilter varchar(max)
	Set @RespOfficePatFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
	if (@RespOfficePatFilter='')
		Set @RespOfficePatFilter =  null

	Declare @RespOfficeTmkFilter varchar(max)
	Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
	if (@RespOfficeTmkFilter='')
		Set @RespOfficeTmkFilter =  null

	Declare @RespOfficeGmFilter varchar(max)
	Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
	if (@RespOfficeGmFilter='')
		Set @RespOfficeGmFilter =  null	  
			
	--ORPHANAGE
	SELECT  
		doc.DocId, 
		'O' AS [SystemType], 
		doc.DocName,
		fil.DocFileName, 
		0 AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,					
		'' AS CaseNumber, 
		'' AS Country, 
		'' AS SubCase, 					
		'' AS [Responsible],
		doc.[Source]
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	WHERE (doc.FolderId = 0 OR doc.FolderId IS NULL) AND @IsOrphanage_On <> 0			
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)

	UNION
	--PATENT
	SELECT  
		doc.DocId, 
		'P' AS [SystemType], 
		doc.DocName,
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,									
		ca.CaseNumber, 
		ca.Country, 
		ca.SubCase, 
		r.[Responsible],
		doc.[Source]
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	INNER JOIN tblDocFolder folder WITH (NOLOCK) ON doc.FolderId = folder.FolderId
	INNER JOIN (SELECT AppId, InvId, CaseNumber, Country, SubCase, AgentId, RespOffice FROM tblPatCountryApplication WITH (NOLOCK)) AS ca ON folder.DataKeyValue = ca.AppId and folder.DataKey = 'AppId' AND folder.ScreenCode = 'CA'	
	INNER JOIN (SELECT InvId, ClientId, Attorney1Id, Attorney2Id, Attorney3Id, Attorney4Id, Attorney5Id FROM tblPatInvention WITH (NOLOCK)) AS i ON ca.InvId = i.InvId
	LEFT JOIN tblDocResponsible rep WITH (NOLOCK) ON doc.DocId = rep.DocId
	LEFT JOIN [vwWebSysDocResponsible] r WITH (NOLOCK) ON doc.DocId = r.DocId
	WHERE doc.IsVerified = 0 AND @IsPatent_On <> 0		
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			
								
		AND (@Responsible Is Null 
				OR (@Responsible Like '%|' + rep.UserId + '|%') 
				OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))
				
		And (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
		And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
					or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
													or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
													or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		    or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId))))

	UNION
	--TRADEMARK
	SELECT  
		doc.DocId, 
		'T' AS [SystemType], 
		doc.DocName, 					
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,									
		tmk.CaseNumber, 
		tmk.Country, 
		tmk.SubCase, 
		r.[Responsible],
		doc.[Source]
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId			
	INNER JOIN tblDocFolder folder WITH (NOLOCK) ON doc.FolderId = folder.FolderId
	INNER JOIN (SELECT TmkId, CaseNumber, Country, SubCase, ClientId, AgentId, Attorney1Id, Attorney2Id, Attorney3Id, Attorney4Id, Attorney5Id, RespOffice FROM tblTmkTrademark WITH (NOLOCK)) AS tmk on folder.DataKeyValue = tmk.TmkId and folder.DataKey = 'TmkId' AND folder.ScreenCode = 'Tmk'
	LEFT JOIN tblDocResponsible rep WITH (NOLOCK) ON doc.DocId = rep.DocId
	LEFT JOIN [vwWebSysDocResponsible] r WITH (NOLOCK) ON doc.DocId = r.DocId
	WHERE doc.IsVerified = 0 AND @IsTrademark_On <> 0
	
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			
				
		AND (@Responsible Is Null 
				OR (@Responsible Like '%|' + rep.UserId + '|%') 
				OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))
								
		And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
		And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
					or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
													or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
													or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))))
		
	UNION
	--GENERAL MATTER
	SELECT  
		doc.DocId, 
		'G' AS [SystemType], 
		doc.DocName, 					
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,								
		g.CaseNumber, 
		'' AS Country, 
		g.SubCase, 
		r.[Responsible],
		doc.[Source]
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	INNER JOIN tblDocFolder folder WITH (NOLOCK) ON doc.FolderId = folder.FolderId
	INNER JOIN (SELECT MatId, RespOffice, CaseNumber, SubCase, ClientId, AgentId FROM tblGMMatter WITH (NOLOCK)) AS g ON folder.DataKeyValue = g.MatId and folder.DataKey = 'MatId' AND folder.ScreenCode = 'GM'	
	LEFT JOIN tblDocResponsible rep WITH (NOLOCK) ON doc.DocId = rep.DocId
	LEFT JOIN [vwWebSysDocResponsible] r WITH (NOLOCK) ON doc.DocId = r.DocId
	WHERE doc.IsVerified = 0 AND @IsGenMatter_On <> 0
				
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			
	
		AND (@Responsible Is Null 
				OR (@Responsible Like '%|' + rep.UserId + '|%') 
				OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

		And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
		And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
	
END
GO

/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationNewViewSP]    Script Date: 12/18/2023 1:49:26 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[procSysDocumentVerificationNewViewSP]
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
	Declare @IsOrphanage_On bit = 0
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
		If Charindex('|O|', @SystemTypes) > 0 Set @IsOrphanage_On = 1 Else Set @IsOrphanage_On = 0
	End
	
	Set NoCount ON	
	
	Create Table #tmpDV (RowID int IDENTITY, DocId int, [System] nvarchar(1), [DocName] nvarchar(255), [DocFileName] nvarchar(41), [ParentId] int, [CreatedBy] nvarchar(20), [UploadedDate] datetime2, [CaseNumber] nvarchar(25), [Country] nvarchar(5), [SubCase] nvarchar(8), [Responsible] nvarchar(max), [Source] nvarchar(15))
	
    Declare @EntityFilterType char(1)
	Declare @EntityFilter varchar(max)

	Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)
	Set @EntityFilter = cast(SESSION_CONTEXT(N'EntityFilter') as varchar(max))

	Declare @RespOfficePatFilter varchar(max)
	Set @RespOfficePatFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
	if (@RespOfficePatFilter='')
		Set @RespOfficePatFilter =  null

	Declare @RespOfficeTmkFilter varchar(max)
	Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
	if (@RespOfficeTmkFilter='')
		Set @RespOfficeTmkFilter =  null

	Declare @RespOfficeGmFilter varchar(max)
	Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
	if (@RespOfficeGmFilter='')
		Set @RespOfficeGmFilter =  null	  
			
	--ORPHANAGE
	SELECT  
		spf.DriveItemId, 
		'O' AS [SystemType], 
		spf.[FileName],
		spf.[DocLibrary],
		spf.[DocLibraryFolder],
		spf.ParentId,
		spf.CreatedBy,
		spf.DateCreated AS UploadedDate,					
		'' AS CaseNumber, 
		'' AS Country, 
		'' AS SubCase, 					
		'' AS [Responsible],
		spf.[Source]
	FROM tblSharePointFile spf WITH (NOLOCK)	
	WHERE spf.DocLibrary = 'Orphanage' AND @IsOrphanage_On <> 0			
		AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)

	UNION
	--PATENT
	SELECT  
		spf.DriveItemId, 
		'P' AS [SystemType], 		
		spf.[FileName],
		spf.[DocLibrary], 
		spf.[DocLibraryFolder],
		spf.ParentId,
		spf.CreatedBy,
		spf.DateCreated AS UploadedDate,									
		ca.CaseNumber, 
		ca.Country, 
		ca.SubCase, 
		r.[Responsible],
		spf.[Source]
	FROM tblSharePointFile spf WITH (NOLOCK)	
	INNER JOIN (SELECT AppId, InvId, CaseNumber, Country, SubCase, AgentId, RespOffice 
					FROM tblPatCountryApplication WITH (NOLOCK)) AS ca ON spf.ParentId = ca.AppId and spf.DocLibrary = 'Patent' and spf.DocLibraryFolder = 'Application'
	INNER JOIN (SELECT InvId, ClientId, Attorney1Id, Attorney2Id, Attorney3Id, Attorney4Id, Attorney5Id FROM tblPatInvention WITH (NOLOCK)) AS i ON ca.InvId = i.InvId
	LEFT JOIN tblDocResponsible rep WITH (NOLOCK) ON spf.SPFileId = rep.SPFileId
	LEFT JOIN [vwWebSysSPDocResponsible] r WITH (NOLOCK) ON spf.SPFileId = r.SPFileId
	WHERE spf.IsVerified = 0 AND @IsPatent_On <> 0	AND spf.DocLibrary = 'Patent' AND spf.DocLibraryFolder = 'Application'
	
		AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			
								
		AND (@Responsible Is Null 
				OR (@Responsible Like '%|' + rep.UserId + '|%') 
				OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))
				
		And (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
		And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
					or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
													or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
													or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		    or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId))))

	UNION
	--TRADEMARK
	SELECT  
		spf.DriveItemId, 
		'T' AS [SystemType], 		
		spf.[FileName],
		spf.[DocLibrary], 
		spf.[DocLibraryFolder],
		spf.ParentId,
		spf.CreatedBy,
		spf.DateCreated AS UploadedDate,								
		tmk.CaseNumber, 
		tmk.Country, 
		tmk.SubCase, 
		r.[Responsible],
		spf.[Source]
	FROM tblSharePointFile spf WITH (NOLOCK)	
	INNER JOIN (SELECT TmkId, CaseNumber, Country, SubCase, ClientId, AgentId, Attorney1Id, Attorney2Id, Attorney3Id, Attorney4Id, Attorney5Id, RespOffice 
					FROM tblTmkTrademark WITH (NOLOCK)) AS tmk on spf.ParentId = tmk.TmkId and spf.DocLibrary = 'Trademark' and spf.DocLibraryFolder = 'Trademark'
	LEFT JOIN tblDocResponsible rep WITH (NOLOCK) ON spf.SPFileId = rep.SPFileId
	LEFT JOIN [vwWebSysSPDocResponsible] r WITH (NOLOCK) ON spf.SPFileId = r.SPFileId
	WHERE spf.IsVerified = 0 AND @IsTrademark_On <> 0
	
		AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			
				
		AND (@Responsible Is Null 
				OR (@Responsible Like '%|' + rep.UserId + '|%') 
				OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))
								
		And (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
		And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
					or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
													or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
													or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))))
		
	UNION
	--GENERAL MATTER
	SELECT  
		spf.DriveItemId, 
		'T' AS [SystemType], 		
		spf.[FileName],
		spf.[DocLibrary], 
		spf.[DocLibraryFolder],
		spf.ParentId,
		spf.CreatedBy,
		spf.DateCreated AS UploadedDate,								
		g.CaseNumber, 
		'' AS Country, 
		g.SubCase, 
		r.[Responsible],
		spf.[Source]
	FROM tblSharePointFile spf WITH (NOLOCK)	
	INNER JOIN (SELECT MatId, RespOffice, CaseNumber, SubCase, ClientId, AgentId 
					FROM tblGMMatter WITH (NOLOCK)) AS g ON spf.ParentId = g.MatId and spf.DocLibrary = 'General Matter' and spf.DocLibraryFolder = 'General Matter'
	LEFT JOIN tblDocResponsible rep WITH (NOLOCK) ON spf.SPFileId = rep.SPFileId
	LEFT JOIN [vwWebSysSPDocResponsible] r WITH (NOLOCK) ON spf.SPFileId = r.SPFileId
	WHERE spf.IsVerified = 0 AND @IsGenMatter_On <> 0
				
		AND (@DocName Is Null Or @DocName Like '%|' + spf.[FileName] + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + spf.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or spf.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or spf.DateCreated <= @ToUploadedDate)			
	
		AND (@Responsible Is Null 
				OR (@Responsible Like '%|' + rep.UserId + '|%') 
				OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
				OR Exists(select 1 from tblCPiUserGroups as gs WITH (NOLOCK) where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
		AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

		And (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
		And (@EntityFilterType is null 
					or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				    or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
					or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
	
END
GO

UPDATE tblCPiWidgets
SET [Settings] = '{"ShowAMSServiceFee":true,"ShowAMSProjectionYears":true,"ShowClient":true,"ShowStatusCode":true}'
WHERE ViewName = '_AmsCount' AND RepositoryMethodName = 'ProjectedAnnuityCostIn2Years'
GO


/****** Object:  StoredProcedure [dbo].[procDataImport_TmkImage]    Script Date: 12/20/2023 11:45:25 AM ******/
DROP PROCEDURE [dbo].[procDataImport_TmkImage]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkImage]    Script Date: 12/20/2023 11:45:17 AM ******/
DROP TYPE [dbo].[TVP_DataImport_TmkImage]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_DataImport_TmkImage]    Script Date: 12/20/2023 11:45:17 AM ******/
CREATE TYPE [dbo].[TVP_DataImport_TmkImage] AS TABLE(
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NULL,
	[ImageName] [nvarchar](250) NULL,
	[Image] [varbinary](max) NOT NULL
)
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_TmkImage]    Script Date: 12/20/2023 11:45:25 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [dbo].[procDataImport_TmkImage] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_TmkImage readonly
) 
As 

If @Action=0
Begin
	Declare @Structure as TVP_DataImport_TmkImage 
	Select * From @Structure
End
GO

IF NOT EXISTS (SELECT 1 FROM tblCPiSystemRoles WHERE SystemId = 'PatClearance' AND RoleId = 'RemarksOnly')
BEGIN
	INSERT INTO tblCPiSystemRoles (SystemId, RoleId)
	VALUES ('PatClearance', 'RemarksOnly')
END
GO

IF NOT EXISTS (SELECT 1 FROM tblCPiSystemRoles WHERE SystemId = 'SearchRequest' AND RoleId = 'RemarksOnly')
BEGIN
	INSERT INTO tblCPiSystemRoles (SystemId, RoleId)
	VALUES ('SearchRequest', 'RemarksOnly')
END
GO
/* ty 20231220 end */

/* ronald 12/21/2023*/
ALTER VIEW [dbo].[vwQE_Tmk_Trademark]
AS
SELECT     ISNULL(tmk.TmkId, 0) AS TmkId, tmk.CaseNumber, tmk.OldCaseNumber, tmk.Country, ctry.CountryName, tmk.SubCase, 
                      ctry.CountryName + CASE IsNull(tmk.SubCase, '') WHEN '' THEN '' ELSE '/' + tmk.SubCase END AS CountrySubCase, tmk.CaseType, 
                      casetype.Description AS CaseTypeDescription, tmk.MarkType, marktype.Description AS MarkTypeDescription, tmk.TrademarkStatus, tmk.TrademarkStatusDate, 
                      tmk.TrademarkName, atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
					  atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
					  atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
					  atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
					  owner.Owner, owner.OwnerName, client.Client, client.ClientName, tmk.ClientRef, agent.Agent, agent.AgentName, tmk.AgentRef, 
                      tmk.IntentToUse, tmk.AllowanceDate, tmk.PriNumber, tmk.PriDate, tmk.AppNumber, tmk.FilDate, tmk.PubNumber, 
                      tmk.PubDate, tmk.RegNumber, tmk.RegDate, tmk.LastRenewalDate, tmk.NextRenewalDate, tmk.MatterNumber, tmk.Remarks, 
					  dbo.fnQEGetDetails('TmkOwner', tmk.TmkId, '; ') AS Owners,
					  dbo.fnQEGetDetails('TmkGoods', 
                      tmk.TmkId, '') AS ClassesGoods, dbo.fnQEGetDetails('TmkDesCtry', tmk.TmkId, '; ') AS DesignatedStates, dbo.fnQEGetDetails('TmkAssign', tmk.TmkId, '') 
                      AS Assignments, dbo.fnQEGetDetails('TmkKWord', tmk.TmkId, '; ') AS Keywords, dbo.fnQEGetDetails('TmkActionAct', tmk.TmkId, '') AS Actions, 
                      dbo.fnQEGetDetails('TmkImage', tmk.TmkId, '') AS Images, dbo.fnQEGetDetails('TmkCost', tmk.TmkId, '') AS CostInfo, dbo.fnQEGetDetails('TmkConflict', tmk.TmkId, '') 
                      AS Conflicts, tmk.ParentTmkId, tmk.CreatedBy, tmk.UpdatedBy, tmk.DateCreated, tmk.LastUpdate, stat.ActiveSwitch, tmk.RespOffice, CONVERT(nvarchar(50), 
                      DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday, dbo.fnQEGetDetails('TmkOutstandingAct', tmk.TmkId, CHAR(13) + CHAR(10)) AS OutstandingActions, dbo.fnQEGetDetails('TmkNextAct', tmk.TmkId, CHAR(13) + CHAR(10)) AS NextActions,
					  tmkLog.OldTrademarkStatus
FROM         dbo.tblTmkTrademarkStatus AS stat WITH (NOLOCK) INNER JOIN
                      dbo.tblTmkTrademark AS tmk WITH (NOLOCK) ON stat.TrademarkStatus = tmk.TrademarkStatus INNER JOIN
                      dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                      dbo.tblTmkCaseType AS casetype WITH (NoLock) ON tmk.CaseType = casetype.CaseType LEFT OUTER JOIN
					  dbo.tblAttorney AS atty5 WITH (NoLock) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
					  dbo.tblAttorney AS atty4 WITH (NoLock) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty3 WITH (NoLock) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty2 WITH (NoLock) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                      dbo.tblAttorney AS atty1 WITH (NoLock) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                      dbo.tblTmkMarkType AS marktype WITH (NoLock) ON tmk.MarkType = marktype.MarkType LEFT OUTER JOIN
                      dbo.tblClient AS client WITH (NoLock) ON tmk.ClientID = client.ClientID LEFT OUTER JOIN
					   (Select ot.TmkId, o.[Owner],o.OwnerName From tblOwner o
						Inner Join (Select * From 
						(Select TmkId, OwnerId,row_number() over(partition by TmkId order by OrderOfEntry) as rowno From tblTmkOwner) t Where rowno=1
					  ) ot on o.OwnerId=ot.OwnerId) as owner  ON tmk.TmkId = owner.TmkId
					  LEFT OUTER JOIN
                      dbo.tblAgent AS agent WITH (NoLock) ON tmk.AgentID = agent.AgentID
					  Left Join
				      (Select l.UpdatedBy, l.DateUpdated, statusLog.TmkId, statusLog.TrademarkStatus as OldTrademarkStatus from tblUpdateLog l Inner Join
							(Select SystemType,DataKey,DataKeyValue,max(UpdateLogId) as MaxUpdateLogId From tblUpdateLog Where DataKey='TmkId'
							Group By SystemType,DataKey,DataKeyValue) ulog on ulog.MaxUpdateLogId = l.UpdateLogId
							cross apply openjson(l.record)
							With(TmkId int '$.TmkId',
							TrademarkStatus varchar(20) '$.TrademarkStatus'
							) as statusLog
					Where l.DataKey='TmkId' and l.SystemType='T') AS tmkLog on tmkLog.TmkId=tmk.TmkId
GO

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='IsSharePointIntegrationByMetadataOn'))
  BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('General', 'IsSharePointIntegrationByMetadataOn', 'no', 'If SharePoint integration is on, match records by metadata instead of folder')
  END
  GO

/* ronald 12/21/2023 end */

/* ty 20231221 start */
IF NOT EXISTS (SELECT 1 FROM tblCPiSettings WHERE [Name] = 'TmpPatPDTStatisticGrantData')
BEGIN
	INSERT INTO tblCPiSettings ([Name], [Policy])
	VALUES ('TmpPatPDTStatisticGrantData', '*')
END
GO

IF NOT EXISTS (SELECT 1 FROM tblCPiSettings WHERE [Name] = 'TmpPatPDTStatisticFilingData')
BEGIN
	INSERT INTO tblCPiSettings ([Name], [Policy])
	VALUES ('TmpPatPDTStatisticFilingData', '*')
END
GO

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'DMSId'
          AND Object_ID = Object_ID(N'dbo.tblPacClearance'))
BEGIN
    ALTER TABLE tblPacClearance
	ADD [DMSId] [int] NULL

	ALTER TABLE tblDMSDisclosure
	ADD [PacId] [int] NULL
END
GO

/****** Object:  StoredProcedure [dbo].[procTmkCopyTrademark]    Script Date: 12/27/2023 12:57:57 PM ******/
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
GO
/* ty 20231221 end - it's beginning to look a lot like christmas - HAPPY NEW YEAR*/

/* ronald 12/28/2023*/
update tblCPiMenuItems set title='eSignature Anchor Tag' where title='eSignature Anchor Tab'
  go

  update tblCPiMenuPages set name='eSignature Anchor Tag' where name='eSignature Anchor Tab'
  go
  /* ronald 12/28/2023 end*/

  /* ty 20231228 start */  
--INSERT MISSING CURRENCYTYPE
IF (NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'ExRateUpdatedBy' AND Object_ID = Object_ID(N'dbo.tblCurrencyType')))
BEGIN
	EXEC('INSERT INTO tblCurrencyType (CurrencyType, [Description], [Symbol], AllowanceRate, ExchangeRate, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT cpi.CurrencyType, cpi.[Description], cpi.[Symbol], cpi.AllowanceRate, cpi.ExchangeRate, cpi.CreatedBy, cpi.UpdatedBy, cpi.DateCreated, cpi.LastUpdate
	FROM tblCurrencyType cur
	RIGHT JOIN [WEBUPDATE].[R10Test].dbo.tblCurrencyType cpi ON cur.CurrencyType = cpi.CurrencyType
	WHERE cur.CurrencyType IS NULL')
END
ELSE IF (EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'ExRateUpdatedBy' AND Object_ID = Object_ID(N'dbo.tblCurrencyType')))
BEGIN
	EXEC('INSERT INTO tblCurrencyType (CurrencyType, [Description], [Symbol], AllowanceRate, ExchangeRate, ExRateUpdatedBy, ExRateLastUpdate, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	SELECT cpi.CurrencyType, cpi.[Description], cpi.[Symbol], cpi.AllowanceRate, cpi.ExchangeRate, cpi.ExRateUpdatedBy, cpi.ExRateLastUpdate, cpi.CreatedBy, cpi.UpdatedBy, cpi.DateCreated, cpi.LastUpdate
	FROM tblCurrencyType cur
	RIGHT JOIN [WEBUPDATE].[R10Test].dbo.tblCurrencyType cpi ON cur.CurrencyType = cpi.CurrencyType
	WHERE cur.CurrencyType IS NULL')
END
GO

IF EXISTS(SELECT 1 FROM sysobjects WHERE  id = object_id(N'[dbo].[procPatCostEstimatorUpdate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
BEGIN

    --VERSION 1.0 - NO annuity cost, NO Stage/CostType
	IF (NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Stage' AND Object_ID = Object_ID(N'dbo.tblPatCECountryCost')))
		AND (NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'tblPatCEAnnuityCost'))
	BEGIN		
		EXEC('
ALTER       PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	
	--VERSION 1.0 - NO annuity cost, NO Stage/CostType

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp
	

	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)
		
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp		
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END
	   	

	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END
		')
			   		 
	END
	--VERSION 1.1 - NO annuity cost, HAS Stage/CostType
	ELSE IF (EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Stage' AND Object_ID = Object_ID(N'dbo.tblPatCECountryCost')))
		AND (NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'tblPatCEAnnuityCost'))
	BEGIN
		EXEC('
ALTER       PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	
	--VERSION 1.1 - NO annuity cost, HAS Stage/CostType

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp		

	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblPatCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblPatCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END


	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END	
		')

	END

	--VERSION 2.0 - HAS annuity cost, HAS Stage/CostType
	ELSE IF (EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'Stage' AND Object_ID = Object_ID(N'dbo.tblPatCECountryCost')))
		AND (EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'tblPatCEAnnuityCost'))
	BEGIN

		IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'CurrencyType' AND Object_ID = Object_ID(N'dbo.tblPatCEAnnuitySetup'))
		BEGIN
			ALTER TABLE tblPatCEAnnuitySetup
			ADD [CurrencyType] [nvarchar](3) NOT NULL

			ALTER TABLE [dbo].[tblPatCEAnnuitySetup]  WITH CHECK ADD  CONSTRAINT [FK_tblPatCEAnnuitySetup_tblCurrencyType] FOREIGN KEY([CurrencyType])
			REFERENCES [dbo].[tblCurrencyType] ([CurrencyType])

			ALTER TABLE [dbo].[tblPatCEAnnuitySetup] CHECK CONSTRAINT [FK_tblPatCEAnnuitySetup_tblCurrencyType]
		END

		IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'EntityStatus' AND Object_ID = Object_ID(N'dbo.tblPatCEAnnuitySetup'))
		BEGIN
			ALTER TABLE tblPatCEAnnuitySetup
			ADD [EntityStatus] [nvarchar](8) NOT NULL	
			CONSTRAINT [DF_tblPatCEAnnuitySetup_EntityStatu]  DEFAULT ('') WITH VALUES

			/****** Object:  Index [IX_tblPatCEAnnuitySetup]    Script Date: 12/22/2023 1:20:07 PM ******/
			ALTER TABLE [dbo].[tblPatCEAnnuitySetup] DROP CONSTRAINT [IX_tblPatCEAnnuitySetup]

			SET ANSI_PADDING ON

			/****** Object:  Index [IX_tblPatCEAnnuitySetup]    Script Date: 12/22/2023 1:20:08 PM ******/
			ALTER TABLE [dbo].[tblPatCEAnnuitySetup] ADD  CONSTRAINT [IX_tblPatCEAnnuitySetup] UNIQUE NONCLUSTERED 
			(
				[Country] ASC,
				[CaseType] ASC,
				[EntityStatus] ASC
			)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

		END
		
		EXEC('
ALTER       PROCEDURE [dbo].[procPatCostEstimatorUpdate]
AS
BEGIN	
	--VERSION 2.0 - HAS annuity cost, HAS Stage/CostType

	DECLARE @DateStamp DateTime, @CurrentUser varchar(20), @LastRunDate DateTime
	SELECT @DateStamp = dbo.fnGetDate(GetDate(), 0), @CurrentUser = ''Hosted CE Update''
	SELECT TOP 1 @LastRunDate = RunDate FROM tblPatCostEstimatorUpdate ORDER BY RunDate DESC
	SET @LastRunDate = ISNULL(@LastRunDate, ''1753/1/1'')

	--COUNTRY SETUP/COSTS
	CREATE TABLE #tempMain (RowID int IDENTITY, CECountryId int, Country nvarchar(5), CaseType nvarchar(3), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempMain (CECountryId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CECountryId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp

	--ANNUITY SETUP/COSTS
	CREATE TABLE #tempAnnMain (RowID int IDENTITY, CEAnnuityId int, Country nvarchar(5), CaseType nvarchar(max), EntityStatus nvarchar(8), FeesEffDate datetime2)
	
	INSERT INTO #tempAnnMain (CEAnnuityId, Country, CaseType, EntityStatus, FeesEffDate)
	SELECT CEAnnuityId, Country, CaseType, EntityStatus, FeesEffDate 
	FROM [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup
	--WHERE FeesEffDate BETWEEN @LastRunDate AND @DateStamp


	--CLEAN UP --START--
	--delete existing cpi child-costs if not in used and not in law db
	DELETE child
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--set existing cpi child-costs to inactive if in used and not in law db
	UPDATE child
	SET child.CActiveSwitch = 0
	FROM tblPatCECountryCostChild child
	INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]
	LEFT JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId AND child.[CDescription] = law.[CDescription]
	WHERE law.CCId IS NULL AND child.CCPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE child.CCId = q.CCId AND child.CostId = q.CostId)

	--delete existing cpi costs if not in used and not in law db
	DELETE cost
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCECountryCost cost
	INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId AND cost.[Description] = law.[Description]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 AND EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)
		

	----delete existing cpi annuity costs if not in used and not in law db
	--DELETE cost
	--FROM tblPatCEAnnuityCost cost
	--INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
	--INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	--LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId AND cost.CostType = law.CostType
	--WHERE law.CostId IS NULL AND cost.CPICost = 1 AND NOT EXISTS (SELECT 1 FROM tblPatCEQuestionCountry q WHERE cost.CostId = q.CostId)

	--set existing cpi annuity costs to inactive if in used and not in law db
	UPDATE cost
	SET cost.ActiveSwitch = 0
	FROM tblPatCEAnnuityCost cost
	INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
	INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
	LEFT JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId AND cost.[CostType] = law.[CostType]
	WHERE law.CostId IS NULL AND cost.CPICost = 1 
	--CLEAN UP --END--			


	--SELECT * FROM #tempMain
	IF EXISTS(SELECT 1 FROM #tempMain)
	BEGIN
		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCECountrySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId

		--add new setups
		INSERT INTO tblPatCECountrySetup(Country, CaseType, EntityStatus, CurrencyType, IsDefault, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, 0, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup law
		INNER JOIN #tempMain main ON law.CECountryId = main.CECountryId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountrySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)

		--AUX Stage and CostType
		--Stage
		INSERT INTO tblPatCEStage (Stage, [Description], StageOrder, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		SELECT law.Stage, law.[Description], law.StageOrder, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCEStage law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEStage st WHERE st.Stage = law.Stage)

		--CostType
		INSERT INTO tblPatCostType (CostType, [Description], DefaultCost, CreatedBy, UpdatedBy, DateCreated, LastUpdate, UseInCE)
		SELECT law.CostType, law.[Description], law.DefaultCost, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.UseInCE
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCostType law
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCostType st WHERE st.CostType = law.CostType) AND law.UseInCE = 1
		
		
		-------COSTS--------
		--update existing costs
		UPDATE cost
		SET cost.[Description] = law.[Description], cost.[DataType] = law.[DataType], cost.[DefaultValue] = law.[DefaultValue], 
		cost.[Cost] = law.[Cost], cost.[AltCost] = law.[AltCost], cost.[MultCost] = law.[MultCost], cost.[Opts] = law.[Opts], 
		cost.[OrderOfEntry] = law.[OrderOfEntry], 
		--cost.[ActiveSwitch] = law.[ActiveSwitch], 		
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp,
		cost.Stage = law.Stage, cost.CostType = law.CostType
		FROM tblPatCECountryCost cost
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law ON lawsetup.CECountryId = law.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE cost.CPICost = 1 AND cost.[Description] = law.[Description]
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCECountryCost([CECountryId], [Description], [DataType], [DefaultValue], 
		[Cost], [AltCost], MultCost, [Opts], 
		[OrderOfEntry], [CPICost], [ActiveSwitch], 
		CreatedBy, DateCreated, UpdatedBy, LastUpdate,
		Stage, CostType)
		SELECT setup.[CECountryId], law.[Description], law.[DataType], law.[DefaultValue], 
		law.[Cost], law.[AltCost], law.MultCost, law.[Opts], 
		law.[OrderOfEntry], 1, law.[ActiveSwitch], 
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp,
		law.Stage, law.CostType
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost law 
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON law.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCost cost WHERE cost.CECountryId = setup.CECountryId AND cost.[Description] = law.[Description])
		

		--------CHILD-COSTS--------
		--update existing child costs
		UPDATE child
		SET child.[CDescription] = law.[CDescription], child.[CDataType] = law.[CDataType], 
		child.[CDefaultValue] = law.[CDefaultValue], child.[CAltValue] = law.[CAltValue], 
		child.[CCost] = law.[CCost], child.[CAltCost] = law.[CAltCost], child.[CMultCost] = law.[CMultCost], 
		child.[COpts] = law.[COpts], child.[CAltOpts] = law.[CAltOpts], 
		child.[COrderOfEntry] = law.[COrderOfEntry], 
		--child.[CActiveSwitch] = law.[CActiveSwitch], 		
		child.[UpdatedBy] = @CurrentUser, child.[LastUpdate] = @DateStamp
		FROM tblPatCECountryCostChild child
		INNER JOIN tblPatCECountryCost cost ON child.CostId = cost.CostId
		INNER JOIN tblPatCECountrySetup setup ON cost.CECountryId = setup.CECountryId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus		
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON lawsetup.CECountryId = lawcost.CECountryId AND cost.[Description] = lawcost.[Description]	
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law ON lawcost.CostId = law.CostId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		WHERE child.CCPICost = 1 AND child.CDescription = law.CDescription
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp
		
		--add new child costs
		INSERT INTO tblPatCECountryCostChild([CostId], [CDescription], [CDataType], [CDefaultValue], [CAltValue],
		[CCost], [CAltCost], [CMultCost], [COpts], [CAltOpts], 
		[COrderOfEntry], [CCPICost], [CActiveSwitch], [CurrencyType],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT Distinct cost.[CostId], law.[CDescription], law.[CDataType], law.[CDefaultValue], law.[CAltValue],
		law.[CCost], law.[CAltCost], law.[CMultCost], law.[COpts], law.[CAltOpts],
		law.[COrderOfEntry], 1, law.[CActiveSwitch], law.[CurrencyType],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCECountryCostChild law
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountryCost lawcost ON law.CostId = lawcost.CostId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCECountrySetup lawsetup ON lawcost.CECountryId = lawsetup.CECountryId
		INNER JOIN #tempMain main ON lawsetup.CECountryId = main.CECountryId
		INNER JOIN tblPatCECountrySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		INNER JOIN tblPatCECountryCost cost ON setup.CECountryId = cost.CECountryId AND cost.[Description] = lawcost.[Description]
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )	
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCECountryCostChild child WHERE child.CostId = cost.CostId AND child.[CDescription] = law.[CDescription] and child.[CCost]=law.[CCost] and child.CAltCost=law.[CAltCost] )		   		 
		
	END


	--SELECT * FROM #tempAnnMain
	IF EXISTS(SELECT 1 FROM #tempAnnMain)
	BEGIN

		--INSERT MISSING COUNTRIES
		INSERT INTO tblPatCountry (CPICode, Country, CountryName, CountryPaidThruCPi, Latitude, Longitude, LabelTaxSched, CreatedBy, UpdatedBy, DateCreated, LastUpdate, CurrencyType)
		SELECT DISTINCT main.Country, main.Country, main.Country, 0, null, null, null, @CurrentUser, @CurrentUser, @DateStamp, @DateStamp, law.CurrencyType
		FROM #tempAnnMain main	
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup law ON main.CEAnnuityId = law.CEAnnuityId
		WHERE main.Country NOT IN (select Country from tblPatCountry)


		--SETUPS
		--update existing setups
		UPDATE setup
		SET setup.[FeesEffDate] = law.FeesEffDate
		FROM tblPatCEAnnuitySetup setup
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup law ON setup.Country = law.Country AND setup.CaseType = law.CaseType AND setup.EntityStatus = law.EntityStatus
		INNER JOIN #tempAnnMain main ON law.CEAnnuityId = main.CEAnnuityId

		--add new setups
		INSERT INTO tblPatCEAnnuitySetup(Country, CaseType, EntityStatus, CurrencyType, FeesEffDate, CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT law.Country, law.CaseType, law.EntityStatus, law.CurrencyType, law.FeesEffDate,
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup law
		INNER JOIN #tempAnnMain main ON law.CEAnnuityId = main.CEAnnuityId
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEAnnuitySetup setup WHERE setup.Country = law.Country AND setup.CaseType =law.CaseType AND setup.EntityStatus = law.EntityStatus)


		--update existing costs
		UPDATE cost
		SET cost.[CostType] = law.[CostType], 
		cost.[Y1] = law.[Y1], cost.[Y2] = law.[Y2], cost.[Y3] = law.[Y3], cost.[Y4] = law.[Y4], cost.[Y5] = law.[Y5],
		cost.[Y6] = law.[Y6], cost.[Y7] = law.[Y7], cost.[Y8] = law.[Y8], cost.[Y9] = law.[Y9], cost.[Y10] = law.[Y10],
		cost.[Y11] = law.[Y11], cost.[Y12] = law.[Y12], cost.[Y13] = law.[Y13], cost.[Y14] = law.[Y14], cost.[Y15] = law.[Y15],
		cost.[Y16] = law.[Y16], cost.[Y17] = law.[Y17], cost.[Y18] = law.[Y18], cost.[Y19] = law.[Y19], cost.[Y20] = law.[Y20],
		cost.[UpdatedBy] = @CurrentUser, cost.[LastUpdate] = @DateStamp
		FROM tblPatCEAnnuityCost cost
		INNER JOIN tblPatCEAnnuitySetup setup ON cost.CEAnnuityId = setup.CEAnnuityId
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup lawsetup ON setup.Country = lawsetup.Country AND setup.CaseType = lawsetup.CaseType AND setup.EntityStatus = lawsetup.EntityStatus
		INNER JOIN  [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuityCost law ON lawsetup.CEAnnuityId = law.CEAnnuityId
		INNER JOIN #tempAnnMain main ON lawsetup.CEAnnuityId = main.CEAnnuityId
		WHERE cost.CPICost = 1 AND cost.CostType = law.CostType
		--AND law.LastUpdate BETWEEN @LastRunDate AND @DateStamp

		--add new costs
		INSERT INTO tblPatCEAnnuityCost([CEAnnuityId], [CostType], [CPICost], [ActiveSwitch], 
		[Y1], [Y2], [Y3], [Y4], [Y5],
		[Y6], [Y7], [Y8], [Y9], [Y10],
		[Y11], [Y12], [Y13], [Y14], [Y15],
		[Y16], [Y17], [Y18], [Y19], [Y20],
		CreatedBy, DateCreated, UpdatedBy, LastUpdate)
		SELECT setup.[CEAnnuityId], law.[CostType], 1, law.[ActiveSwitch], 
		law.[Y1], law.[Y2], law.[Y3], law.[Y4], law.[Y5],
		law.[Y6], law.[Y7], law.[Y8], law.[Y9], law.[Y10],
		law.[Y11], law.[Y12], law.[Y13], law.[Y14], law.[Y15],
		law.[Y16], law.[Y17], law.[Y18], law.[Y19], law.[Y20],
		@CurrentUser, @DateStamp, @CurrentUser, @DateStamp
		FROM [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuityCost law 
		INNER JOIN [WEBUPDATE].[R10Test].dbo.tblPatCEAnnuitySetup lawsetup ON law.CEAnnuityId = lawsetup.CEAnnuityId
		INNER JOIN #tempAnnMain main ON lawsetup.CEAnnuityId = main.CEAnnuityId
		INNER JOIN tblPatCEAnnuitySetup setup ON lawsetup.Country = setup.Country AND lawsetup.CaseType = setup.CaseType AND lawsetup.EntityStatus = setup.EntityStatus
		WHERE NOT EXISTS (SELECT 1 FROM tblPatCEAnnuityCost cost WHERE cost.CEAnnuityId = setup.CEAnnuityId AND cost.[CostType] = law.[CostType])
		--WHERE law.LastUpdate BETWEEN @LastRunDate AND @DateStamp 
		--AND NOT EXISTS (SELECT 1 FROM tblPatCEAnnuityCost cost WHERE cost.CEAnnuityId = setup.CEAnnuityId AND cost.[CostType] = law.[CostType])
	END


	IF EXISTS(SELECT 1 FROM #tempMain) OR EXISTS(SELECT 1 FROM #tempAnnMain)
	BEGIN
		--log update
		INSERT INTO tblPatCostEstimatorUpdate (RunDate, [UpdatedBy])
		VALUES (@DateStamp, @CurrentUser)
	END

END
		')

	END

	EXEC [procPatCostEstimatorUpdate]
END
GO


--20231228
IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'ExRateUpdatedBy'
          AND Object_ID = Object_ID(N'dbo.tblCurrencyType'))
BEGIN    
	EXEC('
UPDATE tblCurrencyType SET ExchangeRate = 0.2723, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AED'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01414, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AFN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0106, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ALL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002462, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5495, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ANG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001176, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AOA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ARS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6845, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AUD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5435, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AWG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5865, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4902, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.009091, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BDT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5678, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.6518, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BHD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003492, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BIF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7593, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1429, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BOB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2068, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BRL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01202, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BTN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0742, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BWP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3023, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BYN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4918, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7577, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1976, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CHF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 41.462, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1407, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CNY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002618, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''COP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001927, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CRC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CUP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CVE'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04491, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CZK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005601, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DJF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.149, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DKK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0172, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00745, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ECS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.07097, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03231, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EGP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01765, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ETB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1105, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4502, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FJD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2805, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FKP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2767, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3683, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GEL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.083, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GHS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2805, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GIP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0147, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000115, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GNF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1277, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GTQ'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.004752, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0404, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HNL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1419, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HRK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00755, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HTG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002901, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HUF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00006482, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IDR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2761, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ILS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01202, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''INR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000763, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IQD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IRR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.007391, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ISK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00643, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.4085, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JOD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.007107, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JPY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.006349, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01122, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KGS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000244, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KHR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002245, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KMF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00002874, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KPW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0007763, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KRW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 3.2557, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1976, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002195, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KZT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000486, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LAK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000066, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003087, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05389, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LSL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2094, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1013, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0576, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MDL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002174, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MGA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.018, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00047, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MMK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000289, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MNT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1241, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02516, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MRU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0227, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06452, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MVR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00059, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MWK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05914, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MXN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2169, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MYR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01552, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05455, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001114, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NIO'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09888, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NOK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00751, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NPR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6352, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.5968, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''OMR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.9998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PAB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2693, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PEN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2598, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PGK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01805, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00357, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2563, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PLN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0001373, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PYG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2746, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''QAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2231, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RON'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00947, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01114, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RUB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000789, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RWF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2667, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.112, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06808, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SCR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SDG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1006, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7593, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SGD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2754, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000438, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SLL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001739, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SOS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02688, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04442, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''STN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1142, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SVC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00008, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SYP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05389, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SZL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02926, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''THB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0913, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TJS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2857, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TMT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3255, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4101, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.034, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TRY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1465, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TTD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03255, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003964, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02628, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UAH'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002639, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UGX'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02561, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UYU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00008101, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02791, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004121, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00829, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VUV'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.363, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''WST'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001598, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XAF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3676, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XCD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001685, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XOF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00925, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XPF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003992, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''YER'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05389, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0389, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZMW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
')
END
GO

SELECT DISTINCT d.Country, d.CaseType_ INTO #tmpDelete
FROM (SELECT a.Country, value as CaseType_
	FROM tblPatCEAnnuitySetup a
	CROSS APPLY STRING_SPLIT(a.CaseType, '|')
	WHERE CaseType LIKE '%|%' AND value IS NOT NULL AND value <> '' AND a.CreatedBy = 'Hosted CE Update') AS d
LEFT JOIN tblPatCountryLaw l ON d.Country = l.Country AND d.CaseType_ = l.CaseType
WHERE l.CountryLawID IS NULL

DECLARE @Country nvarchar(2)
DECLARE @CaseType nvarchar(3)
DECLARE @tmpCaseType nvarchar(20)
DECLARE @newCaseType nvarchar(20)
DECLARE @ceAnnuityId int

DECLARE csr CURSOR FOR 
SELECT Country, CaseType_ FROM #tmpDelete
OPEN csr  
FETCH NEXT FROM csr INTO @Country, @CaseType

WHILE @@FETCH_STATUS = 0  
BEGIN  
		SELECT @ceAnnuityId = CEAnnuityId, @tmpCaseType = CaseType FROM tblPatCEAnnuitySetup WHERE Country = @Country AND CaseType LIKE '%|' + @CaseType + '|%'		

		IF (ISNULL(@tmpCaseType, '') > '') 
		BEGIN
			SET @newCaseType = REPLACE(@tmpCaseType, '|' + @CaseType, '')
						
			IF (ISNULL(@newCaseType, '') > '' AND LEN(@newCaseType) > 1 AND NOT EXISTS(SELECT 1 FROM tblPatCEAnnuitySetup WHERE Country = @Country AND CaseType = @newCaseType))
			BEGIN
				UPDATE tblPatCEAnnuitySetup
				SET CaseType = @newCaseType
				WHERE CEAnnuityId = @ceAnnuityId
			END
			ELSE IF (ISNULL(@newCaseType, '') = '' OR LEN(@newCaseType) <= 1)
			BEGIN
				DELETE FROM tblPatCEAnnuitySetup
				WHERE CEAnnuityId = @ceAnnuityId
			END
		END

		FETCH NEXT FROM csr INTO @Country, @CaseType
END 
CLOSE csr  
DEALLOCATE csr

DROP TABLE #tmpDelete
GO

/****** Object:  StoredProcedure [dbo].[procDataImport_Trademark]    Script Date: 1/2/2024 10:01:39 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER PROCEDURE [dbo].[procDataImport_Trademark] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_Trademark readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_Trademark 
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
   Declare @TmkRowCount int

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
	   Update tmp  Set tmp.MarkType=null From #tmpDataImportList tmp Where tmp.MarkType=''

	   /* Validation  */

	   If Exists(Select 1 From tblCPiSystems Where SystemType='T' and IsRespOfficeOn=1) 
	   Begin
	       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
           Select @ImportId,2, 'Resp Office is not on file',RowNo+1 From #tmpDataImportList
          Where RespOffice is null or  RespOffice 
		   Not In(
		   Select RespOffice From tblCPiUserSystemRoles Where  SystemId='Trademark' And RoleId='Modify' and UserId In(SELECT Top 1 [Id]  FROM tblCPiUsers where UserType not in(3,99)  and username like @CreatedBy + '%')
		   Union Select RespOffice From tblCPiRespOffices Where Exists(SELECT 1  FROM tblCPiUsers where UserType in(3,99) and username like @CreatedBy + '%')
		   )
	   End

	   --A. Data imported is up to action level (can be mixed with trademark level only)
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
			Where ActionIndicator is not null and ActionIndicator <> '' and not Exists(Select 1 From tblTmkIndicator where Indicator=ActionIndicator)

	   --B. Trademark Level
	   --1. validate country, casetype, and trademarkstatus
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Country is not on file: %s',list.Country),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCountry ctry Where ctry.Country=list.Country)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Priority Country is not on file: %s',list.PriorityCountry),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCountry ctry Where ctry.Country=list.PriorityCountry)
	   and list.PriorityCountry is not null and list.PriorityCountry <> ''

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCaseType cType Where cType.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Country and Case Type is not valid: %s, %s',list.Country, list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkCountryLaw cLaw Where cLaw.Country=list.Country and cLaw.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Trademark Status is not on file: %s',list.TrademarkStatus),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkTrademarkStatus st Where st.TrademarkStatus=list.TrademarkStatus)

	   
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, FormatMessage('Mark Type is not on file: %s',list.MarkType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblTmkMarkType st Where st.MarkType=list.MarkType) And list.MarkType is not null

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
			   Select @ImportId,2, 'Attorney 1, 2, 3, 4, or 5 must be specified',list.RowNo+1 From #tmpDataImportList list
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
			AssignmentFrom nvarchar(50)  Null,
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
	   
	    Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Assignment Date is not valid: %s',AsgmtDate), listRowNo+1 From 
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
		Where AsgmtDate is not null and AsgmtDate <> '' and isdate(AsgmtDate)=0

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select Distinct @ImportId,2, 
			FormatMessage('Duplicate Assignment entry on (%s, %s, %s): %s',
			list.CaseNumber,list.Country,list.SubCase_,Assignment),listRowNo+1 
			From
				(Select CaseNumber,Country,SubCase_,AssignmentHistory, RowNo as listRowNo,  
					Row_Number() Over (Partition By CaseNumber,Country,SubCase_,AssignmentHistory Order By RowNo) as RowNum 
					From  #tmpDataImportList Where AssignmentHistory is not null) list
				Cross apply (Select Value as Assignment FROM STRING_SPLIT(list.AssignmentHistory, '`')) list2
			Where list.RowNum=1  
			Group By CaseNumber,Country,SubCase_,Assignment,listRowNo
			Having count(*) > 1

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

	    --D. Validate classes/goods
		Declare  @Goods Table(
			CaseNumber nvarchar(25) Not Null,
			Country varchar(5) Not Null,
			SubCase nvarchar(8) Not Null,
			Class varchar(3)  Null,
			ClassType varchar(40)  Null,
			FirstUseDate datetime2(7)  Null,
			FirstUseInCommerceDate datetime2(7)  Null,
			Goods nvarchar(max),
			ClassId int,
			RowNo int
		)

        Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Goods Class and ClassType have a max length limit of 3 and 40 respectively: %s~%s',Class,ClassType), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, Class,ClassType,Goods From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS Class,[2] AS ClassType,[3] AS Goods From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.ClassGoods,ClassesFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.ClassGoods Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,Classes, RowNo as listRowNo,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Classes Order By RowNo) as RowNum From  #tmpDataImportList Where Classes is not null) list
			Cross apply (Select Value as ClassGoods FROM STRING_SPLIT(list.Classes, '`')) list2
			Cross apply (Select Value as ClassesFldValue FROM STRING_SPLIT(ClassGoods, '~')) list3
			Where list.RowNum=1 
		) Cls Pivot(
			MAX(ClassesFldValue)
			FOR rn IN([1],[2],[3],[4],[5])  
		) as pvt) src) as list 
		Where len(trim(Class)) > 3 or len(trim(ClassType)) > 40 

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('First Use Date or First Use In Commerce Date is not valid: %s~%s',FirstUseDate,FirstUseInCommerceDate), listRowNo+1 From 
        (Select CaseNumber,Country,SubCase, listRowNo, Class,ClassType,Goods,FirstUseDate,FirstUseInCommerceDate From 
		(Select CaseNumber,Country,SubCase, listRowNo, [1] AS Class,[2] AS ClassType,[3] AS Goods,[4] as FirstUseDate, [5] as FirstUseInCommerceDate From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.ClassGoods,ClassesFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.ClassGoods Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,Classes, RowNo as listRowNo,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Classes Order By RowNo) as RowNum From  #tmpDataImportList Where Classes is not null) list
			Cross apply (Select Value as ClassGoods FROM STRING_SPLIT(list.Classes, '`')) list2
			Cross apply (Select Value as ClassesFldValue FROM STRING_SPLIT(ClassGoods, '~')) list3
			Where list.RowNum=1 
		) Cls Pivot(
			MAX(ClassesFldValue)
			FOR rn IN([1],[2],[3],[4],[5])  
		) as pvt) src) as list 
		Where (FirstUseDate is not null and FirstUseDate <> '' and isdate(FirstUseDate)=0) or 
		      (FirstUseInCommerceDate is not null and FirstUseInCommerceDate <> '' and isdate(FirstUseInCommerceDate)=0)

	    If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			  RaisError('Validation issues: 3',12,1)
			 Return
	    End		     

        Insert Into @Goods(CaseNumber,Country,SubCase,RowNo, Class,ClassType,Goods,FirstUseDate,FirstUseInCommerceDate)		   
		Select CaseNumber,Country,SubCase, listRowNo,trim(Class),Case when isnull(ClassType,'')='' then 'Int.' else ClassType end,Goods,Case when FirstUseDate = '' then null else FirstUseDate end,
		       Case when FirstUseInCommerceDate = '' then null else FirstUseInCommerceDate end From 
		(Select CaseNumber,Country,SubCase, listRowNo,[1] AS Class,[2] AS ClassType,[3] AS Goods,[4] as FirstUseDate, [5] as FirstUseInCommerceDate From 
		(
			Select CaseNumber, Country, SubCase_ as SubCase, listRowNo, list2.ClassGoods,ClassesFldValue,
				Row_Number() Over(Partition By list.CaseNumber, list.Country, list.SubCase_,list2.ClassGoods Order By (Select NULL)) as rn
			From
			(Select CaseNumber,Country,SubCase_,Classes,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Classes Order By RowNo) as RowNum From  #tmpDataImportList Where Classes is not null) list
			Cross apply (Select Value as ClassGoods FROM STRING_SPLIT(list.Classes, '`')) list2
			Cross apply (Select Value as ClassesFldValue FROM STRING_SPLIT(ClassGoods, '~')) list3
			Where list.RowNum=1 
		) Cls Pivot(
			MAX(ClassesFldValue)
			FOR rn IN([1],[2],[3],[4],[5])  
		) as pvt) src
		Update @Goods Set Class = LTrim(Class), ClassType=LTrim(ClassType),Goods=LTrim(Goods)

		Delete from @Goods Where isnull(class,'')='' and isnull(classtype,'')='' and isnull(goods,'')=''

		Update goods Set goods.ClassId=sg.ClassId From @Goods goods Inner Join tblTmkStandardGood sg On sg.Class=goods.Class and sg.ClassType=goods.ClassType

		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
        Select Distinct @ImportId,2, FormatMessage('Class/ClassType is not on file: %s, %s',list.Class,list.ClassType),RowNo+1 From @Goods list
        Where Not Exists(Select 1 From tblTmkStandardGood sg Where sg.Class=list.Class and sg.ClassType=list.ClassType)

		-- check goods duplicates
		Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select Distinct @ImportId,2, FormatMessage('Duplicate Class-ClassType entry on (%s, %s, %s): %s, %s',list.CaseNumber,list.Country,list.SubCase,list.Class,list.ClassType),RowNo+1 
		From @Goods list
		Group By CaseNumber,Country,SubCase,Class,ClassType,RowNo Having Count(*) > 1

		--keyword length
  	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
       Select Distinct @ImportId,2, FormatMessage('Keyword has a max length limit of 50: %s',Keyword), listRowNo+1 From 
	   (Select listKwds.Keyword,listRowNo From
	       (Select Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and len(keyword) > 50) keywords 

	   -- check keyword duplicates
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
		Select Distinct @ImportId,2, FormatMessage('Duplicate keyword entry on (%s, %s, %s): %s',kwDupes.CaseNumber,kwDupes.Country,kwDupes.SubCase_,kwDupes.Keyword),kwDupes.listRowNo+1 
		From (Select CaseNumber, Country, SubCase_,listKwds.Keyword, listRowNo, Count(*) as kwDupeCount 
				From
					(Select CaseNumber, Country, SubCase_,Keywords,RowNo as listRowNo, Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum 
						From #tmpDataImportList Where Keywords is not null) list
					Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
				Where list.RowNum=1 And Keyword is not null and Keyword <> ''
				Group By CaseNumber, Country, SubCase_,Keyword, listRowNo
				Having Count(*) > 1) As kwDupes


	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
		     RaisError('Validation issues: 4',12,1)
			 Return
	   End   
	   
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
              Where Exists(Select 1 From (Select tmk.CaseNumber,tmk.Country, tmk.SubCase,ad.ActionType, ad.BaseDate, dd.ActionDue, dd.DueDate  From tblTmkTrademark tmk
					 Inner Join tblTmkActionDue ad On tmk.TmkId=ad.TmkId Inner Join tblTmkDueDate dd on dd.ActId=ad.ActId) existing Where existing.CaseNumber=list.CaseNumber and existing.Country=list.Country
					 And existing.SubCase=list.SubCase_ And existing.ActionType=list.ActionType and existing.BaseDate=list.ActionBaseDate 
					 And existing.ActionDue=list.ActionDue and existing.DueDate=list.ActionDueDate)

		  If Exists(Select 1 From @tmpError)
		  Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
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

       Declare @TmkIds as TVP_TmkActGen
       Insert Into dbo.tblTmkTrademark
           (CaseNumber,Country,SubCase,CaseType, TrademarkName, MarkType, TrademarkStatus,
		   Attorney1ID,Attorney2ID,Attorney3ID,Attorney4ID,Attorney5ID,
		   ClientId,ClientRef,AgentID,AgentRef,IntentToUse,AllowanceDate,PriCountry,PriNumber,PriDate,AppNumber,
		   FilDate,PubNumber,PubDate,RegNumber,RegDate,LastRenewalDate,NextRenewalDate,
		   Remarks,MatterNumber, RespOffice, OldCaseNumber, ParentAppNumber,ParentFilDate,TrademarkStatusDate,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.TmkId Into @TmkIds(TmkId)          
           Select tmk.CaseNumber,tmk.Country,tmk.SubCase_,tmk.CaseType,tmk.TrademarkName,tmk.MarkType,tmk.TrademarkStatus,
		   atty1.AttorneyId,atty2.AttorneyId,atty3.AttorneyId,atty4.AttorneyId,atty5.AttorneyId,
		   cl.ClientId,tmk.ClientReferenceNo,ag.AgentId,tmk.AgentReference, isnull(tmk.IntentToUse,0),tmk.AllowanceDate,tmk.PriorityCountry, tmk.PriorityNumber,tmk.PriorityDate, 
	       tmk.ApplicationNumber,tmk.FilingDate, tmk.PublicationNumber,tmk.PublicationDate,tmk.RegistrationNumber,tmk.RegistrationDate,
		   tmk.LastRenewalDate,tmk.NextRenewalDate,tmk.Remarks,tmk.MatterNumber, tmk.RespOffice, tmk.OldCaseNumber, 
		   tmk.ParentApplicationNumber,tmk.ParentFilingDate,tmk.TrademarkStatusDate,
		   @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From		   
		    (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList) tmk
			Left Join tblAttorney atty1 on atty1.Attorney=tmk.Attorney1Code
		    Left Join tblAttorney atty2 on atty2.Attorney=tmk.Attorney2Code
		    Left Join tblAttorney atty3 on atty3.Attorney=tmk.Attorney3Code
			Left Join tblAttorney atty4 on atty4.Attorney=tmk.Attorney4Code
			Left Join tblAttorney atty5 on atty5.Attorney=tmk.Attorney5Code
			Left Join tblClient cl on cl.Client=tmk.ClientCode
		    Left Join tblAgent ag on ag.Agent=tmk.AgentCode
			Where tmk.RowNum=1 And Not Exists(Select 1 From tblTmkTrademark Where CaseNumber=tmk.CaseNumber and Country=tmk.Country and SubCase=tmk.SubCase_)
       
	   Set @TmkRowCount=@@RowCount

	   If @GenCountryLaw=1 
       Begin
	      If @ActiveOnly=1
		     Delete Ids From @TmkIds Ids Where Not 
			       Exists(Select 1 From tblTmkTrademark tmk Inner Join tblTmkTrademarkStatus st on st.TrademarkStatus=tmk.TrademarkStatus Where tmk.TmkId=Ids.TmkId and st.ActiveSwitch=1)

		  If Exists(Select 1 From @TmkIds)
		  Begin
		     Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'ScrAdd', @DueDateCutOff = @DueDateCutOff, @CreatedBy = @CreatedBy
			 Update tmk Set tmk.NextRenewalDate = ren.DueDate From tblTmkTrademark tmk Inner Join @TmkIds tmp on tmp.TmkId=tmk.TmkId
			 Inner Join(Select ad.TmkId, Min(DueDate) as DueDate From tbltmkDueDate dd Inner Join tblTmkActionDue ad on ad.ActId=dd.ActId 
			            Inner Join @TmkIds tmp on tmp.TmkId=ad.TmkId Where dd.Indicator='Ren/Due' Group By ad.TmkId) ren on ren.TmkId=tmk.TmkId
                Where tmk.NextRenewalDate is null
          End
	   End
	   
	   Declare @ActIds as TVP_RecId
	   Insert Into tblTmkActionDue
	       (TmkId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate) Output inserted.ActId Into @ActIds          
		   Select tmk.TmkId, tmk.CaseNumber,tmk.Country,tmk.SubCase,actDue.ActionType,actDue.ActionBaseDate,0, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
			(Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionBaseDate Order By RowNo) as RowNum From #tmpDataImportList) actDue
			Inner Join tblTmkTrademark tmk on tmk.CaseNumber=actDue.CaseNumber and tmk.Country=actDue.Country and  tmk.SubCase=actDue.SubCase_
			Where actDue.ActionType is not null and actDue.ActionBaseDate is not null and  
			     actDue.RowNum=1 And Not Exists(Select 1 From tblTmkActionDue Where CaseNumber=actDue.CaseNumber and Country=actDue.Country and SubCase=actDue.SubCase_ 
			      And ActionType=actDue.ActionType and BaseDate=actDue.ActionBaseDate)
       Set @RowCount=@@RowCount

       Insert Into tblTmkDueDate
	       (ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
		   Select actDues.ActId,case when list.ActionDue > '' then list.ActionDue else actDues.ActionType end,list.ActionDueDate,list.ActionIndicator, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @ActIds ids Inner Join tblTmkActionDue actDues On actDues.ActId=ids.Id
			Inner Join (Select *,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,ActionType,ActionDue,ActionBaseDate,ActionDueDate Order By RowNo) as RowNum From #tmpDataImportList) list
			On list.CaseNumber=actDues.CaseNumber and list.Country=actDues.Country and list.SubCase_=actDues.SubCase and 
			   list.ActionType=actDues.ActionType and list.ActionBaseDate=actDues.BaseDate
			Where list.RowNum=1 

       Insert Into tblTmkAssignmentHistory(TmkId,AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, CreatedBy,UpdatedBy,DateCreated,LastUpdate)		   
		Select tmk.TmkId, AssignmentFrom,AssignmentTo,AssignmentStatus, AssignmentDate,Reel,Frame, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @AssignmentHistory src
		Inner Join tblTmkTrademark tmk on tmk.CaseNumber=src.CaseNumber and tmk.Country=src.Country and  tmk.SubCase=src.SubCase
		Where Not Exists(Select 1 From tblTmkAssignmentHistory Where TmkId=tmk.TmkId and AssignmentFrom=src.AssignmentFrom and AssignmentTo=src.AssignmentTo 
			      And AssignmentDate=src.AssignmentDate and Reel=src.Reel and Frame=src.Frame)

	   Insert Into tblTmkOwner(TmkId,OwnerID,OrderOfEntry,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	       Select tmk.TmkID,ow.OwnerID, Coalesce(currentMax.maxs, 0) + row_number() over (order by (select null)),@CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,Country,SubCase_,OwnerCode,Row_Number() Over (Partition By CaseNumber,Country,SubCase_ Order By RowNo) as RowNum From #tmpDataImportList Where OwnerCode is not null) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_ 
			Inner Join tblOwner ow on ow.[Owner]=list.OwnerCode
			Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkOwner Where TmkId=tmk.TmkId) currentMax           
		   Where list.RowNum=1 And Not Exists(Select 1 From tblTmkOwner Where TmkId=tmk.TmkId and OwnerId=ow.OwnerId)   

	   Insert Into tblTmkKeyword(TmkId,Keyword,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select tmk.TmkId,listKwds.Keyword, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From
	       (Select CaseNumber,Country,SubCase_,Keywords,Row_Number() Over (Partition By CaseNumber,Country,SubCase_,Keywords Order By RowNo) as RowNum From #tmpDataImportList Where Keywords is not null) list
		  	Inner Join tblTmkTrademark tmk on tmk.CaseNumber=list.CaseNumber and tmk.Country=list.Country and tmk.SubCase=list.SubCase_ 
			Cross Apply(Select Value as Keyword FROM STRING_SPLIT(list.Keywords, '`')) listKwds
			--Outer Apply (Select max(OrderofEntry) as Maxs from tblTmkKeyword Where invid=tmk.invId) currentMax           
		   Where list.RowNum=1 And Keyword is not null and Keyword <> '' and Not Exists(Select 1 From tblTmkKeyword Where TmkId=tmk.TmkId and Keyword=listKwds.Keyword)   
				   
       Insert Into tblTmkTrademarkClass(TmkId,ClassId,Goods,FirstUseDate,FirstUseInCommerce,IsStandardGoods,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select tmk.TmkId, src.ClassId, isnull(src.Goods,sg.StandardGoods), FirstUseDate,FirstUseInCommerceDate,1, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate From @Goods src
		     Inner Join tblTmkTrademark tmk on tmk.CaseNumber=src.CaseNumber and tmk.Country=src.Country and  tmk.SubCase=src.SubCase
			 Inner Join tblTmkStandardGood sg on sg.Class=src.Class and sg.ClassType=src.ClassType
		     Where Not Exists(Select 1 From tblTmkTrademarkClass Where TmkId=tmk.TmkId and ClassId=src.ClassId)

		--Update tblDataImportHistory Set NoOfRecordsImported=case when @RowCount > 0 then @RowCount else @TmkRowCount end,Status='Imported',Error='' Where ImportId=@ImportId
		Update tblDataImportHistory Set NoOfRecordsImported=@TmkRowCount,Status='Imported',Error='' Where ImportId=@ImportId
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
GO
  /* ty 20231228 end - HAPPY NEW YEAR*/

  
/* jay 01/02/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-01-02'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 01/02/2024 end */