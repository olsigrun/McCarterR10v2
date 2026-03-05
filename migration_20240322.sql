/* ronald 03182024*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER   PROC [dbo].[procFR_GenIFWAct] (
		@IFWId int,
		@CreatedBy varchar(20)
)
As 
Begin
	Set NoCount On
	Declare @AppId int = null, @ActId int, @DocTypeId int,@PLAppId int
	Declare @BaseDate as DateTime = null, @DueDate DateTime, @TermMonth int = null, @TermMonthStr varchar(100) = null
	Declare @DateNow DateTime = getdate()
	Declare @ExistingActions int, @ActionsAdded int
	Declare @AdvisoryActionModelId nvarchar(255)
	Declare @LastFinalRejectionDate as DateTime, @OrigBaseDate datetime, @ReplyDate datetime
	Declare @LastFinalRejectionIFWId int 
	
	Declare @tmp as Table (AppId int, ActId int, CaseNumber nvarchar(25), Country varchar(5), SubCase nvarchar(8),
								ActionType nvarchar(60), BaseDate datetime, ActionDue nvarchar(60), DueDate datetime, Indicator nvarchar(20))

	-- get appid, basedate
	Select Top 1 @AppId = main.PMSAppId, @BaseDate = ifw.MailRoomDate, @DocTypeId = DocTypeId,@PLAppId=ifw.PLAppId
		From tblPLSearchUSIFW AS ifw Inner Join tblPLSearch as main on ifw.PLAppID = main.PLAppID
			Where (ifw.IFWId = @ifwId) 

    --only process Advisory Actions if 1Checkbox is checked
    If Exists(Select 1 From tblFRIFWExtract xtrk2 Where xtrk2.IFWId=@ifwId and xtrk2.FieldName = '1Checkbox' and xtrk2.FieldData is not null and xtrk2.FieldData <> ':unselected:')
	Begin
       Select @AdvisoryActionModelId=OptionValue from tblpuboptions where optionkey='PMS' and optionsubkey='AI_AdvisoryActionModelId'
   	   Select Top 1 @ReplyDate = case when IsDate(xtrk.FieldData)=1 then xtrk.FieldData else null end From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.IFWId = @ifwId) And (xtrk.FieldName = 'ReplyDate')
    End

    Select Top 1 @TermMonthStr = xtrk.FieldData From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.IFWId = @ifwId) And
	(
	    (xtrk.FieldName = 'TermMo') Or 
		(dt.ModelId=@AdvisoryActionModelId and xtrk.FieldName = '1aTerm' And xtrk.Confidence > .80 And Exists(Select 1 From tblFRIFWExtract xtrk2 Where xtrk2.IFWId=@ifwId and xtrk2.FieldName = '1aCheckbox' and xtrk2.FieldData is not null and xtrk2.FieldData <> ':unselected:')) 
	)

	--Advisory Action (1CheckBox is checked but neither a,b, or c checkboxes are checked - default to 2)
	If @TermMonthStr is null and @AdvisoryActionModelId is not null
	   and not Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.IFWId=@IFWId And (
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
	If Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.IFWId=@IFWId And dt.ModelId=@AdvisoryActionModelId)
	Begin
	   Declare @BaseDate1 datetime
	   Declare @ResponseFinalIFWId int
	   Declare @ResponseNotifyDateStr varchar(100)
	   Declare @ResponseNotifyDate datetime

	   Set @BaseDate=null

	   --try to search the correct Final Rejection based on 'Response after Final Action'
	   if (@ReplyDate is not null)
	   Begin
   	      Select @ResponseFinalIFWId = IFWId from tblPLSearchUSIFW where PLAppid=@PLAppId and MailRoomDate=@ReplyDate and [Description] = 'Response After Final Action'
		  Select @ResponseNotifyDateStr = FieldData from tblFRIFWExtract where IFWId=@ResponseFinalIFWId and FieldName='NotifyDate'
	
		  Set @ResponseNotifyDateStr = Replace(@ResponseNotifyDateStr,',','')
	 	  If IsDate(@ResponseNotifyDateStr)=1
			 Set @ResponseNotifyDate=@ResponseNotifyDateStr

          Select Top 1 @LastFinalRejectionDate = MailRoomDate,@BaseDate=MailRoomDate,@LastFinalRejectionIFWId=IfwId from tblPLSearchUSIFW where PLAppid=@PLAppId and MailRoomDate=@ResponseNotifyDate and [Description] = 'Final Rejection'
	   End

       --if not found, use the closest one 
	   If (@LastFinalRejectionDate is null)
	   Begin
	   	   Set @BaseDate1=case when @ReplyDate is not null then @ReplyDate else @BaseDate end
	       Select Top 1 @LastFinalRejectionDate = MailRoomDate,@BaseDate=MailRoomDate,@LastFinalRejectionIFWId=IfwId from tblPLSearchUSIFW where PLAppid=@PLAppId and MailRoomDate < @BaseDate1 and [Description] = 'Final Rejection' Order By MailRoomDate Desc
	       If @BaseDate is null
	         Return
	   End


	End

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
	If Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.IFWId=@IFWId And dt.ModelId=@AdvisoryActionModelId and xtrk.FieldName = '1bCheckbox' and xtrk.FieldData is not null and xtrk.FieldData <> ':unselected:')
	Begin
	   Declare @NotifyDate datetime
	   Declare @LastFinalRejectionDueDate as DateTime
	   Declare @BaseDate2 datetime
	   

	   --** The basedate and duedate of the action should be the notifydate or duedate of the last Final Rejection whichever is later ** 
	   Select Top 1 @NotifyDate = case when IsDate(xtrk.FieldData)=1 then xtrk.FieldData else null end From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.IFWId = @ifwId) And (xtrk.FieldName = 'NotifyDate')
	   Set @BaseDate2 = @NotifyDate --default to notify date

       --get the term of the last Final Rejection
	   if @LastFinalRejectionIFWId > 0 
	   Begin
		   Select Top 1 @TermMonthStr = xtrk.FieldData From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.IFWId = @LastFinalRejectionIFWId) And (xtrk.FieldName = 'TermMo')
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


	/*
	Advisory Action 
	Date 1 = get the mailing date of the last Advisory action + 1cTerm (number of months)
    Date 2 = Six months from the mailing date of the last final rejection office action

	Whatever date is the earliest, that's the basedate and duedate
	*/
	If Exists(Select 1 From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where xtrk.IFWId=@IFWId And dt.ModelId=@AdvisoryActionModelId and xtrk.FieldName = '1cCheckbox' and xtrk.FieldData is not null and xtrk.FieldData <>':unselected:')
	Begin
	   Declare @TermMonthStrAdvAct3 varchar(100) = null
	   Declare @TermMonthAdvAct3 int
	   Declare @BaseDate3 datetime
	   Declare @BaseDate4 datetime
	   Declare @BaseDate5 datetime

	   Select Top 1 @TermMonthStrAdvAct3 = xtrk.FieldData From tblFRIFWExtract AS xtrk Inner Join tblFRIFWDocType dt on dt.DocTypeId=xtrk.DocTypeId Where (xtrk.IFWId = @ifwId) And (xtrk.FieldName = '1cTerm') And (xtrk.Confidence > .80)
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
	Insert Into tblPatActionDue ( AppId, CaseNumber, Country, SubCase, ActionType, BaseDate, ComputerGenerated, [Source], IsElectronic,Remarks, IsOfficeAction,CreatedBy, UpdatedBy, DateCreated, LastUpdate,AutoDocketWorkflowStatus )
		Select Distinct t.AppId, t.CaseNumber, t.Country, t.SubCase, t.ActionType, t.BaseDate, 0, 'AI', 1,@Remarks, 1, @CreatedBy, @CreatedBy, @DateNow, @DateNow,'1'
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

	-- mark IFW doc as action generated
	If (@ActionsAdded > 0) Begin
		Update tblPLSearchUSIFW Set AIActionGenDate = getdate() Where IFWId = @IFWId

		if exists(Select 1 from tblpuboptions where optionkey='PMS' and optionsubkey='IsDocumentVerificationOn' and optionValue in('yes','true','1'))
		Begin
		    Declare @DocId int
			Select @DocId = doc.DocId from tblPLSearchUSIFW ifw Inner Join tblDocFile f on f.DocFileName=ifw.FileName
			Inner Join tblDocDocument doc on doc.FileId=f.FileId and ifw.IFwId=@IFWId

			Update doc Set doc.IsVerified=1,doc.IsActRequired=1 from tblDocDocument doc Where doc.DocId=@DocId

			Insert Into tblDocVerification(DocId,ActId,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
             Select Distinct @DocId,t.ActId,@CreatedBy,@CreatedBy,getdate(),getdate() From @tmp t Where t.ActID > 0           

		End
	End

	
	Select cast(0 as bit) As Error, @ExistingActions As ExistingActions, @ActionsAdded as ActionsAdded
End
go


ALTER   TRIGGER [dbo].[tblPatWorkflow_IU_Trig]
ON [dbo].[tblPatWorkflow]
FOR INSERT,UPDATE AS
Begin	
    
	If Exists(Select 1 From inserted i inner join tblPatWorkflow w On i.Workflow=w.Workflow and i.ActiveSwitch=w.ActiveSwitch and i.TriggerTypeId=w.TriggerTypeId and i.TriggerValueId=w.TriggerValueId and
	          isnull(i.ScreenId,0)=isnull(w.ScreenId,0) 
			  and isnull(i.ClientFilter,'')=isnull(w.ClientFilter,'')
			  and isnull(i.AttorneyFilter,'')=isnull(w.AttorneyFilter,'') and isnull(i.CountryFilter,'')=isnull(w.CountryFilter,'')
			  and isnull(i.CaseTypeFilter,'')=isnull(w.CaseTypeFilter,'') and isnull(i.RespOfficeFilter,'')=isnull(w.RespOfficeFilter,'')
			  and isnull(i.TriggerValueName,'')=isnull(w.TriggerValueName,'') 
			  Where i.WrkId <> w.WrkId
			  )
    Begin
         Rollback 
		 Raiserror ('cannot insert duplicate key', 16, 1);
	End
	
End
go

/* ronald 03182024 end */

/* jay 3/19/2024 begin */
UPDATE tblDocDocument
SET IncludeInWorkflow = 0
WHERE IncludeInWorkflow IS NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblDocFolder]') AND name = 'StorageRootContainerId')
	ALTER TABLE [tblDocFolder] ADD [StorageRootContainerId] [nvarchar](250) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblDocFolder]') AND name = 'StorageDefaultFolderId')
	ALTER TABLE [tblDocFolder] ADD [StorageDefaultFolderId] [nvarchar](250) NULL
GO

IF NOT EXISTS (SELECT * FROM   sys.columns WHERE  object_id = OBJECT_ID(N'[dbo].[tblDocDocument]') AND name = 'StorageDocumentId')
	ALTER TABLE [tblDocDocument] ADD [StorageDocumentId] [nvarchar](250) NULL
GO
/* jay 3/19/2024 end */

/* ronald 03192024*/
ALTER PROCEDURE [dbo].[procTLUpdateAction]
	@TLTmkId int=0,
	@UpdatedBy varchar(25),
	@Result int Output,
	@LastWebUpdateFrom datetime = null,
	@LastWebUpdateTo datetime = null,
	@TMSCaseNumber varchar(25) = null,
	@Client varchar(max) = null,
	@ActionType varchar(60) = null,
	@TMSCountry varchar(max) = null
AS
	
Declare @TLTmkIds as TVP_RecId
Set NoCount on


If @TLTmkId > 0
  Insert Into @TLTmkIds(Id) Values(@TLTmkId)

Else Begin
  Declare @EntityFilterType char(1)
  Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)

  Declare @RespOfficeTmkModify varchar(max)
  Set @RespOfficeTmkModify = cast(SESSION_CONTEXT(N'RespOfficeTmkModify') as varchar)

  Declare @RespOffice varchar(max)
  Set @RespOffice = cast(SESSION_CONTEXT(N'RespOffice') as varchar)
  
  Insert Into @TLTmkIds(Id)
  Select s.TLTmkId from fnTmkTrademark_Filter_RespOffice_Entity(@EntityFilterType) tmk
	 Inner Join tblTLSearch s on s.TMSTmkId=tmk.TmkId
	 Where @RespOffice is null or 
	      (@RespOffice is not null and  @RespOfficeTmkModify  like '%|'+ tmk.RespOffice + '|%') 

  


End

Select  pto.TMSTmkId,
			pto.TLTmkId,
			OrderOfEntry,
			pto.TMSCaseNumber,
			pto.TMSCountry,
			pto.TMSSubCase,
			pto.SearchAction,
			pto.ActionType AS TMSActionType,
			pto.ActionDue AS TMSActionDue,
			pto.Indicator,
			pto.TMSCaseType,
			pto.BaseDate,
			pto.PTODueDate AS DueDate,
			pto.DateCompleted,
			case when IsNull(pto.Remarks, '') like '' then '' else 'Public Data Remarks: ' + convert(varchar(1900), pto.Remarks) end as Remarks,
			1 as UpdateOK, 0 as UpdateFlag into #tmpTLUpdAction
		From vwTLActionPTO_duedate pto
			Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
				AND (pto.ActionType = TMS.ActionType) 
				AND (pto.ActionDue = TMS.ActionDue)
				AND (pto.BaseDate = TMS.BaseDate)
            Left Join tblClient cl on cl.ClientId=pto.ClientId
			inner join @TLTmkIds Ids on Ids.Id=pto.TLTmkId
		WHERE TMS.TMSTmkId Is Null	and pto.IncludeUpdate = 1 
		 and 	(@TMSCaseNumber is null or pto.TMSCaseNumber = @TMSCaseNumber) and
		    (@Client is null or @Client LIKE '%"' + cl.Client + '"%') and
		    (@TMSCountry is null or @TMSCountry LIKE '%"' + pto.TMSCountry + '"%') and
			(@ActionType is null or pto.ActionType = @ActionType) and
		    (@LastWebUpdateFrom is null or pto.LastWebUpdate >= @LastWebUpdateFrom) and 
		    (@LastWebUpdateTo is null or pto.LastWebUpdate <= @LastWebUpdateTo) 

Declare @ActionCutOffMonths varchar(10)
Select @ActionCutOffMonths = OptionValue From tblPubOptions Where OptionKey = 'TL' and OptionSubKey = 'ActionCutOffDate'
Select @ActionCutOffMonths = isnull(@ActionCutOffMonths,6)

Declare @ActionCutOffDate smalldatetime 
Set @ActionCutOffDate = dateadd(month, -convert(int, @ActionCutOffMonths), getdate())
Delete From #tmpTLUpdAction Where DueDate < @ActionCutOffDate			


--date completed (repeating entries considered)
Update act Set act.DateCompleted = src.DateCompleted From #tmpTLUpdAction act
Inner Join
(Select t1.TLTmkId, t2.DtnAction, t3.BaseDate, t1.BaseDate as DateCompleted, 
row_number() Over(Partition By t1.TLTmkId, t2.DtnAction, t3.BaseDate Order By t1.BaseDate) as Rank
 From tblTLSearchAction t1 Inner Join 
(Select dateSrc.MapCountry, dateSrc.MapSearchAction as SourceAction, dateDtn.MapSearchAction as DtnAction From tblTLMapActionClose cl
	Inner Join tblTLMapActionDueSource dateSrc With (Nolock) on cl.MapSourceId=dateSrc.MapSourceId
	Inner Join tblTLMapActionDueSource dateDtn With (Nolock) on cl.CloseSourceID=dateDtn.MapSourceId) t2 on t1.SearchAction=t2.SourceAction
Inner Join	tblTLSearchAction t3 With (Nolock) On  t1.TLTmkId=t3.TLTmkId and t3.SearchAction=t2.DtnAction Where t1.BaseDate >= t3.BaseDate) src
On act.TLTmkId=src.TLTmkId and act.SearchAction=src.DtnAction and act.BaseDate=src.BaseDate Where src.Rank=1


Set @Result=1
/* return immediately when nothing to update*/
If not exists(Select 1 From #tmpTLUpdAction) 
Begin
  Set @Result=0
  Return
End

Begin Try
    Declare @ChangeDate datetime = getdate()
	Declare @UpdateSource char(1)='I'
	Declare @JobId int,@RecCount int

	Declare @Remarks varchar(100)
	Set @Remarks = 'Appended from Public Data - ' + @UpdatedBy + ' - ' + convert(char(10), @ChangeDate, 101) 

	Select @RecCount = Count(*) from @TLTmkIds
	if (@RecCount > 1) 
	   Set @UpdateSource='M'

	Begin Transaction

	Insert Into tblTLJob(SchedId,JobDesc,JobUser,JobSource,JobType,CurrTaskStatus) Values(0,'Action Update',@UpdatedBy,@UpdateSource,5,'')
    Set @JobId =  scope_identity()

	Insert Into tblTmkActionDue ( TmkId, CaseNumber, Country, SubCase, ActionType, ComputerGenerated, 
		BaseDate,  IsElectronic,IsOfficeAction,Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate,AutoDocketWorkflowStatus)
	Select  Distinct t1.TMSTmkId,
			t1.TMSCaseNumber,
			t1.TMSCountry,
			t1.TMSSubCase,
			t1.TMSActionType,
			0,
			t1.BaseDate,
			1,
			1,
			@Remarks,
			@UpdatedBy,
			@UpdatedBy,
			@ChangeDate,
			@ChangeDate,'1'
		From #tmpTLUpdAction t1
		Left Join tblTmkActionDue tms On (t1.TMSTmkId = tms.TmkId) 
				AND (t1.TMSActionType = tms.ActionType) 
				AND (t1.BaseDate = tms.BaseDate)
         Where tms.TmkId Is Null and t1.UpdateFlag=0

     Insert Into  tblTmkDueDate (ActId, ActionDue, DueDate, Indicator, DateTaken, IsForVerify,CreatedBy, DateCreated,UpdatedBy,LastUpdate)
	 Select	t3.ActId, t1.TMSActionDue, t1.DueDate, t1.Indicator,t1.DateCompleted, 1,@UpdatedBy,@ChangeDate,@UpdatedBy,@ChangeDate
		From #tmpTLUpdAction t1 
		Left Join 
		(Select d1.TmkId, d1.ActId, d1.ActionType, d1.BaseDate,d2.ActionDue,	d2.DueDate From tblTmkActionDue d1 Inner Join tblTmkDueDate d2 On d1.ActId = d2.ActId) t2 
		On t1.TMSTmkId = t2.TmkId And t1.TMSActionType = t2.ActionType And t1.BaseDate = t2.BaseDate And t1.TMSActionDue = t2.ActionDue And t1.DueDate = t2.DueDate
		Inner Join tblTmkActionDue t3 On  t1.TMSTmkId = t3.TmkId
				And t1.TMSActionType = t3.ActionType
				And t1.BaseDate = t3.BaseDate
		Where t2.TmkId Is Null and t1.UpdateFlag=0

     Insert Into tblTLUpdLogAction (TMSTmkID, TMSActID,	ChangeDate,	TLTmkId, CaseType,	SearchAction,BaseDate,	DueDate, DateCompleted,	TMSActionType,
	                                TMSActionDue, TMSCountryLaw, TMSIndicator,UpdateSource,ChangedBy, UpdateType, JobId)
     Select Distinct  t1.TMSTmkId, t2.ActId, @ChangeDate, t1.TLTmkId, t1.TMSCaseType,	t1.SearchAction, t1.BaseDate, t1.DueDate,t1.DateCompleted, t1.TMSActionType,
	        t1.TMSActionDue, 0,	t1.Indicator, @UpdateSource, @UpdatedBy,	case when t1.UpdateFlag = 1 then 'U' else 'I' end, @JobId
     From #tmpTLUpdAction t1 Inner Join tblTmkActionDue t2 ON  t2.TmkId = t1.TMSTmkId
		  And t2.ActionType = t1.TMSActionType	And t2.BaseDate = t1.BaseDate
  
	 Commit Transaction

End Try
Begin Catch
	
	RollBack Transaction
	declare @errorMessage varchar(max) = ERROR_MESSAGE()
	RAISERROR (@errorMessage, 12, 1)
	
End Catch
go
/* ronald 03192024 end */
/* ty 20240320 */
UPDATE tblCPiWidgets
SET [Policy] = REPLACE(( REPLACE(( REPLACE([Policy], 'CanAccessGeneralMatterDashboardProducts', 'CanAccessGeneralMatterProducts')), 'CanAccessTrademarkDashboardProducts', 'CanAccessTrademarkProducts')), 'CanAccessPatentDashboardProducts', 'CanAccessPatentProducts')
WHERE [Policy] LIKE '%product%'
GO
/* ty 20240320 end */
/* ethan 20240321 begin */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                                                                 PROCEDURE [dbo].[procWebSysDueDateList]
	(	
	@SortOrder int = 1	-- 1 Due Date, 2 Attorney, 3 Division, 4 Calendar, 5 Attorney Email
	, @ReportFormat int = 0
	, @PrintActionDueRemarks bit = 0
	, @PrintDueDateRemarks bit = 0
	, @PrintRemarks bit = 0
	, @PrintGoods varchar(1) = '0' --0 Don't Print/1 Classes Only/2 Goods Only/3 Classes and Goods
	, @PrintImage bit = 0, @PrintImageDetail bit = 0	
	, @PrintPastReminders bit = 0
	, @PrintInventors bit = 0
	, @PrintShowCriteria bit = 0
	, @PrintShowCriteriaOnFirstPage bit = 0
	, @DeDocketInstructionOnly bit = 0
	, @PrintSystems nvarchar(20) = null
	, @LayoutFormat int = 0 --0 Comprehensive/ 1 Concise
	, @FromDate datetime = null, @ToDate datetime = null
	, @IndicatorOp nvarchar(3) = null
	, @CountryOp nvarchar(3) = null
	, @Area nvarchar(10) = null
	, @FilterAtty nvarchar(20) = null
	, @ActiveSwitch nvarchar(1) = null -- 1 Active, 0 Inactive, '2' All
	, @ApplicationStatusesOp nvarchar(3) = null
	, @ApplicationStatuses nvarchar(max) = null
	, @CaseTypesOp nvarchar(3) = null
	, @CaseTypes nvarchar(max) = null
	, @ActionTypeOp nvarchar(3) = null
	, @ActionType nvarchar(max) = null
	, @ActionTypes nvarchar(max) = null
	, @ActionDueOp nvarchar(3) = null
	, @ActionDue nvarchar(max) = null
	, @ActionDues nvarchar(max) = null
	, @DueIndicators nvarchar(max) = null
	, @ClientOp nvarchar(3) = null
	, @Client nvarchar(max) = null
	, @Clients nvarchar(max) = null
	, @ClientName nvarchar(max) = null
	, @ClientNames nvarchar(max) = null
	, @Countries nvarchar(max) = null
	, @CountryName nvarchar(max) = null
	, @CountryNames nvarchar(max) = null
	, @Attorney nvarchar(max) = null
	, @Attorneys nvarchar(max) = null
	, @AttorneyName nvarchar(max) = null
	, @AttorneyNames nvarchar(max) = null
	, @Agent nvarchar(max) = null
	, @Agents nvarchar(max) = null
	, @AgentName nvarchar(max) = null
	, @AgentNames nvarchar(max) = null
	, @Owner nvarchar(max) = null
	, @Owners nvarchar(max) = null
	, @OwnerName nvarchar(max) = null
	, @OwnerNames nvarchar(max) = null
	, @ClassesOp nvarchar(3) = null
	, @Classes nvarchar(max) = null
	, @Class nvarchar(max) = null
	, @RespOffice nvarchar(max) = null
	, @RespOffices nvarchar(max) = null
	, @CaseNumber nvarchar(50) = null
	, @CaseNumbers nvarchar(max) = null
	, @Keyword nvarchar(max) = null
	, @Keywords nvarchar(max) = null
	, @DelegatedActionsOnly bit = 0
	, @DelegatedUserGroups nvarchar(max) = null
	, @InstructedBy nvarchar(max) = null
	, @InstructedBys nvarchar(max) = null
	, @OfficeAction varchar(1) = null			-- 1 yes, 0 no, 2 All
	, @TrackOne nvarchar(1) = null -- 1 Yes, 0 No, '2' All
	, @AutoDocketedActions nvarchar(1) = null -- 1 Yes, 0 No, '2' All
	, @UserID nvarchar(max) = null
)
AS

Set NoCount ON
	
	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

	Declare @RecordDelimiter varchar(max)
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @EntityFilterType smallint
    Declare @EntityFilter table (EntityId int)

	--check entity filter type (1=client, 2=agent, 3=owner, 4=atty, 5=invtr)
	Select @EntityFilterType=EntityFilterType From [tblCPiUsers] WITH (NOLOCK) where Id=@UserID
	Insert Into @EntityFilter
	Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=@UserID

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
	Declare @RespOfficeT_IsOn bit
	Declare @RespOfficeG_IsOn bit
	--Declare @RespOfficeD_IsOn bit
	Declare @RespOfficeA_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	BEGIN
	SET @RespOfficeP_IsOn = 0
	SET @RespOfficeT_IsOn = 0
	SET @RespOfficeG_IsOn = 0
	--SET @RespOfficeD_IsOn = 0
	SET @RespOfficeA_IsOn = 0
	END
	ELSE
	BEGIN
	Select @RespOfficeP_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Patent'
	Select @RespOfficeT_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Trademark'
	Select @RespOfficeG_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='GeneralMatter'
	--Select @RespOfficeD_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='DMS'
	Select @RespOfficeA_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='AMS'
	END

    Declare @RespOfficeFilterP table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterT table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterG table (RespOffice varchar(10), RoleId varchar(450))
	--Declare @RespOfficeFilterD table (RespOffice varchar(10), RoleId varchar(450))
	Declare @RespOfficeFilterA table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeP_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterP Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent'
	End

	If @RespOfficeT_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterT Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark'
	End

	If @RespOfficeG_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterG Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter'
	End

	--If @RespOfficeD_IsOn = 1
	--Begin
	--Insert Into @RespOfficeFilterD Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='DMS'
	--End

	If @RespOfficeA_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterA Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='AMS'
	End

	Declare @IsLimitedUserP bit

	if @RespOfficeP_IsOn = 0
	set @IsLimitedUserP = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserP = 0

	Declare @IsLimitedUserT bit

	if @RespOfficeT_IsOn = 0
	set @IsLimitedUserT = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserT = 0

	Declare @IsLimitedUserG bit

	if @RespOfficeG_IsOn = 0
	set @IsLimitedUserG = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserG = 0

	Declare @IsLimitedUserA bit

	if @RespOfficeA_IsOn = 0
	set @IsLimitedUserA = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='AMS' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserA = 0

    -- for inventor entity filter
	declare @InventorsEntityTable table (Appid int primary key, DMSId int)
	if @EntityFilterType = 5
	begin
		insert into @InventorsEntityTable (AppId, DMSId)
		Select distinct AppId, DMSId FROM
		(Select t1.AppId, null AS DMSId
		From tblPatInventorApp t1 WITH (NOLOCK)
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select AppId, null AS DMSId
		From tblPatInventorInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select null AS AppId, t2.DMSId
		From tblDMSInventor t1 WITH (NOLOCK) Inner Join tblDMSDisclosure t2 WITH (NOLOCK) On t1.DMSId=t2.DMSId
		Where  t1.InventorID in (Select EntityId From @EntityFilter)) UnionInventorsEntityTable
	end

	-- for reviewer entity filter
    declare @ReviewersEntityTable table (DMSId int primary key)
    if @EntityFilterType = 6 
    begin

            --Get clientID/OwnerID from tblDMSEntityReviewer first
            --Link clientID/OwnerID to tblDMSDisclosure to get filtered DMSId
            --ClientID           
            insert into @ReviewersEntityTable(DMSId)
            Select dms.DMSId
            From tblDMSDisclosure dms WITH (NOLOCK)
            Left join @ReviewersEntityTable r ON dms.DMSId = r.DMSId
            Where r.DMSId IS NULL AND dms.ClientID IN (SELECT EntityId FROM tblDMSEntityReviewer WITH (NOLOCK)
                                                    WHERE EntityType = 1 AND ReviewerId IN (SELECT EntityId from @EntityFilter))
            --OwnerID            
            insert into @ReviewersEntityTable(DMSId)
            Select dms.DMSId
            From tblDMSDisclosure dms WITH (NOLOCK)
            Left join @ReviewersEntityTable r ON dms.DMSId = r.DMSId
            Where r.DMSId IS NULL AND dms.OwnerID IN (SELECT EntityId FROM tblDMSEntityReviewer  WITH (NOLOCK)
                                                    WHERE EntityType = 3 AND ReviewerId IN (SELECT EntityId from @EntityFilter))
    end

	DECLARE @PrintPatent bit
	DECLARE @PrintTrademark bit 
	DECLARE @PrintGM bit
	DECLARE @PrintOfficeAction bit
	DECLARE @PrintTmkLinksAction bit 
	DECLARE @PrintDMS bit 
	DECLARE @PrintAMS bit

	SET @PrintSystems = ',' + @PrintSystems + ','
	SET @PrintPatent = CASE WHEN @PrintSystems LIKE '%,P,%' THEN 1 ELSE 0 END
	SET @PrintTrademark = CASE WHEN @PrintSystems LIKE '%,T,%' THEN 1 ELSE 0 END
	SET @PrintGM = CASE WHEN @PrintSystems LIKE '%,G,%' THEN 1 ELSE 0 END
	SET @PrintOfficeAction = CASE WHEN @PrintSystems LIKE '%,L,%' THEN 1 ELSE 0 END
	SET @PrintTmkLinksAction = CASE WHEN @PrintSystems LIKE '%,M,%' THEN 1 ELSE 0 END
	SET @PrintDMS = CASE WHEN @PrintSystems LIKE '%,D,%' THEN 1 ELSE 0 END
	SET @PrintAMS = CASE WHEN @PrintSystems LIKE '%,A,%' THEN 1 ELSE 0 END

	DECLARE @AttorneyFilter1 bit
	DECLARE @AttorneyFilter2 bit
	DECLARE @AttorneyFilter3 bit 
	DECLARE @AttorneyFilter4 bit
	DECLARE @AttorneyFilter5 bit 
	DECLARE @AttorneyFilterR bit 
	DECLARE @AttorneyFilterD bit 

	SET @FilterAtty = ',' + @FilterAtty + ','
	SET @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%,A1,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%,A2,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%,A3,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%,A4,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%,A5,%' THEN 1 ELSE 0 END
	SET @AttorneyFilterR = CASE WHEN @FilterAtty LIKE '%,AR,%' THEN 1 ELSE 0 END
	SET @AttorneyFilterD = CASE WHEN @FilterAtty LIKE '%,AD,%' THEN 1 ELSE 0 END

	DECLARE @OwnerOnCtryApp AS bit
	SET @OwnerOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppOwner_On') ) = 'YES') THEN 1 ELSE 0 END
											
	DECLARE @ClientRefOnCtryApp AS bit
	SET @ClientRefOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppClientRef_On') ) = 'YES') THEN 1 ELSE 0 END

	SET @CaseTypesOp = ISNULL(@CaseTypesOp, 'eq')
	SET @ApplicationStatusesOp = ISNULL(@ApplicationStatusesOp, 'eq')
	SET @IndicatorOp = ISNULL(@IndicatorOp, 'eq')
	SET @CountryOp = ISNULL(@CountryOp, 'eq')
	SET @ActionTypeOp = ISNULL(@ActionTypeOp, 'eq')
	SET @ActionDueOp = ISNULL(@ActionDueOp, 'eq')
	SET @ClientOp = ISNULL(@ClientOp, 'eq')
	SET @ActiveSwitch = ISNULL(@ActiveSwitch, '2')
	SET @OfficeAction = ISNULL(@OfficeAction, '2')
	SET @TrackOne = ISNULL(@TrackOne, '2')
	SET @AutoDocketedActions = ISNULL(@AutoDocketedActions, '2')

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

	DECLARE @tempAD TABLE (	[SysSrc] varchar(1),
							[DDId] [int] NOT NULL
							UNIQUE CLUSTERED ([SysSrc], [DDId]) )

	DECLARE @tempCase TABLE (	[SysSrc] varchar(1),
							[Id] [int] NOT NULL
							UNIQUE CLUSTERED ([SysSrc], [Id]) )

	-- Append Patent
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'P', [dd].[DDId]
	FROM [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	left join (select * from dbo.tblPatDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintPatent <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ad].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [ca].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ca].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2'
				OR (@AutoDocketedActions = '0' AND NOT (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1))
				OR (@AutoDocketedActions = '1' AND (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1) ))
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

--Append Invention
INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'I', [dd].[DDId]
	FROM [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
	left join (select * from dbo.tblPatDueDateInvDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE ((@PrintPatent <> 0) AND EXISTS (Select 1 from tblPubOptions Where Optionkey='PMS' and OptionSubKey='IsInventionActionOn' And OptionValue in('yes','true','1')))
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL)
		AND (@RespOffice IS NULL OR [i].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [i].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [i].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [i].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2')
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2'
				OR (@AutoDocketedActions = '0' AND NOT (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1))
				OR (@AutoDocketedActions = '1' AND (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1) ))
		AND (@ApplicationStatuses IS NULL)
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL)
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL)
		AND (@AgentNames IS NULL)
		AND (@Agent IS NULL)
		AND (@AgentName IS NULL)
		AND (@Countries IS NULL)
		AND (@CountryNames IS NULL)
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL)
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeP_IsOn = 0 Or [i].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = i.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And Exists(Select 1 From tblPatInventorInv invtrFilter Where invtrFilter.InvId=i.InvId AND (InventorID in (Select EntityId From @EntityFilter))))))

-- Append Trademark
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'T', [dd].[DDId]
	FROM [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
	INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
	left join (select * from dbo.tblTmkDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintTrademark <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [ad].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [t].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [t].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [t].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [t].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%'))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%')))	
		AND (@Class IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class)))	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2' )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [t].[TrademarkStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [t].[TrademarkStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [t].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [t].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [t].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [t].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)  
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeT_IsOn = 0 Or [t].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([t].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([t].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = t.TmkID)) )) Or
			(@EntityFilterType = 4 And (([t].Attorney1ID In (Select EntityId From @EntityFilter)) Or([t].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
          
	-- Append GM
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'G', [dd].[DDId]
	FROM [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
	INNER JOIN [dbo].[tblGMMatterStatus] [s] WITH (NOLOCK) ON [g].[MatterStatus] = [s].[MatterStatus]
	left join (select * from dbo.tblGMDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintGM <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
							INNER JOIN [dbo].[tblGMAreaCountry] [iac] WITH (NOLOCK) ON [imc].[Country] = [iac].[Country]
							INNER JOIN [dbo].[tblGMArea] [ga] WITH (NOLOCK) ON [iac].[AreaID] = [ga].[AreaID]
							WHERE [imc].[MatId] = [g].[MatId] AND [ga].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [g].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [g].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [g].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [g].[CaseNumber] + '|%')
		AND (@Keyword IS NULL)
		AND (@Keywords IS NULL)
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch = '2'
			OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
			OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
			OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [g].[MatterStatus] + '|%')
			OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [g].[MatterStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
			OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [g].[MatterType] + '|%')
			OR ( @CaseTypesOp = 'neq' AND ([g].[MatterType] IS NULL OR @CaseTypes NOT LIKE '%|' + [g].[MatterType] + '|%')) )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%')))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%')))
		AND (@Attorneys IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%')))
		AND (@AttorneyNames IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%')))
		AND (@Owners IS NULL)
		AND (@OwnerNames IS NULL)
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName)))
		AND (@Attorney IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[Attorney] LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND [atty].[Attorney] LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND [atty].[Attorney] LIKE @Attorney)))
		AND (@AttorneyName IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[AttorneyName] LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND [atty].[AttorneyName] LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND [atty].[AttorneyName] LIKE @AttorneyName)))
		AND (@Owner IS NULL)
		AND (@OwnerName IS NULL)
		AND (@PrintPastReminders <> 0
			OR (@PrintPastReminders = 0 
					AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
							OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeG_IsOn = 0 Or [g].[RespOffice] IN (Select RespOffice From @RespOfficeFilterG)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([g].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([g].AgentID In (Select EntityId From @EntityFilter))) 
            ))

	-- Append Patent Office
	DECLARE @PL TABLE(	[PLAppId] int, 
						[ActId] int,
						[ActionDue] nvarchar(100)
						UNIQUE CLUSTERED ([PLAppId], [ActId], [ActionDue]) 
						)

	INSERT INTO @PL
	SELECT DISTINCT [dd].[PLAppID], [dd].[ActId], [dd].[ActionDue]
	FROM (
Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where t1.SearchAction In(
                                             Select src.MapSearchAction  From dbo.tblPLMapActionDueSource AS src WITH (NOLOCK)
                                                   Inner Join dbo.tblPLMapActionDocument AS doc WITH (NOLOCK) ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
                                                Where Not Exists(Select 1 From tblPLMapActionDue md WITH (NOLOCK) Where md.MapSearchAction=src.MapSearchAction and md.MapCountry=src.MapCountry and md.IncludeUpdate=1)
                                                   And doc.DocumentDescription Not In(
                                             Select frDocType.DocDesc From  dbo.tblFRIFWDocType AS frDocType WITH (NOLOCK) 
                                                  Inner Join tblFRIFWActMap mhdr WITH (NOLOCK) on mhdr.DocTypeId=frDocType.DocTypeId
                                                 Where (frDocType.IsEnabled = 1) And mhdr.IsGenAction=1 And Exists(Select 1 From tblFRIFWActMapPat mdtl WITH (NOLOCK) Where mdtl.MapHdrId=mhdr.MapHdrId))
                                          )
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
) AS dd
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]					
	WHERE (@PrintOfficeAction <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [dd].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [dd].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [dd].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%')
		AND (@CaseNumber IS NULL OR [ca].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ca].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Owners IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [dd].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [dd].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND (@DeDocketInstructionOnly = 0)
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

	
	-- Append Trademark Links Actions
	DECLARE @TL TABLE(	[TLTmkId] int, [ActId] int, [ActionDue] nvarchar(100)
						UNIQUE CLUSTERED ([TLTmkId], [ActId], [ActionDue]) 
						)

	INSERT INTO @TL	
	SELECT DISTINCT [dd].[TLTmkId], [dd].[ActId], [dd].[ActionDue]
	FROM (
			Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where t1.SearchAction In(
                                 Select src.MapSearchAction  From dbo.tblTLMapActionDueSource AS src WITH (NOLOCK)
                                 Inner Join dbo.tblTLMapActionDocument AS doc WITH (NOLOCK) ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
                                 Where Not Exists(Select 1 From tblTLMapActionDue md WITH (NOLOCK) Where md.MapSearchAction=src.MapSearchAction and md.MapCountry=src.MapCountry and md.IncludeUpdate=1))
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
	) AS dd
	INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
	INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
	WHERE (@PrintTmkLinksAction <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [t].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [t].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [dd].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [t].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [t].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [t].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [t].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%'))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%')))	
		AND (@Class IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class)))	
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [t].[TrademarkStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [t].[TrademarkStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [t].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [t].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [dd].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [dd].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [dd].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [dd].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND (@DeDocketInstructionOnly = 0)
		And (@RespOfficeT_IsOn = 0 Or [t].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([t].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([t].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = t.TmkID)) )) Or
			(@EntityFilterType = 4 And (([t].Attorney1ID In (Select EntityId From @EntityFilter)) Or([t].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
	
	--Append DMS Actions							
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'D', [dd].[DDId]
	FROM [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]	
	INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
	INNER JOIN [dbo].[tblDMSDisclosureStatus] [s] WITH (NOLOCK) ON [d].[DisclosureStatus] = [s].[DisclosureStatus]	
	WHERE (@PrintDMS <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@RespOffice IS NULL OR [d].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [d].[RespOffice] + '|%') 	
		AND (@CaseNumber IS NULL OR [d].[DisclosureNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [d].[DisclosureNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblDMSKeyword] [k] WITH (NOLOCK)
					WHERE [d].[DMSId] = [k].[DMSId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblDMSKeyword] [k] WITH (NOLOCK)
					WHERE [d].[DMSId] = [k].[DMSId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [AD].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@Agents IS NULL)
		AND (@AgentNames IS NULL)
		AND (@Agent IS NULL)
		AND (@AgentName IS NULL)
		AND (@Countries IS NULL )
		AND (@CountryName IS NULL )
		AND (@CountryNames IS NULL )
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										 AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										 AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND (@DeDocketInstructionOnly = 0)
		--And (@RespOfficeD_IsOn = 0 Or [d].[RespOffice] IN (Select RespOffice From @RespOfficeFilterD)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And (@EntityFilterType = 1 And ([d].ClientID In (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 3 And (@EntityFilterType = 1 And ([d].OwnerID In (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 4 And (@EntityFilterType = 1 And ([d].AttorneyID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[DMSId] = [d].[DMSId])) Or
			(@EntityFilterType = 6 And exists (select 1 from @ReviewersEntityTable [t2] where [t2].[DMSId] = [d].[DMSId])))) 
	
	--Append AMS Actions
	DECLARE @GraceEndDate as date = dbo.fnAddWorkingDays(NULL, 2)		--CPIInstructable
	
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'A', [dd].[DueID]
	FROM [dbo].[tblAMSDue] [dd] WITH (NOLOCK) 
	
	INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
	LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	----------
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]  	-- ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ams].[CPIAttorney] = [a].Attorney
	LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].Client
	LEFT JOIN [dbo].[tblAgent] [ag] WITH (NOLOCK) ON [ams].[CPIAgent] = [ag].Agent
	WHERE (@PrintAMS <> 0)
		AND  (	((dd.PaymentType LIKE 'ANN%' OR dd.PaymentType = 'WORKING') 
						 And (ISNULL(dd.IgnoreRecord, 0) = 0) AND (ISNULL(dd.CPIDeleteFlag, 0) = 0) 
						 And (ISNULL(ams.EndClientHandles, 0) = 0)) 
					OR
				((dd.PaymentType LIKE 'ANN%' OR dd.PaymentType = 'WORKING')
						 And (ISNULL(dd.IgnoreRecord, 0) = 0) AND (ISNULL(dd.CPIDeleteFlag, 0) = 0) 
						 And (ams.SendReminder = 1)) 	)
		AND  dbo.fnAMSIsInstructable(ams.Country, CPICaseType, CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1	 	--CPIInstructable										 
	
	--Do not display due date if instruction Pay(Y)/Abandoned(A)/not this year (P) already sent to CPI
		--AND  (  dbo.fnAMSIsInstructable(ams.Country, CPICaseType, CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1	 	--CPIInstructable										 
		--			AND
		--		( (ClientInstructionSentToCPI is null) or (ClientInstructionType ='H'))
		--	  )
    ---------------
		AND (@FromDate IS NULL OR [dd].[AnnuityDueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[AnnuityDueDate] <= @ToDate  )
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ams].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ams].[CPIClientCode] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ams].[CPIClientCode] + '|%') 
		AND (@CaseNumber IS NULL OR [ams].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ams].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = '='  AND @ApplicationStatuses LIKE '%|' + [ams].[CPIStatus] + '|%')
				OR ( @ApplicationStatusesOp = '<>' AND @ApplicationStatuses NOT LIKE '%|' + [ams].[CPIStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = '='  AND @CaseTypes LIKE '%|' + [ams].[CPICaseType] + '|%')
				OR ( @CaseTypesOp = '<>' AND @CaseTypes NOT LIKE '%|' + [ams].[CPICaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|AMS Annuity Due|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|AMS Annuity Due|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|AMS Annuity Due|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|AMS Annuity Due|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|Due Date|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|Due Date|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND @Clients LIKE '%|' + [ams].[CPIClient] + '|%')
				OR ( @ClientOp = 'neq' AND ([ams].[CPIClient] IS NULL OR @Clients NOT LIKE '%|' + [ams].[CPIClient] + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')
				OR ( @ClientOp = 'neq' AND ([cl].ClientName IS NULL OR @ClientNames NOT LIKE '%|' + [cl].ClientName + '|%')) )
		AND (@Agents IS NULL OR @Agents LIKE '%|' + [ams].CPIAgent + '|%')
		AND (@AgentNames IS NULL OR @AgentNames LIKE '%|' + [ag].AgentName + '|%')
		AND (@Agent IS NULL OR [ams].CPIAgent LIKE @Agent)
		AND (@AgentName IS NULL OR [ag].AgentName LIKE @AgentName)
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ams].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ams].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].[Country]
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].[Country]
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [ams].CPIAttorney + '|%')
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a].AttorneyName + '|%')
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Owners IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE @Owners LIKE '%|' + [o].[Owner] + '|%'
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND 'AMS Annuity Due' LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND 'AMS Annuity Due' NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND 'AMS Annuity Due' LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND 'AMS Annuity Due' NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND [ams].[CPIClient] LIKE @Client)
				OR ( @ClientOp = 'neq' AND ([ams].[CPIClient] IS NULL OR [ams].[CPIClient] NOT LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND [cl].ClientName LIKE @ClientName)
				OR ( @ClientOp = 'neq' AND ([cl].ClientName IS NULL OR [cl].ClientName NOT LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND [ams].CPIAttorney LIKE @Attorney)
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND [a].AttorneyName LIKE @AttorneyName)
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE [o].[Owner] LIKE @Owner
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE [o].[OwnerName] LIKE @OwnerName
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
	  AND (@DeDocketInstructionOnly = 0)
	  And (@RespOfficeA_IsOn = 0 Or [ams].[CPIClientCode] IN (Select RespOffice From @RespOfficeFilterA))
	  And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([cl].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ams].CPIAgent In (Select Agent From tblAgent WITH (NOLOCK) Where AgentID in (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([a].AttorneyID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))
	
	If @PrintImage <> 0 AND @PrintImageDetail<>0
	BEGIN
		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.AppId
		FROM @tempAD t
		INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'P'
		INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.InvId
		FROM @tempAD t
		INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'I'
		INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.TmkId
		FROM @tempAD t
		INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'T'
		INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.MatId
		FROM @tempAD t
		INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'G'
		INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]

		INSERT INTO @tempCase([SysSrc], [Id])
		SELECT Distinct t.SysSrc, ad.DMSId
		FROM @tempAD t
		INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON t.DDId = dd.DDId AND t.SysSrc = 'D'
		INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	END

	DECLARE @IsPatCtryAppTitle_ON AS bit
	SET @IsPatCtryAppTitle_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppTitle_ON') ) = 'YES') THEN 1 ELSE 0 END


	DECLARE @IsPatCtryAppInventor_ON AS bit
	SET @IsPatCtryAppInventor_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppInventor_ON') ) = 'YES') THEN 1 ELSE 0 END


		IF (@SortOrder = 2)
				select MAX(DATA_OrderOfEntry) OVER(PARTITION BY [Attorney], [SysSrc], [DDId]) AS DATA_MaxOrderOfEntry, *
				from
				(select ROW_NUMBER() OVER(PARTITION BY [DueDateMain].[Attorney], [SysSrc], [DDId] ORDER BY [DueDateMain].[Attorney] ASC, [DueDateMain].[DueDate]
						, [CaseNumber], [Country], [SubCase]
						, Img_LinkId desc, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
				from (
				SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'P') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, ca.TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)					   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767), ISNULL([ca].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767), ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767), ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, [ca].[RespOffice]	
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [ca].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=ca.AppId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM  @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'P'
			LEFT JOIN dbo.tblPatDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					WHERE ( 
								([i].[Attorney1ID] IS NULL OR [i].[Attorney1ID] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '') 
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ar].[Attorney] IS NOT NULL AND [ar].[Attorney] <> '') 
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )
				
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[Attorney] IS NOT NULL AND [ddatty].[Attorney] <> '') 
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a1].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a2].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a3].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]
			UNION
			SELECT TOP 100 PERCENT 
				[i].[InvId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], '' AS Country, '' AS SubCase
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'I') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, '' AS [Status]
				, [i].[InvTitle] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, '' AS AppNumber, '' AS FilDate
				, '' AS PatNumber, '' AS IssDate
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, '' AS TrackOne
				, '' AS Agent
				, '' AS AgentName
				, [Inventors] =		LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									FROM [tblPatInventor] [ir] WITH (NOLOCK)
									INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									WHERE [il].[InvId] = [i].[InvId]
									ORDER BY [il].[OrderOfEntry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([i].[Remarks],''), 32767), ISNULL([i].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767), ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767), ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, '' AS CaseNumberSubCase
				, [i].[RespOffice]	
				, ClientRef = [i].[ClientRef]
				, '' AS CaseType
				, '' AS CaseNumbercountrySubCase
				, '' AS OldCaseNumber
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=i.InvId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateInvDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM  @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'I'
			LEFT JOIN dbo.tblPatDueDateInvDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
					WHERE ( 
								([i].[Attorney1ID] IS NULL OR [i].[Attorney1ID] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '') 
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ar].[Attorney] IS NOT NULL AND [ar].[Attorney] <> '') 
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )
				
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[Attorney] IS NOT NULL AND [ddatty].[Attorney] <> '') 
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a1].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a2].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a3].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'I'
					INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ad].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		
			UNION
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'T') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767), dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767), dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767), dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, [t].[RespOffice]
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [t].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.TmkId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK)  ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'T'
			LEFT JOIN dbo.tblTmkDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					WHERE ( 
								([t].[Attorney1ID] IS NULL OR [t].[Attorney1ID] = '') 
							AND ([t].[Attorney2ID] IS NULL OR [t].[Attorney2ID] = '') 
							AND ([t].[Attorney3ID] IS NULL OR [t].[Attorney3ID] = '') 
							AND ([t].[Attorney4ID] IS NULL OR [t].[Attorney4ID] = '') 
							AND ([t].[Attorney5ID] IS NULL OR [t].[Attorney5ID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '')
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '')  
						)
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ar].[Attorney] IS NOT NULL AND [ar].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[Attorney] IS NOT NULL AND [ddatty].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a1].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a2].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a3].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'T'
					INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK)  ON [t].[TmkId] = [ad].[TmkId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId] 
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		
			
			UNION
			SELECT TOP 100 PERCENT
				[g].[MatId] 
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], dbo.fnGetGMMatterCountries([g].[MatId],0) AS [Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'G') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, dbo.fnGetGMMatterCountries([g].[MatId],1) AS [CountryName]
				, [g].[MatterStatus] AS [Status]
				, [g].[MatterTitle] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, '' AS [AppNumber], [g].[EffectiveOpenDate] AS [FilDate]
				, '' AS [PatNumber], [g].[TerminationEndDate] AS [IssDate]
				, '' as [Attorney1], '' as [Attorney2], '' as [Attorney3], '' as Attorney4, '' as Attorney5, dbo.fnGetGMMatterAttorneys([g].[MatId],0) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = g.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = g.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([g].[Remarks],''), 32767),ISNULL([g].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, ' Title: ' AS [Type]	--ISNULL([g].[MatterType],'') + ' Title: ' AS [Type]
				, ISNULL([ua].[Attorney],'') AS [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[CaseNumber] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, [g].[RespOffice]
				, [g].[ClientRef]
				, isnull([g].[MatterType],'') as [CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + isnull(' ' + [ad].[SubCase], '')
				,[g].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=g.MatId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD  [temp1]
			INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'G'
			LEFT JOIN dbo.tblGMDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
			LEFT JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], ISNULL([a].[Attorney],'') AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'G'
					INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [ad].[ActID] = [dd].[ActID] 
					INNER JOIN [dbo].[tblGMMatterAttorney] [ga] WITH (NOLOCK) ON [ga].[MatID] = [ad].[MatID] 
					Left Join tblAttorney a  WITH (NOLOCK) on ga.AttorneyID= a.AttorneyID
					WHERE 
					(@Attorneys IS NULL OR @Attorneys LIKE '%|' + [a].[Attorney] + '|%')
					AND (@AttorneyNames IS NULL OR @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%')
					AND (@Attorney IS NULL OR [a].[Attorney] LIKE @Attorney)
					AND (@AttorneyName IS NULL OR [a].[AttorneyName] LIKE @AttorneyName)

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a].[Attorney] AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'G'
					INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					Left Join tblAttorney a  WITH (NOLOCK) on ad.ResponsibleID= a.AttorneyID
					WHERE 
							([a].[AttorneyID] IS NOT NULL AND [a].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [a].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [a].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [a].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a].[Attorney] AS [Attorney] 
					FROM @tempAD [temp]
					INNER JOIN  [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'G'
					INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
					Left Join tblAttorney a  WITH (NOLOCK) on dd.AttorneyID= a.AttorneyID
					WHERE 
							([a].[AttorneyID] IS NOT NULL AND [a].[Attorney] <> '')  
							AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [a].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [a].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [a].[AttorneyName] LIKE @AttorneyName) )
				) [ua] ON [temp1].[DDId] = [ua].[DDId] 
			cross apply ( values(
				cast(case when @IsLimitedUserG=1 Then 1
				when [g].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [g].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]
			

			UNION -- Office Action
			SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator],'' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]	--[dd].[Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],''))
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]	
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, 'L' AS [SysSrc]	--[temp1].[SysSrc]
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END 
				, [ca].[RespOffice]
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
			Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
			INNER JOIN @PL [t1] ON [dd].[PLAppId] = [t1].[PLAppId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue] = [t1].[ActionDue]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], '' AS [Attorney] 
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					WHERE 
						( 
								([i].[Attorney1ID] IS NULL OR [i].[Attorney1ID] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a1].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a2].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a3].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a4].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[PLAppId], [dd].[ActId], [a5].[Attorney] AS [Attorney]
					FROM [dbo].[tblPatInvention] [i] WITH (NOLOCK) 
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd ON [ca].[AppId] = [dd].AppId
					INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppID] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [t1].[PLAppId] = [ua].[PLAppId] AND [t1].[ActId] = [ua].[ActId]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		


			UNION -- Tmk Links
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys]  
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767),dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767),dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767),dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				, isnull([ua].[Attorney],'') as [Attorney], isnull([a].[AttorneyName],'') AS AttorneyName, ISNULL([a].[EMail],'') AS [EMail]
				, 'M' AS [SysSrc]				
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END
				, [t].[RespOffice]
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [t].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
			INNER JOIN @TL [t1] ON [dd].[TLTmkId] = [t1].[TLTmkId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue]=[t1].[ActionDue]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], '' AS [Attorney] 
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					WHERE 
						( 
								([ut].[Attorney1ID] IS NULL OR [ut].[Attorney1ID] = '') 
							AND ([ut].[Attorney2ID] IS NULL OR [ut].[Attorney2ID] = '') 
							AND ([ut].[Attorney3ID] IS NULL OR [ut].[Attorney3ID] = '')  
							AND ([ut].[Attorney4ID] IS NULL OR [ut].[Attorney4ID] = '') 
							AND ([ut].[Attorney5ID] IS NULL OR [ut].[Attorney5ID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a1].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [ut].[Attorney1ID] = [a1].[AttorneyID]
					WHERE 
							([a1].[Attorney] IS NOT NULL AND [a1].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a1].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a2].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [ut].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a3].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [ut].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a4].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [ut].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[TLTmkId], [dd].[ActId], [a5].[Attorney] AS [Attorney]
					FROM [dbo].[tblTmkTrademark] [ut]  WITH (NOLOCK)
					INNER JOIN (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd ON [ut].[TmkId] = [dd].[TmkID]
					INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue]=[t].[ActionDue]
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [ut].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [t1].[TLTmkId] = [ua].[TLTmkId] AND [t1].[ActId] = [ua].[ActId]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]		
			
			---- DMS START
			UNION
			SELECT TOP 100 PERCENT 
				[d].[DMSId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[DisclosureNumber] AS CaseNumber
				, '' AS Country, '' AS SubCase				 
				, CASE WHEN [ad].[ActionType] = [dd].[ActionDue] THEN '' ELSE [ad].[ActionType] END AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], [ar].[Attorney] as Responsible
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, [d].[DisclosureStatus] AS [Status]
				, [d].[DisclosureTitle] AS [Title]
				, [cl].[Client], [cl].[ClientName]
				, '' AS AppNumber, '' AS FilDate
				, '' AS PatNumber, '' AS IssDate				
				, [att].[Attorney] AS Attorney1, '' AS Attorney2, '' AS Attorney3, '' AS Attorney4, '' AS Attorney5		
				, [att].[Attorney] AS Attorneys				
				, 0 as TrackOne
				, Agent = ''
				, AgentName = ''
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''											   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblDMSInventor] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[DMSId] = [d].[DMSId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	 WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([d].[Remarks],''), 32767),ISNULL([d].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				,'' AS [ClassGoods]
				, 'Invention Disclosure: ' AS [Type]
				, isnull([ua].[Attorney],'') as [Attorney], [a].[AttorneyName]
				, ISNULL([a].[EMail],'') AS [EMail]
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ad].[DisclosureNumber]
				, [d].[RespOffice]
				, '' AS ClientRef
				, '' AS CaseType
				, [CaseNumbercountrySubCase] = [ad].[DisclosureNumber]
				, '' AS  [OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=d.DMSId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1] 
			INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'D'
			INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DDId], '' AS [Attorney] , '' AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [d].[DMSId] = [ad].[DMSId] 
					WHERE ( 
								([d].[AttorneyID] IS NULL OR [d].[AttorneyID] = '') 
							AND ([ad].[ResponsibleID] IS NULL OR [ad].[ResponsibleID] = '')  
							AND ([dd].[AttorneyID] IS NULL OR [dd].[AttorneyID] = '')  
						)
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ar].[Attorney] AS [Attorney], CASE WHEN @AttorneyFilterR = 0 THEN '' ELSE [ar].[EMail] END AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
                    LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
					WHERE 
							([ad].[ResponsibleID] IS NOT NULL AND [ad].[ResponsibleID] <> '')  
						AND (@Attorneys IS NULL OR (@AttorneyFilterR <> 0 AND @Attorneys LIKE '%|' + [ar].[Attorney] + '|%') )
						AND (@AttorneyNames IS NULL OR (@AttorneyFilterR <> 0 AND @AttorneyNames LIKE '%|' + [ar].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterR <> 0 AND [ar].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [ddatty].[Attorney] AS [Attorney], CASE WHEN @AttorneyFilterR = 0 THEN '' ELSE [ddatty].[EMail] END AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
                    LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
					WHERE 
							([ddatty].[AttorneyID] IS NOT NULL AND [ddatty].[AttorneyID] <> '')  
						AND (@Attorneys IS NULL OR (@AttorneyFilterD <> 0 AND @Attorneys LIKE '%|' + [ddatty].[Attorney] + '|%') )
						AND (@AttorneyNames IS NULL OR (@AttorneyFilterD <> 0 AND @AttorneyNames LIKE '%|' + [ddatty].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilterD <> 0 AND [ddatty].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a].[Attorney] AS [Attorney], CASE WHEN @AttorneyFilter1 = 0 THEN '' ELSE [a].[EMail] END AS [EMail]  
					FROM @tempAD [temp] 
					INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'D'
					INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [d].[DMSId] = [ad].[DMSId] 
					LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [d].[AttorneyID] = [a].[AttorneyID]
					WHERE 
							([a].[Attorney] IS NOT NULL AND [a].[Attorney] <> '')
						AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [a].[Attorney] + '|%') )	
						AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [a].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId] 
			--cross apply ( values(
			--	cast(case when [d].[RespOffice] In (Select RespOffice From @RespOfficeFilterD where RoleId='Limited')  then 1 else 0 end as bit)
			--	) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [d].[ClientID] = [cl].[ClientID]		
			LEFT JOIN [dbo].[tblAttorney] [att] WITH (NOLOCK) ON [d].[AttorneyID] = [att].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a]  WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]
			
			UNION -- AMS Due Dates
			SELECT TOP 100 PERCENT 
				  [ams].[AnnID] AS [Id]
				, [dd].[DueID] AS [ActId], [dd].[DueID] AS [DDId]
				, [ams].[CaseNumber], [ams].[Country], [ams].[SubCase]
				, '' AS [ActionType2]
				, 'AMS Annuity Due' AS [ActionType], [dd].[AnnuityDueDate] AS [BaseDate]		--[dd].[PaymentType] AS [ActionType]
				, 'AMS Annuity Due' AS [ActionDue], [dd].[AnnuityDueDate] AS [DueDate], 'Due Date' AS [Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[CPIPaymentDate] AS [DateTaken], '' AS [Responsible]	--[dd].[PaymentType] AS [ActionDue]
				, null AS FinalDate
				, '#ffffff' AS IndicatorColor
				, [c].[CountryName]
				, [ams].[CPIStatus] AS [Status]		--[ca].[ApplicationStatus]
				, CASE WHEN [ca].[AppId] is null THEN [ams].[CPITitle]	
						WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				--[i].[Client], [cl].[ClientName]
				, [ams].[CPIClient] as [Client], [cl].[ClientName]
				, [ams].[CPIAppNo] AS [AppNumber], [ams].[CPIFilDate] AS [FilDate]
				, [ams].[CPIPatNo] AS [PatNumber], [ams].[CPIIssDate] AS [IssDate]
				--, [i].[Attorney1], [i].[Attorney2], [i].[Attorney3], dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, [ams].[CPIAttorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = ISNULL((select Agent from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, AgentName = ISNULL((select AgentName from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
										
										WHEN [ca].[AppId] is null THEN [ams].[CPIInventors]	
											WHEN @IsPatCtryAppInventor_ON <> 0 THEN
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[AppId] = [ca].[AppId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
											ELSE 
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[InvId] = [i].[InvId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
											  
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ams].[Remarks],''), 32767),ISNULL([ams].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'AMS: ' AS [Type] 
				, isnull([ua].[Attorney],'') as [Attorney], [a].[AttorneyName], ISNULL([a].[EMail],'') AS [EMail]
					--, CASE	WHEN [a].[EMail] >'' and [a].[StaffEmail] >'' THEN  
					--		ISNULL([a].[EMail],'') + '; ' + ISNULL([a].[StaffEmail],'')
					--	ELSE 
					--		ISNULL([a].[EMail],'') 
				 -- END
				 -- AS [EMail]
				 ---------------
				, [temp1].[SysSrc]
				, [CaseNumberSubCase] = [ams].[CaseNumber] + ',' + [ams].[Country] + CASE WHEN ISNULL([ams].[SubCase],'') = '' THEN '' ELSE ',' + [ams].[SubCase] END
				, [ams].[CPIClientCode]	AS [RespOffice]			--[ca].[RespOffice]
				, [ams].[ClientRef]
				, [ams].[CPICaseType] AS [CaseType]
				, [CaseNumbercountrySubCase] = [ams].[CaseNumber] + ' ' + [ams].[Country] + isnull(' ' + [ams].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = ''
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM  @tempAD [temp1]
			INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [dd].[DueID] = [temp1].[DDId] AND [temp1].[SysSrc] = 'A'
			INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND 
										[ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase]
			LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			--LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[Client] = [cl].[Client]
			--LEFT JOIN [dbo].[tblOwner] [o] WITH (NOLOCK) ON [ca].[AppOwner] = [o].[Owner]
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].[Client]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			--LEFT JOIN [dbo].[tblOwner] [o] WITH (NOLOCK) ON [ca].[AppOwner] = [o].[Owner]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ams].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]		--ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
			cross apply ( values(
				cast(case  when @IsLimitedUserA=1 Then 1
				when [ams].[CPIClientCode] In (Select RespOffice From @RespOfficeFilterA where RoleId='Limited')  then 1 else 0 end as bit)
				--cast(case when @isLimitedUserA <> 0 or @ROLimitedRolesA Like '%|' + [ams].[CPIClientCode] + '|%'  then 1 else 0 end as bit)	--[ca].[RespOffice]
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			INNER JOIN 
				(SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], '' AS [Attorney] 
					FROM [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK)  ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId]
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					WHERE (  
								([ams].[CPIAttorney] IS NULL OR [ams].[CPIAttorney] = '') 
							AND ([i].[Attorney2ID] IS NULL OR [i].[Attorney2ID] = '') 
							AND ([i].[Attorney3ID] IS NULL OR [i].[Attorney3ID] = '') 
							AND ([i].[Attorney4ID] IS NULL OR [i].[Attorney4ID] = '') 
							AND ([i].[Attorney5ID] IS NULL OR [i].[Attorney5ID] = '') 
						 )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], [ams].[CPIAttorney] AS [Attorney]
					FROM  [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)  
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [ams].[CPIAttorney] = [a1].[Attorney]
					WHERE 
						([ams].[CPIAttorney] IS NOT NULL AND [ams].[CPIAttorney] <> '')
						--todo: change to attorney code
						AND (@Attorneys IS NULL OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [ams].[CPIAttorney] + '|%') ) --@Attorneys LIKE '%|' + [ams].[CPIAttorney] + '|%'
						AND (@AttorneyNames IS NULL OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a1].[AttorneyName] + '|%') )
						AND (@Attorney IS NULL OR (@AttorneyFilter1 <> 0 AND [ams].[CPIAttorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter1 <> 0 AND [a1].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], [a2].[Attorney] AS [Attorney]
					FROM  [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)  
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId] 
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
					WHERE 
							([a2].[Attorney] IS NOT NULL AND [a2].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter2 <> 0 AND @Attorneys LIKE '%|' + [a2].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter2 <> 0 AND @AttorneyNames LIKE '%|' + [a2].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter2 <> 0 AND [a2].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DueID] AS [DDId], [a3].[Attorney] AS [Attorney]
					FROM  [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK)  
					LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[CaseNumber] = [ams].[CaseNumber] AND [ca].[Country] = [ams].[Country] AND [ca].[SubCase] = [ams].[SubCase]
					LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvID] = [ca].[InvId] 
					INNER JOIN [dbo].[tblAMSDue] [dd] WITH (NOLOCK) ON [ams].[AnnID] = [dd].[AnnID]
					INNER JOIN @tempAD [temp] ON [dd].[DueID] = [temp].[DDId] AND [temp].[SysSrc] = 'A'
					LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
					WHERE 
							([a3].[Attorney] IS NOT NULL AND [a3].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter3 <> 0 AND @Attorneys LIKE '%|' + [a3].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter3 <> 0 AND @AttorneyNames LIKE '%|' + [a3].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter3 <> 0 AND [a3].[AttorneyName] LIKE @AttorneyName) )
				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a4].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
					WHERE 
							([a4].[Attorney] IS NOT NULL AND [a4].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter4 <> 0 AND @Attorneys LIKE '%|' + [a4].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter4 <> 0 AND @AttorneyNames LIKE '%|' + [a4].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter4 <> 0 AND [a4].[AttorneyName] LIKE @AttorneyName) )

				UNION 
				SELECT TOP 100 PERCENT [dd].[DDId], [a5].[Attorney] AS [Attorney]
					FROM @tempAD [temp]
					INNER JOIN [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp].[DDId] AND [temp].[SysSrc] = 'P'
					INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [ad].[ActId] = [dd].[ActId]
					INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ad].[AppId]
					INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK)  ON [i].[InvID] = [ca].[InvId] 
					LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
					WHERE 
							([a5].[Attorney] IS NOT NULL AND [a5].[Attorney] <> '')
							AND (@Attorneys IS NULL OR (@AttorneyFilter5 <> 0 AND @Attorneys LIKE '%|' + [a5].[Attorney] + '|%') )
							AND (@AttorneyNames IS NULL OR (@AttorneyFilter5 <> 0 AND @AttorneyNames LIKE '%|' + [a5].[AttorneyName] + '|%') )
							AND (@Attorney IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[Attorney] LIKE @Attorney) )
							AND (@AttorneyName IS NULL OR (@AttorneyFilter5 <> 0 AND [a5].[AttorneyName] LIKE @AttorneyName) )
				) [ua]  ON [temp1].[DDId] = [ua].[DDId] 
			LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ua].[Attorney] = [a].[Attorney]	
			) AS DueDateMain

			LEFT OUTER JOIN
		(

		SELECT DATA_ID = CASE WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
							 ELSE ''
					END,
				DATA_Sys = CASE WHEN [Img_SysSrc] IS NOT null THEN [Img_SysSrc]
							 ELSE ''
					END
					, * FROM
		(
		SELECT * FROM
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='I' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		
		) AS ImagesSource
		) AS Images 
		) AS SubTable ON SubTable.DATA_Sys = DueDateMain.SysSrc AND SubTable.DATA_ID = DueDateMain.Id
		--ORDER BY [Attorney], [DueDate]
		) AS DataTable

		ELSE	

			-- 1 DueDates
			select MAX(DATA_OrderOfEntry) OVER(PARTITION BY [Attorney], [SysSrc], [DDId]) AS DATA_MaxOrderOfEntry, *
				from
			(select ROW_NUMBER() OVER(PARTITION BY [DueDateMain].[Sort], [SysSrc], [DDId] ORDER BY [DueDateMain].[Sort] ASC, [DueDateMain].[DueDate]
						, [CaseNumber], [Country], [SubCase]
						, Img_LinkId desc, Img_OrderOfEntry) AS DATA_OrderOfEntry, *
			from (
			select *
			from (
			SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'P') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, ca.TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)						   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, ISNULL([ca].[RespOffice],'') AS RespOffice
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [ca].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=ca.AppId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDate] [dd]  WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'P'
			LEFT JOIN dbo.tblPatDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]

			UNION
			SELECT TOP 100 PERCENT 
				[i].[InvId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], '' AS Country, '' AS SubCase
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'I') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, '' AS [Status]
				, [i].[InvTitle] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, '' AS [AppNumber], '' AS [FilDate]
				, '' AS [PatNumber], '' AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, '' AS TrackOne
				, '' AS Agent
				, '' AS AgentName
				, [Inventors] = LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									FROM [tblPatInventor] [ir] WITH (NOLOCK)
									INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									WHERE [il].[InvId] = [i].[InvId]
									ORDER BY [il].[OrderOfEntry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([i].[Remarks],''), 32767),ISNULL([i].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, '' AS [CaseNumberSubCase]
				, ISNULL([i].[RespOffice],'') AS RespOffice
				, ClientRef = [i].[ClientRef]
				, '' AS CaseType
				, '' AS CaseNumbercountrySubCase
				, '' AS OldCaseNumber
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=i.InvId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblPatDueDateInvDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblPatDueDateInv] [dd]  WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'I'
			LEFT JOIN dbo.tblPatDueDateInvDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]

			UNION
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], [ad].[Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'T') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767), dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767), dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767), dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ad].[CaseNumber] + ',' + [ad].[Country] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, ISNULL([t].[RespOffice],'') AS RespOffice
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + ' ' + [ad].[Country] + isnull(' ' + [ad].[SubCase], '')
				, [t].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.TmkId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'T'
			LEFT JOIN dbo.tblTmkDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			
			UNION
			SELECT TOP 100 PERCENT
				[g].[MatId] 
				, [dd].[ActId], [dd].[DDId]
				, [ad].[CaseNumber], dbo.fnGetGMMatterCountries([g].[MatId],0) AS [Country], [ad].[SubCase]
				, [ad].[ActionType] AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, dbo.fnSysGetFinalDate([ad].[ActId], 'G') AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, dbo.fnGetGMMatterCountries([g].[MatId],1) AS [CountryName]
				, [g].[MatterStatus] AS [Status]
				, [g].[MatterTitle] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, '' AS [AppNumber], [g].[EffectiveOpenDate] AS [FilDate]
				, '' AS [PatNumber], [g].[TerminationEndDate] AS [IssDate]
				, '' as [Attorney1], '' as [Attorney2], '' as [Attorney3], '' as Attorney4, '' as Attorney5, dbo.fnGetGMMatterAttorneys([g].[MatId],0) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = g.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = g.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([g].[Remarks],''), 32767),ISNULL([g].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, ISNULL([g].[MatterType],'') + ' Title: ' AS [Type]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ad].[CaseNumber] + CASE WHEN ISNULL([ad].[SubCase],'') = '' THEN '' ELSE ',' + [ad].[SubCase] END
				, ISNULL([g].[RespOffice],'') AS RespOffice
				, [g].[ClientRef]
				, [CaseType] = ''
				, [CaseNumbercountrySubCase] = [ad].[CaseNumber] + isnull(' ' + [ad].[SubCase], '')
				, [g].[OldCaseNumber]
				, Instructions.Instruction, Instructions.InstructedBy, Instructions.InstructionDate, Instructions.Remarks as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=g.MatId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1]
			INNER JOIN [dbo].[tblGMDueDate] [dd] WITH (NOLOCK)  ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'G'
			LEFT JOIN dbo.tblGMDueDateDeDocket Instructions WITH (NOLOCK) ON Instructions.Instruction is not null AND Instructions.DDId = dd.DDId AND Instructions.InstructionCompleted<>1
			INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
			cross apply ( values(
				cast(case when @IsLimitedUserG=1 Then 1
				when [g].[RespOffice] in (Select RespOffice From @RespOfficeFilterG Where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [g].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]	
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]
			
			UNION -- Office Action
			SELECT TOP 100 PERCENT 
				[ca].[AppId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]	--[dd].[Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [ca].[ApplicationStatus] AS [Status]
				, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ca].[AppNumber], [ca].[FilDate]
				, [ca].[PatNumber], [ca].[IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys]  
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = ca.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = ca.AgentID)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
									WHEN @IsPatCtryAppInventor_ON <> 0 THEN
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[AppId] = [ca].[AppId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)					   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[InvId] = [i].[InvId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ca].[Remarks],''), 32767),ISNULL([ca].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]	
				, '' AS [ClassGoods]
				, 'Title: ' AS [Type] 
				--, [ua].[Attorney], [a].[AttorneyName], ISNULL([a].[EMail],'') AS [EMail]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, 'L' AS [SysSrc]	--[temp1].[SysSrc]				
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END
				, ISNULL([ca].[RespOffice],'') AS RespOffice
				, ClientRef = Case When @ClientRefOnCtryApp = 1 Then [ca].[AppClientRef] Else [i].[ClientRef] End	
				, [ca].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
						Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
						) AS dd
			INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId]
			cross apply ( values(
				cast(case  when @IsLimitedUserP=1 Then 1
				when [ca].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)
			INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
			INNER JOIN @PL [t1] ON [dd].[PLAppId] = [t1].[PLAppId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue] = [t1].[ActionDue]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			
			
			UNION	-- Tmk Links
			SELECT TOP 100 PERCENT 
				[t].[TmkId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [dd].[CaseNumber], [dd].[Country], [dd].[SubCase]
				--, CASE WHEN [ad].[ActionType] = [dd].[ActionDue] THEN '' ELSE [ad].[ActionType] END AS [ActionType2]
				, [dd].[ActionType] AS [ActionType2]
				, [dd].[ActionType], [dd].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName, [dd].[DateTaken], '' AS [Responsible]
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, [c].[CountryName]
				, [t].[TrademarkStatus] AS [Status]
				, [t].[TrademarkName] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [t].[AppNumber], [t].[FilDate]
				, [t].[RegNumber] AS [PatNumber], [t].[RegDate] AS [IssDate]
				, [a1].[Attorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnTmkGetAttorneys([t].[TmkId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = (select Agent from tblAgent agt where agt.AgentID = t.AgentID)
				, AgentName = (select AgentName from tblAgent agt where agt.AgentID = t.AgentID)
				, '' AS [Inventors]
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([t].[Remarks],''), 32767),ISNULL([t].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, [ClassGoods] = CASE When @PrintGoods='1' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClass([t].[TmkId], ';'), 32767), dbo.fnTmkGetClass([t].[TmkId], ';')) 
								When @PrintGoods='2' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetGoods([t].[TmkId], ';'), 32767), dbo.fnTmkGetGoods([t].[TmkId], ';'))
								When @PrintGoods='3' Then IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([t].[TmkId]), 32767), dbo.fnTmkGetClassGoods([t].[TmkId]))
								Else ''
								END
				, 'Trademark: ' AS [Type]
				--, [ua].[Attorney], [a].[AttorneyName], ISNULL([a].[EMail],'') AS [EMail]
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, 'M' AS [SysSrc]				
				, [CaseNumberSubCase] = [dd].[CaseNumber] + ',' + [dd].[Country] + CASE WHEN ISNULL([dd].[SubCase],'') = '' THEN '' ELSE ',' + [dd].[SubCase] END
				, [t].[RespOffice]
				, [t].[ClientRef]
				, [t].[CaseType]
				, [CaseNumbercountrySubCase] = [dd].[CaseNumber] + ' ' + [dd].[Country] + isnull(' ' + [dd].[SubCase], '')
				, [t].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, '' AS [Documents]
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblTmkLicensee l WITH (NOLOCK) Where l.TmkId= t.TmkId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM (
					Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
			cross apply ( values(
				cast(case when @IsLimitedUserT=1 Then 1
				when [t].[RespOffice] in (Select RespOffice From @RespOfficeFilterT where RoleId='Limited') then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [t].[ClientID] = [cl].[ClientID]
			INNER JOIN [dbo].[tblTmkCountry] [c] WITH (NOLOCK) ON [t].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
			INNER JOIN @TL [t1] ON [dd].[TLTmkId] = [t1].[TLTmkId] AND [dd].[ActId] = [t1].[ActId] AND [dd].[ActionDue]=[t1].[ActionDue]
			LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [t].[Attorney1ID] = [a1].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [t].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [t].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [t].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [t].[Attorney5ID] = [a5].[AttorneyID]

			UNION
			SELECT TOP 100 PERCENT 
				[d].[DMSId] AS [Id]
				, [dd].[ActId], [dd].[DDId]
				, [ad].[DisclosureNumber] AS CaseNumber, '' AS Country, '' AS SubCase
				, CASE WHEN [ad].[ActionType] = [dd].[ActionDue] THEN '' ELSE [ad].[ActionType] END AS [ActionType2]
				, [ad].[ActionType], [ad].[BaseDate]
				, [dd].[ActionDue], [dd].[DueDate], [dd].[Indicator], [ddatty].Attorney AS DueDateAttorney, [ddatty].AttorneyName AS DueDateAttorneyName, [dd].[DateTaken], ISNULL([ar].[Attorney],'') as Responsible
				, null AS FinalDate
				, ISNULL(ic.value, '#ffffff') AS IndicatorColor
				, '' AS CountryName
				, [d].[DisclosureStatus] AS [Status]
				, [d].[DisclosureTitle] AS [Title]
				, [cl].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, '' AS AppNumber, null AS FilDate
				, '' AS PatNumber, null AS IssDate
				, [att].[Attorney] AS Attorney1, '' AS Attorney2, '' AS Attorney3, '' AS Attorney4, '' AS Attorney5, [att].[Attorney] AS [Attorneys] 
				, 0 as TrackOne
				, Agent = ''
				, AgentName = ''
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''											   
									ELSE 
									   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
									   FROM [tblPatInventor] [ir] WITH (NOLOCK)
									   INNER JOIN [tblDMSInventor] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
									   WHERE [il].[DMSId] = [d].[DMSId]
									   ORDER BY [il].[OrderOfEntry]
									   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([d].[Remarks],''), 32767),ISNULL([d].[Remarks],'')) 
				  END AS [CaseRemarks]
				, CASE	WHEN @PrintActionDueRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],'')) 
				  END AS [ActionDueRemarks]
				, CASE	WHEN @PrintDueDateRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([dd].[Remarks],''), 32767),ISNULL([dd].[Remarks],'')) 
				  END AS [DueDateRemarks]
				, '' AS [ClassGoods]
				, 'Invention Disclosure: ' AS [Type]				
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, 'D' AS [SysSrc]				
				, [CaseNumberSubCase] = [ad].[DisclosureNumber] 
				, [d].[RespOffice]
				, '' AS [ClientRef]
				, '' AS [CaseType]
				, [CaseNumbercountrySubCase] = [ad].[DisclosureNumber]
				, '' AS  [OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [doc].[DocName] AS Img_ImageTitle
								FROM tblDocFolder [fd] WITH (NOLOCK)
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0) AND fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=d.DMSId
								) AS img
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
				, Licensed = Convert(bit, 0)
				, Delegated = Convert(bit, Case When Exists(SELECT 1 FROM tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId= dd.DDId) Then 1 Else 0 End)
			FROM @tempAD [temp1] 
			INNER JOIN [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) ON [dd].[DDId] = [temp1].[DDId] AND [temp1].[SysSrc] = 'D'
			INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
			--cross apply ( values(
			--	cast(case when [d].[RespOffice] In (Select RespOffice From @RespOfficeFilterD where RoleId='Limited')  then 1 else 0 end as bit)
			--	) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
			LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [d].[ClientID] = [cl].[ClientID]
			LEFT JOIN [dbo].[tblOwner] [o] WITH (NOLOCK) ON [d].[OwnerID] = [o].[OwnerID]		
			LEFT JOIN [dbo].[tblAttorney] [att] WITH (NOLOCK) ON [d].[AttorneyID] = [att].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ar] WITH (NOLOCK) ON [ad].[ResponsibleID] = [ar].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [ddatty] WITH (NOLOCK) ON [dd].[AttorneyID] = [ddatty].[AttorneyID]

			UNION -- AMS annuity due dates
			SELECT TOP 100 PERCENT 
				  [ams].[annid] AS [Id]
				, [dd].[DueID] AS [ActId], [dd].[DueID] AS [DDId]
				, [ams].[CaseNumber], [ams].[Country], [ams].[SubCase]
				, '' AS [ActionType2]
				--, 'AMS Annuity Due' AS [ActionType], [dd].[AnnuityDueDate] AS [BaseDate]		--[dd].[PaymentType] AS [ActionType]
				, 'AMS Annuity Due'  AS [ActionType], [dd].[AnnuityDueDate] AS [BaseDate]
				, 'AMS Annuity Due' AS [ActionDue], [dd].[AnnuityDueDate] AS [DueDate]
				, 'Due Date' AS [Indicator], '' AS DueDateAttorney, '' AS DueDateAttorneyName
				, [dd].[CPIPaymentDate] AS [DateTaken], '' AS [Responsible]	--[dd].[PaymentType] AS [ActionDue]
				, null AS FinalDate
				, '#ffffff' AS IndicatorColor
				, [c].[CountryName]
				, [ams].[CPIStatus] AS [Status]	--[ca].[ApplicationStatus]
				--, CASE WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				, CASE WHEN [ca].[AppID] is null  THEN [ams].[CPITitle]	
						WHEN @IsPatCtryAppTitle_ON <> 0 THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
				--, [i].[Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ams].[CPIClient] as [Client], isnull([cl].[ClientName],'') as [ClientName]
				, [ams].[CPIAppNo] AS [AppNumber], [ams].[CPIFilDate] AS [FilDate]
				, [ams].[CPIPatNo] AS [PatNumber], [ams].[CPIIssDate] AS [IssDate]
				--, [i].[Attorney1], [i].[Attorney2], [i].[Attorney3], dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, [ams].[CPIAttorney] as Attorney1, [a2].[Attorney] as Attorney2, [a3].[Attorney] as Attorney3, [a4].[Attorney] as Attorney4, [a5].[Attorney] as Attorney5, dbo.fnPatGetAttorneys([i].[InvId]) AS [Attorneys] 
				, 0 as TrackOne
				, Agent = ISNULL((select Agent from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, AgentName = ISNULL((select AgentName from tblAgent agt where agt.AgentID = ca.AgentID), ams.CPIAgent)
				, [Inventors] = CASE 
									WHEN @PrintInventors = 0 THEN ''
										WHEN [ca].[AppId] is null THEN [ams].[CPIInventors]
											WHEN @IsPatCtryAppInventor_ON <> 0 THEN
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[AppId] = [ca].[AppId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)					   
											ELSE 
											   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
											   FROM [tblPatInventor] [ir] WITH (NOLOCK)
											   INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
											   WHERE [il].[InvId] = [i].[InvId]
											   ORDER BY [il].[OrderOfEntry]
											   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
									END
				, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL 
						WHEN @PrintRemarks = 0 THEN ''						
						ELSE IIF(@ElementOutput=1, left(ISNULL([ams].[Remarks],''), 32767),ISNULL([ams].[Remarks],'')) 
				  END AS [CaseRemarks]
				, '' AS [ActionDueRemarks]
				, '' AS [DueDateRemarks]
				, '' AS [ClassGoods]
				--, 'Title: ' AS [Type] 
				, 'AMS: ' AS [Type] 
				, '' AS [Attorney], '' AS [AttorneyName], '' AS [EMail]
				, [temp1].[SysSrc]				
				, [CaseNumberSubCase] = [ams].[CaseNumber] + ',' + [ams].[Country] + CASE WHEN ISNULL([ams].[SubCase],'') = '' THEN '' ELSE ',' + [ams].[SubCase] END
				, [ams].[CPIClientCode]	AS [RespOffice]		--[ca].[RespOffice]
				, [ams].[ClientRef]
				, [ams].[CPICaseType]		--[ca].[CaseType]
				, [CaseNumbercountrySubCase] = [ams].[CaseNumber] + ' ' + [ams].[Country] + isnull(' ' + [ams].[SubCase], '')
				, [ca].[OldCaseNumber]
				, '' as Instruction, '' as InstructedBy, null as InstructionDate, '' as InstructionRemarks
				, [Documents] = ''
				, Licensed = Convert(bit, Case When Exists(SELECT 1 FROM tblPatLicensee l WITH (NOLOCK) Where l.AppId= ca.AppId) Then 1 Else 0 End)
				, Delegated = Convert(bit, 0)
			FROM [dbo].[tblAMSDue] [dd] WITH (NOLOCK)
			--INNER JOIN [dbo].[tblAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			--INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase]
			INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase]
			cross apply ( values(
				cast(case when @IsLimitedUserA=1 Then 1
				when [ams].[CPIClientCode] In (Select RespOffice From @RespOfficeFilterA where RoleId='Limited')  then 1 else 0 end as bit)
				) ) as xa(isLimitedUser)	
			LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
			LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].[Client]
			LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
			LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
			INNER JOIN [dbo].[tblPatCountry] [c] WITH (NOLOCK) ON [ams].[Country] = [c].[Country]
			INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]		--[ca].[ApplicationStatus]
			INNER JOIN @tempAD [temp1] ON [dd].[DueID] = [temp1].[DDId] AND [temp1].[SysSrc] = 'A'
			) AS [DueDates]
			cross apply (
				values( case when @SortOrder = 1 then convert(varchar(30), [DueDates].[DueDate], 21) else isnull([DueDates].[ClientName], '') end
				
				)
				) as SortOrder(Sort)
			) AS DueDateMain

		LEFT OUTER JOIN
		(

		SELECT DATA_ID = CASE WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
							 ELSE ''
					END,
				DATA_Sys = CASE WHEN [Img_SysSrc] IS NOT null THEN [Img_SysSrc]
							 ELSE ''
					END
					, * FROM
		(
		SELECT * FROM
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='AppId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='T' AND fd.DataKey='TmkId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='G' AND fd.DataKey='MatId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		Union
		SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.Id order by fl.FileId) - 1 as Img_OrderOfEntry, t.Id AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName, t.SysSrc AS [Img_SysSrc]
		FROM @tempCase [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='D' AND fd.DataKey='DMSId' AND fd.DataKeyValue=t.Id
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS ImagesSource
		) AS Images 
		) AS SubTable ON SubTable.DATA_Sys = DueDateMain.SysSrc AND SubTable.DATA_ID = DueDateMain.Id
		--order by [Sort], [DueDate], [CaseNumber], [Country], [SubCase]
		) AS DataTable
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                             PROCEDURE [dbo].[procWebSysDueDateListCalendar]
	(	
	@SortOrder int = 1	-- 1 Due Date, 2 Attorney, 3 Division, 4 Calendar, 5 Attorney Email
	, @ReportFormat int = 0
	, @PrintActionDueRemarks bit = 0
	, @PrintDueDateRemarks bit = 0
	, @PrintRemarks bit = 0
	, @PrintGoods varchar(1) = '0' --0 Don't Print/1 Classes Only/2 Goods Only/3 Classes and Goods
	, @PrintImage bit = 0, @PrintImageDetail bit = 0	
	, @PrintPastReminders bit = 0
	, @PrintInventors bit = 0
	, @PrintShowCriteria bit = 0
	, @DeDocketInstructionOnly bit = 0
	, @PrintSystems varchar(20) = null
	, @LayoutFormat int = 0 --0 Comprehensive/ 1 Concise
	, @FromDate datetime = null, @ToDate datetime = null
	, @IndicatorOp varchar(3) = null
	, @CountryOp varchar(3) = null
	, @Area varchar(10) = null
	, @FilterAtty varchar(20) = null
	, @ActiveSwitch varchar(1) = null -- 1 Active, 0 Inactive, '2' All
	, @ApplicationStatusesOp varchar(3) = null
	, @ApplicationStatuses varchar(max) = null
	, @CaseTypesOp varchar(3) = null
	, @CaseTypes varchar(max) = null
	, @ActionTypeOp nvarchar(3) = null
	, @ActionType varchar(max) = null
	, @ActionTypes varchar(max) = null
	, @ActionDueOp nvarchar(3) = null
	, @ActionDue varchar(max) = null
	, @ActionDues varchar(max) = null
	, @DueIndicators varchar(max) = null
	, @ClientOp nvarchar(3) = null
	, @Client varchar(max) = null
	, @Clients varchar(max) = null
	, @ClientName varchar(max) = null
	, @ClientNames varchar(max) = null
	, @Countries varchar(max) = null
	, @CountryName varchar(max) = null
	, @CountryNames varchar(max) = null
	, @Attorney varchar(max) = null
	, @Attorneys varchar(max) = null
	, @AttorneyName varchar(max) = null
	, @AttorneyNames varchar(max) = null
	, @Agent nvarchar(max) = null
	, @Agents nvarchar(max) = null
	, @AgentName nvarchar(max) = null
	, @AgentNames nvarchar(max) = null
	, @Owner varchar(max) = null
	, @Owners varchar(max) = null
	, @OwnerName varchar(max) = null
	, @OwnerNames varchar(max) = null
	, @ClassesOp nvarchar(3) = null
	, @Classes nvarchar(max) = null
	, @Class nvarchar(max) = null
	, @RespOffice varchar(max) = null
	, @RespOffices nvarchar(max) = null
	, @CaseNumber nvarchar(50) = null
	, @CaseNumbers nvarchar(max) = null
	, @Keyword nvarchar(max) = null
	, @Keywords nvarchar(max) = null
	, @DelegatedActionsOnly bit = 0
	, @DelegatedUserGroups nvarchar(max) = null
	, @InstructedBy nvarchar(max) = null
	, @InstructedBys nvarchar(max) = null
	, @OfficeAction varchar(1) = null			-- 1 yes, 0 no, 2 All
	, @TrackOne nvarchar(1) = null -- 1 Yes, 0 No, '2' All
	, @AutoDocketedActions nvarchar(1) = null -- 1 Yes, 0 No, '2' All
	, @UserID nvarchar(max) = null
)
AS

Set NoCount ON

	Declare @RecordDelimiter varchar(max)
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @EntityFilterType smallint
    Declare @EntityFilter table (EntityId int)

	--check entity filter type (1=client, 2=agent, 3=owner, 4=atty, 5=invtr)
	Select @EntityFilterType=EntityFilterType From [tblCPiUsers] WITH (NOLOCK) where Id=@UserID
	Insert Into @EntityFilter
	Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=@UserID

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
	Declare @RespOfficeT_IsOn bit
	Declare @RespOfficeG_IsOn bit
	--Declare @RespOfficeD_IsOn bit
	Declare @RespOfficeA_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	BEGIN
	SET @RespOfficeP_IsOn = 0
	SET @RespOfficeT_IsOn = 0
	SET @RespOfficeG_IsOn = 0
	--SET @RespOfficeD_IsOn = 0
	SET @RespOfficeA_IsOn = 0
	END
	ELSE
	BEGIN
	Select @RespOfficeP_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Patent'
	Select @RespOfficeT_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Trademark'
	Select @RespOfficeG_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='GeneralMatter'
	--Select @RespOfficeD_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='DMS'
	Select @RespOfficeA_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='AMS'
	END

    Declare @RespOfficeFilterP table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterT table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterG table (RespOffice varchar(10), RoleId varchar(450))
	--Declare @RespOfficeFilterD table (RespOffice varchar(10), RoleId varchar(450))
	Declare @RespOfficeFilterA table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeP_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterP Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent'
	End

	If @RespOfficeT_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterT Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark'
	End

	If @RespOfficeG_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterG Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter'
	End

	--If @RespOfficeD_IsOn = 1
	--Begin
	--Insert Into @RespOfficeFilterD Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='DMS'
	--End

	If @RespOfficeA_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterA Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='AMS'
	End

	Declare @IsLimitedUserP bit

	if @RespOfficeP_IsOn = 0
	set @IsLimitedUserP = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserP = 0

	Declare @IsLimitedUserT bit

	if @RespOfficeT_IsOn = 0
	set @IsLimitedUserT = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserT = 0

	Declare @IsLimitedUserG bit

	if @RespOfficeG_IsOn = 0
	set @IsLimitedUserG = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserG = 0

	Declare @IsLimitedUserA bit

	if @RespOfficeA_IsOn = 0
	set @IsLimitedUserA = CASE WHEN Exists (Select 1 From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='AMS' AND RoleId='Limited') THEN 1 ELSE 0 END
	ELSE
	SET @IsLimitedUserA = 0

    -- for inventor entity filter
	declare @InventorsEntityTable table (Appid int primary key, DMSId int)
	if @EntityFilterType = 5
	begin
		insert into @InventorsEntityTable (AppId, DMSId)
		Select distinct AppId, DMSId FROM
		(Select t1.AppId, null AS DMSId
		From tblPatInventorApp t1 WITH (NOLOCK)
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select AppId, null AS DMSId
		From tblPatInventorInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select null AS AppId, t2.DMSId
		From tblDMSInventor t1 WITH (NOLOCK) Inner Join tblDMSDisclosure t2 WITH (NOLOCK) On t1.DMSId=t2.DMSId
		Where  t1.InventorID in (Select EntityId From @EntityFilter)) UnionInventorsEntityTable
	end

	-- for reviewer entity filter
    declare @ReviewersEntityTable table (DMSId int primary key)
    if @EntityFilterType = 6 
    begin

            --Get clientID/OwnerID from tblDMSEntityReviewer first
            --Link clientID/OwnerID to tblDMSDisclosure to get filtered DMSId
            --ClientID           
            insert into @ReviewersEntityTable(DMSId)
            Select dms.DMSId
            From tblDMSDisclosure dms WITH (NOLOCK)
            Left join @ReviewersEntityTable r ON dms.DMSId = r.DMSId
            Where r.DMSId IS NULL AND dms.ClientID IN (SELECT EntityId FROM tblDMSEntityReviewer WITH (NOLOCK)
                                                    WHERE EntityType = 1 AND ReviewerId IN (SELECT EntityId from @EntityFilter))
            --OwnerID            
            insert into @ReviewersEntityTable(DMSId)
            Select dms.DMSId
            From tblDMSDisclosure dms WITH (NOLOCK)
            Left join @ReviewersEntityTable r ON dms.DMSId = r.DMSId
            Where r.DMSId IS NULL AND dms.OwnerID IN (SELECT EntityId FROM tblDMSEntityReviewer  WITH (NOLOCK)
                                                    WHERE EntityType = 3 AND ReviewerId IN (SELECT EntityId from @EntityFilter))
    end

	DECLARE @PrintPatent bit
	DECLARE @PrintTrademark bit 
	DECLARE @PrintGM bit
	DECLARE @PrintOfficeAction bit
	DECLARE @PrintTmkLinksAction bit 
	DECLARE @PrintDMS bit 
	DECLARE @PrintAMS bit

	SET @PrintSystems = ',' + @PrintSystems + ','
	SET @PrintPatent = CASE WHEN @PrintSystems LIKE '%,P,%' THEN 1 ELSE 0 END
	SET @PrintTrademark = CASE WHEN @PrintSystems LIKE '%,T,%' THEN 1 ELSE 0 END
	SET @PrintGM = CASE WHEN @PrintSystems LIKE '%,G,%' THEN 1 ELSE 0 END
	SET @PrintOfficeAction = CASE WHEN @PrintSystems LIKE '%,L,%' THEN 1 ELSE 0 END
	SET @PrintTmkLinksAction = CASE WHEN @PrintSystems LIKE '%,M,%' THEN 1 ELSE 0 END
	SET @PrintDMS = CASE WHEN @PrintSystems LIKE '%,D,%' THEN 1 ELSE 0 END
	SET @PrintAMS = CASE WHEN @PrintSystems LIKE '%,A,%' THEN 1 ELSE 0 END

	DECLARE @AttorneyFilter1 bit
	DECLARE @AttorneyFilter2 bit
	DECLARE @AttorneyFilter3 bit 
	DECLARE @AttorneyFilter4 bit
	DECLARE @AttorneyFilter5 bit 
	DECLARE @AttorneyFilterR bit 
	DECLARE @AttorneyFilterD bit 

	SET @FilterAtty = ',' + @FilterAtty + ','
	SET @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%,A1,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%,A2,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%,A3,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%,A4,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%,A5,%' THEN 1 ELSE 0 END
	SET @AttorneyFilterR = CASE WHEN @FilterAtty LIKE '%,AR,%' THEN 1 ELSE 0 END
	SET @AttorneyFilterD = CASE WHEN @FilterAtty LIKE '%,AD,%' THEN 1 ELSE 0 END

	DECLARE @OwnerOnCtryApp AS bit
	SET @OwnerOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppOwner_On') ) = 'YES') THEN 1 ELSE 0 END
											
	DECLARE @ClientRefOnCtryApp AS bit
	SET @ClientRefOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppClientRef_On') ) = 'YES') THEN 1 ELSE 0 END

	SET @CaseTypesOp = ISNULL(@CaseTypesOp, 'eq')
	SET @ApplicationStatusesOp = ISNULL(@ApplicationStatusesOp, 'eq')
	SET @IndicatorOp = ISNULL(@IndicatorOp, 'eq')
	SET @CountryOp = ISNULL(@CountryOp, 'eq')
	SET @ActionTypeOp = ISNULL(@ActionTypeOp, 'eq')
	SET @ActionDueOp = ISNULL(@ActionDueOp, 'eq')
	SET @ClientOp = ISNULL(@ClientOp, 'eq')
	SET @ActiveSwitch = ISNULL(@ActiveSwitch, '2')
	SET @OfficeAction = ISNULL(@OfficeAction, '2')
	SET @TrackOne = ISNULL(@TrackOne, '2')
	SET @AutoDocketedActions = ISNULL(@AutoDocketedActions, '2')

	DECLARE @tempAD TABLE (	[SysSrc] varchar(1),
							[DDId] [int] NOT NULL
							UNIQUE CLUSTERED ([SysSrc], [DDId]) )

	DECLARE @tempCase TABLE (	[SysSrc] varchar(1),
							[Id] [int] NOT NULL
							UNIQUE CLUSTERED ([SysSrc], [Id]) )

	-- Append Patent
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'P', [dd].[DDId]
	FROM [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ad].[AppId] = [ca].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	left join (select * from dbo.tblPatDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintPatent <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ad].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [ca].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ca].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2'
				OR (@AutoDocketedActions = '0' AND NOT (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1))
				OR (@AutoDocketedActions = '1' AND (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1) ))
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

-- Append Invention
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'I', [dd].[DDId]
	FROM [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId]
	left join (select * from dbo.tblPatDueDateInvDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE ((@PrintPatent <> 0) AND EXISTS (Select 1 from tblPubOptions Where Optionkey='PMS' and OptionSubKey='IsInventionActionOn' And OptionValue in('yes','true','1')))
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL)
		AND (@RespOffice IS NULL OR [i].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [i].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [i].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [i].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblPatDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2')
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2'
				OR (@AutoDocketedActions = '0' AND NOT (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1))
				OR (@AutoDocketedActions = '1' AND (ISNULL(ad.CreatedBy,'') = 'PO' and ISNULL(ad.UpdatedBy,'') = 'PO' and ISNULL(ad.IsElectronic, 0) = 1) ))
		AND (@ApplicationStatuses IS NULL)
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL)
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL)
		AND (@AgentNames IS NULL)
		AND (@Agent IS NULL)
		AND (@AgentName IS NULL)
		AND (@Countries IS NULL)
		AND (@CountryNames IS NULL)
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL)
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeP_IsOn = 0 Or [i].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = i.InvId))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And Exists(Select 1 From tblPatInventorInv invtrFilter Where invtrFilter.InvId=i.InvId AND (InventorID in (Select EntityId From @EntityFilter))))))

-- Append Trademark
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'T', [dd].[DDId]
	FROM [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [ad].[TmkId] = [t].[TmkId]
	INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
	left join (select * from dbo.tblTmkDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintTrademark <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )		
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [ad].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [t].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [t].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [t].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [t].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblTmkDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%'))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%')))	
		AND (@Class IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class)))	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2'
						Or (@OfficeAction = '0' And ad.IsOfficeAction =  0)
						Or (@OfficeAction = '1' And ad.IsOfficeAction = 1))
		AND (@TrackOne IS NULL OR @TrackOne = '2' )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [t].[TrademarkStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [t].[TrademarkStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [t].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [t].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [t].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [t].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)  
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeT_IsOn = 0 Or [t].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([t].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([t].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = t.TmkID)) )) Or
			(@EntityFilterType = 4 And (([t].Attorney1ID In (Select EntityId From @EntityFilter)) Or([t].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
          
	-- Append GM
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'G', [dd].[DDId]
	FROM [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	INNER JOIN [dbo].[tblGMMatter] [g] WITH (NOLOCK) ON [ad].[MatId] = [g].[MatId]
	INNER JOIN [dbo].[tblGMMatterStatus] [s] WITH (NOLOCK) ON [g].[MatterStatus] = [s].[MatterStatus]
	left join (select * from dbo.tblGMDueDateDeDocket WITH (NOLOCK) where Instruction is not null) Instructions on dd.DDId=instructions.DDId
	WHERE (@PrintGM <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
							INNER JOIN [dbo].[tblGMAreaCountry] [iac] WITH (NOLOCK) ON [imc].[Country] = [iac].[Country]
							INNER JOIN [dbo].[tblGMArea] [ga] WITH (NOLOCK) ON [iac].[AreaID] = [ga].[AreaID]
							WHERE [imc].[MatId] = [g].[MatId] AND [ga].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [g].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [g].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [g].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [g].[CaseNumber] + '|%')
		AND (@Keyword IS NULL)
		AND (@Keywords IS NULL)
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblGMDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL OR Instructions.[InstructedBy] LIKE @InstructedBy)
		AND (@InstructedBys IS NULL OR @InstructedBys LIKE '%|' + Instructions.[InstructedBy] + '|%')
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch = '2'
			OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
			OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
			OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [g].[MatterStatus] + '|%')
			OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [g].[MatterStatus] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@CaseTypes IS NULL 
			OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [g].[MatterType] + '|%')
			OR ( @CaseTypesOp = 'neq' AND ([g].[MatterType] IS NULL OR @CaseTypes NOT LIKE '%|' + [g].[MatterType] + '|%')) )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [g].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%')))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%')))
		AND (@Attorneys IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%')))
		AND (@AttorneyNames IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%')))
		AND (@Owners IS NULL)
		AND (@OwnerNames IS NULL)
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName)))
		AND (@Attorney IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[Attorney] LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND [atty].[Attorney] LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND [atty].[Attorney] LIKE @Attorney)))
		AND (@AttorneyName IS NULL 
			OR (@AttorneyFilter1 <> 0 AND
				EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[AttorneyName] LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [ad].[ResponsibleID] AND [atty].[AttorneyName] LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) 
						WHERE [atty].AttorneyID = [dd].[AttorneyID] AND [atty].[AttorneyName] LIKE @AttorneyName)))
		AND (@Owner IS NULL)
		AND (@OwnerName IS NULL)
		AND (@PrintPastReminders <> 0
			OR (@PrintPastReminders = 0 
					AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
							OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND ((@DeDocketInstructionOnly = 1 AND Instructions.[Instruction] IS NOT NULL) OR (@DeDocketInstructionOnly = 0))
		And (@RespOfficeG_IsOn = 0 Or [g].[RespOffice] IN (Select RespOffice From @RespOfficeFilterG)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([g].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([g].AgentID In (Select EntityId From @EntityFilter))) 
            ))

	-- Append Patent Office
	DECLARE @PL TABLE(	[PLAppId] int, 
						[ActId] int,
						[ActionDue] nvarchar(100)
						UNIQUE CLUSTERED ([PLAppId], [ActId], [ActionDue]) 
						)

	INSERT INTO @PL
	SELECT DISTINCT [dd].[PLAppID], [dd].[ActId], [dd].[ActionDue]
	FROM (
Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
								Where t1.SearchAction In(
                                             Select src.MapSearchAction  From dbo.tblPLMapActionDueSource AS src WITH (NOLOCK)
                                                   Inner Join dbo.tblPLMapActionDocument AS doc WITH (NOLOCK) ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
                                                Where Not Exists(Select 1 From tblPLMapActionDue md WITH (NOLOCK) Where md.MapSearchAction=src.MapSearchAction and md.MapCountry=src.MapCountry and md.IncludeUpdate=1)
                                                   And doc.DocumentDescription Not In(
                                             Select frDocType.DocDesc From  dbo.tblFRIFWDocType AS frDocType WITH (NOLOCK) 
                                                  Inner Join tblFRIFWActMap mhdr WITH (NOLOCK) on mhdr.DocTypeId=frDocType.DocTypeId
                                                 Where (frDocType.IsEnabled = 1) And mhdr.IsGenAction=1 And Exists(Select 1 From tblFRIFWActMapPat mdtl WITH (NOLOCK) Where mdtl.MapHdrId=mhdr.MapHdrId))
                                          )
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
) AS dd
	INNER JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [dd].[AppId] = [ca].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	INNER JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]					
	WHERE (@PrintOfficeAction <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [dd].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [dd].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [dd].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%')
		AND (@CaseNumber IS NULL OR [ca].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ca].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Owners IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [dd].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [dd].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)   
		AND (@DeDocketInstructionOnly = 0)
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

	
	-- Append Trademark Links Actions
	DECLARE @TL TABLE(	[TLTmkId] int, [ActId] int, [ActionDue] nvarchar(100)
						UNIQUE CLUSTERED ([TLTmkId], [ActId], [ActionDue]) 
						)

	INSERT INTO @TL	
	SELECT DISTINCT [dd].[TLTmkId], [dd].[ActId], [dd].[ActionDue]
	FROM (
			Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where t1.SearchAction In(
                                 Select src.MapSearchAction  From dbo.tblTLMapActionDueSource AS src WITH (NOLOCK)
                                 Inner Join dbo.tblTLMapActionDocument AS doc WITH (NOLOCK) ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
                                 Where Not Exists(Select 1 From tblTLMapActionDue md WITH (NOLOCK) Where md.MapSearchAction=src.MapSearchAction and md.MapCountry=src.MapCountry and md.IncludeUpdate=1))
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
	) AS dd
	INNER JOIN [dbo].[tblTmkTrademark] [t] WITH (NOLOCK) ON [dd].[TmkId] = [t].[TmkId]
	INNER JOIN [dbo].[tblTmkTrademarkStatus] [s] WITH (NOLOCK) ON [t].[TrademarkStatus] = [s].[TrademarkStatus]
	WHERE (@PrintTmkLinksAction <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [t].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [t].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [dd].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [t].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [t].[RespOffice] + '|%') 
		AND (@CaseNumber IS NULL OR [t].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [t].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkKeyword] [k] WITH (NOLOCK)
					WHERE [t].[TmkId] = [k].[TmkId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%'))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND @Classes LIKE '%|' + [sg].[Class] +' ' + [sg].ClassType + '|%')))	
		AND (@Class IS NULL OR 
								(@ClassesOp = 'eq'  AND EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class))
								OR (@ClassesOp = 'neq'  AND NOT EXISTS(SELECT 1
										FROM [tblTmkTrademarkClass] tc WITH (NOLOCK)
										INNER JOIN tblTmkStandardGood sg WITH (NOLOCK) ON tc.ClassId = sg.ClassId
										WHERE tc.TmkId=t.TmkId AND [sg].[Class] +' ' + [sg].ClassType LIKE @Class)))	
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [t].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2' )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%|' + [t].[TrademarkStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [t].[TrademarkStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [t].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [t].[CaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [dd].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [dd].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [dd].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [dd].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [t].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [t].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [t].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [t].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND (@DeDocketInstructionOnly = 0)
		And (@RespOfficeT_IsOn = 0 Or [t].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([t].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([t].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = t.TmkID)) )) Or
			(@EntityFilterType = 4 And (([t].Attorney1ID In (Select EntityId From @EntityFilter)) Or([t].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([t].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
	
	--Append DMS Actions							
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'D', [dd].[DDId]
	FROM [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) 
	INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]	
	INNER JOIN [dbo].[tblDMSDisclosure] [d] WITH (NOLOCK) ON [ad].[DMSId] = [d].[DMSId]
	INNER JOIN [dbo].[tblDMSDisclosureStatus] [s] WITH (NOLOCK) ON [d].[DisclosureStatus] = [s].[DisclosureStatus]	
	WHERE (@PrintDMS <> 0)
		AND ([dd].[DateTaken] IS NULL)
		AND (@FromDate IS NULL OR [dd].[DueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[DueDate] <= @ToDate  )
		AND (@RespOffice IS NULL OR [d].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [d].[RespOffice] + '|%') 	
		AND (@CaseNumber IS NULL OR [d].[DisclosureNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [d].[DisclosureNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblDMSKeyword] [k] WITH (NOLOCK)
					WHERE [d].[DMSId] = [k].[DMSId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblDMSKeyword] [k] WITH (NOLOCK)
					WHERE [d].[DMSId] = [k].[DMSId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0 Or (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.ddid)))
		AND (@DelegatedUserGroups IS NULL 
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + Convert(varchar,[ddd].[GroupId]) + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) Where ddd.DDId=dd.DDId AND @DelegatedUserGroups LIKE '%|' + [ddd].[UserId] + '|%'))
			OR (Exists(SELECT 1 FROM dbo.tblDMSDueDateDelegation ddd WITH (NOLOCK) INNER JOIN dbo.tblCPiUserGroups ug  WITH (NOLOCK) ON ddd.DDId=dd.DDId AND ddd.GroupId=ug.GroupId Where @DelegatedUserGroups LIKE '%|' + [ug].[UserId] + '|%')))
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2')
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|' + [ad].[ActionType] + '|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|' + [ad].[ActionType] + '|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|' + [dd].[ActionDue] + '|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|' + [dd].[ActionDue] + '|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|' + [dd].[Indicator] + '|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|' + [dd].[Indicator] + '|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [AD].ResponsibleID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND [ad].[ActionType] LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND [ad].[ActionType] NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND [dd].[ActionDue] LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND [dd].[ActionDue] NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].Client LIKE @Client))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].Client LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].ClientName LIKE @ClientName))
				OR ( @ClientOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [d].ClientID
										AND [cl].ClientName LIKE @ClientName)) )
		AND (@Agents IS NULL)
		AND (@AgentNames IS NULL)
		AND (@Agent IS NULL)
		AND (@AgentName IS NULL)
		AND (@Countries IS NULL )
		AND (@CountryName IS NULL )
		AND (@CountryNames IS NULL )
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [d].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterR <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [ad].ResponsibleID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilterD <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [dd].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										 AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) WHERE [o].OwnerID = [d].OwnerID
										 AND [o].[OwnerName] LIKE @OwnerName))
		AND (@PrintPastReminders <> 0
				OR (@PrintPastReminders = 0 
						AND  (([dd].[DueDate] >= CONVERT(CHAR(10),GETDATE(),101) AND [dd].[Indicator] = 'Reminder') 
								OR ([dd].[Indicator] <> 'Reminder'))  ) 	)    
		AND (@DeDocketInstructionOnly = 0)
		--And (@RespOfficeD_IsOn = 0 Or [d].[RespOffice] IN (Select RespOffice From @RespOfficeFilterD)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And (@EntityFilterType = 1 And ([d].ClientID In (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 3 And (@EntityFilterType = 1 And ([d].OwnerID In (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 4 And (@EntityFilterType = 1 And ([d].AttorneyID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[DMSId] = [d].[DMSId])) Or
			(@EntityFilterType = 6 And exists (select 1 from @ReviewersEntityTable [t2] where [t2].[DMSId] = [d].[DMSId])))) 
	
	--Append AMS Actions
	DECLARE @GraceEndDate as date = dbo.fnAddWorkingDays(NULL, 2)		--CPIInstructable
	
	INSERT INTO @tempAD([SysSrc], [DDId])
	SELECT DISTINCT 'A', [dd].[DueID]
	FROM [dbo].[tblAMSDue] [dd] WITH (NOLOCK) 
	
	INNER JOIN [dbo].[vwWebAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
	LEFT JOIN [dbo].[tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ams].[CaseNumber] = [ca].[CaseNumber] AND [ams].[Country] = [ca].[Country] AND [ams].[SubCase] = [ca].[SubCase] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	LEFT JOIN [dbo].[tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId]
	----------
	INNER JOIN [dbo].[tblPatApplicationStatus] [s] WITH (NOLOCK) ON [ams].[CPIStatus] = [s].[ApplicationStatus]  	-- ON [ca].[ApplicationStatus] = [s].[ApplicationStatus]
	LEFT JOIN [dbo].[tblAttorney] [a] WITH (NOLOCK) ON [ams].[CPIAttorney] = [a].Attorney
	LEFT JOIN [dbo].[tblClient] [cl] WITH (NOLOCK) ON [ams].[CPIClient] = [cl].Client
	LEFT JOIN [dbo].[tblAgent] [ag] WITH (NOLOCK) ON [ams].[CPIAgent] = [ag].Agent
	WHERE (@PrintAMS <> 0)
		AND  (	((dd.PaymentType LIKE 'ANN%' OR dd.PaymentType = 'WORKING') 
						 And (ISNULL(dd.IgnoreRecord, 0) = 0) AND (ISNULL(dd.CPIDeleteFlag, 0) = 0) 
						 And (ISNULL(ams.EndClientHandles, 0) = 0)) 
					OR
				((dd.PaymentType LIKE 'ANN%' OR dd.PaymentType = 'WORKING')
						 And (ISNULL(dd.IgnoreRecord, 0) = 0) AND (ISNULL(dd.CPIDeleteFlag, 0) = 0) 
						 And (ams.SendReminder = 1)) 	)
		AND  dbo.fnAMSIsInstructable(ams.Country, CPICaseType, CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1	 	--CPIInstructable										 
	
	--Do not display due date if instruction Pay(Y)/Abandoned(A)/not this year (P) already sent to CPI
		--AND  (  dbo.fnAMSIsInstructable(ams.Country, CPICaseType, CPIStatus, AnnuityDueDate, CPIPaymentDate, CPIStopDate, CPIGraceDate, CPIIssDate, CPITaxStartDate, @GraceEndDate	)=1	 	--CPIInstructable										 
		--			AND
		--		( (ClientInstructionSentToCPI is null) or (ClientInstructionType ='H'))
		--	  )
    ---------------
		AND (@FromDate IS NULL OR [dd].[AnnuityDueDate] >= @FromDate)
		AND (@ToDate IS NULL OR [dd].[AnnuityDueDate] <= @ToDate  )
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ams].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@RespOffice IS NULL OR [ams].[CPIClientCode] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ams].[CPIClientCode] + '|%') 
		AND (@CaseNumber IS NULL OR [ams].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [ams].[CaseNumber] + '|%')
		AND (@Keyword IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND [k].[Keyword] LIKE @Keyword) )
		AND (@Keywords IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatKeyword] [k] WITH (NOLOCK)
					WHERE [i].[InvId] = [k].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') )
		AND (@DelegatedActionsOnly = 0)
		AND (@DelegatedUserGroups IS NULL)
		AND (@InstructedBy IS NULL)
		AND (@InstructedBys IS NULL)
		AND (@Classes IS NULL)	
		AND (@Class IS NULL)	
		AND (@ActiveSwitch IS NULL OR @ActiveSwitch = '2'
				OR (@ActiveSwitch = '0' AND [s].[ActiveSwitch] =  0)
				OR (@ActiveSwitch = '1' AND [s].[ActiveSwitch] <> 0) )
		And (@OfficeAction Is Null Or @OfficeAction = '' Or @OfficeAction = '2')
		AND (@TrackOne IS NULL OR @TrackOne = '2'
				OR (@TrackOne = '0' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) =  0)
				OR (@TrackOne = '1' AND ca.Country = 'US' AND ISNULL([ca].[TrackOne], 0) <>  0) )
		AND (@AutoDocketedActions IS NULL OR @AutoDocketedActions = '2' )
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = '='  AND @ApplicationStatuses LIKE '%|' + [ams].[CPIStatus] + '|%')
				OR ( @ApplicationStatusesOp = '<>' AND @ApplicationStatuses NOT LIKE '%|' + [ams].[CPIStatus] + '|%') )
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = '='  AND @CaseTypes LIKE '%|' + [ams].[CPICaseType] + '|%')
				OR ( @CaseTypesOp = '<>' AND @CaseTypes NOT LIKE '%|' + [ams].[CPICaseType] + '|%') )
		AND (@ActionTypes IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND @ActionTypes LIKE '%|AMS Annuity Due|%')
				OR ( @ActionTypeOp = 'neq' AND @ActionTypes NOT LIKE '%|AMS Annuity Due|%') )
		AND (@ActionDues IS NULL 
				OR ( @ActionDueOp = 'eq'  AND @ActionDues LIKE '%|AMS Annuity Due|%')
				OR ( @ActionDueOp = 'neq' AND @ActionDues NOT LIKE '%|AMS Annuity Due|%') )
		AND (@DueIndicators IS NULL 
				OR ( @IndicatorOp = 'eq'  AND @DueIndicators LIKE '%|Due Date|%')
				OR ( @IndicatorOp = 'neq' AND @DueIndicators NOT LIKE '%|Due Date|%') )
		AND (@Clients IS NULL 
				OR ( @ClientOp = 'eq'  AND @Clients LIKE '%|' + [ams].[CPIClient] + '|%')
				OR ( @ClientOp = 'neq' AND ([ams].[CPIClient] IS NULL OR @Clients NOT LIKE '%|' + [ams].[CPIClient] + '|%')) )
		AND (@ClientNames IS NULL 
				OR ( @ClientOp = 'eq'  AND @ClientNames LIKE '%|' + [cl].ClientName + '|%')
				OR ( @ClientOp = 'neq' AND ([cl].ClientName IS NULL OR @ClientNames NOT LIKE '%|' + [cl].ClientName + '|%')) )
		AND (@Agents IS NULL OR @Agents LIKE '%|' + [ams].CPIAgent + '|%')
		AND (@AgentNames IS NULL OR @AgentNames LIKE '%|' + [ag].AgentName + '|%')
		AND (@Agent IS NULL OR [ams].CPIAgent LIKE @Agent)
		AND (@AgentName IS NULL OR [ag].AgentName LIKE @AgentName)
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ams].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ams].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].[Country]
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].[Country]
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@Attorneys IS NULL
			OR (@AttorneyFilter1 <> 0 AND @Attorneys LIKE '%|' + [ams].CPIAttorney + '|%')
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (@AttorneyFilter1 <> 0 AND @AttorneyNames LIKE '%|' + [a].AttorneyName + '|%')
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Owners IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE @Owners LIKE '%|' + [o].[Owner] + '|%'
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@ActionType IS NULL 
				OR ( @ActionTypeOp = 'eq'  AND 'AMS Annuity Due' LIKE @ActionType)
				OR ( @ActionTypeOp = 'neq' AND 'AMS Annuity Due' NOT LIKE @ActionType) )
		AND (@ActionDue IS NULL 
				OR ( @ActionDueOp = 'eq'  AND 'AMS Annuity Due' LIKE @ActionDue)
				OR ( @ActionDueOp = 'neq' AND 'AMS Annuity Due' NOT LIKE @ActionDue) )
		AND (@Client IS NULL 
				OR ( @ClientOp = 'eq'  AND [ams].[CPIClient] LIKE @Client)
				OR ( @ClientOp = 'neq' AND ([ams].[CPIClient] IS NULL OR [ams].[CPIClient] NOT LIKE @Client)) )
		AND (@ClientName IS NULL 
				OR ( @ClientOp = 'eq'  AND [cl].ClientName LIKE @ClientName)
				OR ( @ClientOp = 'neq' AND ([cl].ClientName IS NULL OR [cl].ClientName NOT LIKE @ClientName)) )
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ams].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (@AttorneyFilter1 <> 0 AND [ams].CPIAttorney LIKE @Attorney)
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (@AttorneyFilter1 <> 0 AND [a].AttorneyName LIKE @AttorneyName)
			OR (@AttorneyFilter2 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter3 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter4 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (@AttorneyFilter5 <> 0 AND EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE [o].[Owner] LIKE @Owner
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR ([ca].AppId IS NULL AND EXISTS(SELECT OwnerID FROM tblOwner o WITH (NOLOCK)
														WHERE [o].[OwnerName] LIKE @OwnerName
															AND ', '+ams.CPIOwner+',' LIKE '%, '+[o].OwnerName+',%'))
				OR ([ca].AppId IS NOT NULL AND NOT EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID])
														AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR ([ca].AppId IS NOT NULL AND EXISTS(SELECT [ownerapp].[AppID] FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) WHERE [ownerapp].[AppID] = [ca].[AppID]) 
														AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
	  AND (@DeDocketInstructionOnly = 0)
	  And (@RespOfficeA_IsOn = 0 Or [ams].[CPIClientCode] IN (Select RespOffice From @RespOfficeFilterA))
	  And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([cl].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ams].CPIAgent In (Select Agent From tblAgent WITH (NOLOCK) Where AgentID in (Select EntityId From @EntityFilter)))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([a].AttorneyID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))
	

	DECLARE @IsPatCtryAppTitle_ON AS bit
	SET @IsPatCtryAppTitle_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppTitle_ON') ) = 'YES') THEN 1 ELSE 0 END


	DECLARE @IsPatCtryAppInventor_ON AS bit
	SET @IsPatCtryAppInventor_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppInventor_ON') ) = 'YES') THEN 1 ELSE 0 END


		DECLARE @tblResult Table (Yr int, Mo int, Dy Int, Col Int, ActionDue varchar(4000)) 
		DECLARE @dtDueDate dateTime, @dtFlag dateTime, @strActionDue varchar(100), @strResult varchar(4000)


		DECLARE curAction CURSOR LOCAL FORWARD_ONLY READ_ONLY FOR 
		--SELECT DueDate, ActionDue FROM #Tmp ORDER BY DueDate
		SELECT DISTINCT DueDate, LEFT('»'+' ' + CaseNumber + ' ' + Country + CASE WHEN ISNULL([SubCase], '') = '' THEN '' ELSE ' ' + [SubCase] END + ' (' + [Indicator] + ') ' + ActionDue + ' ', 100) As ActionDue
		FROM ( 
			SELECT TOP 100 PERCENT [ad].[CaseNumber], [ad].[Country], [ad].[SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM [dbo].[tblPatDueDate] [dd] WITH (NOLOCK) 
			INNER JOIN [dbo].[tblPatActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN @tempAD [t] ON [dd].[DDId] = [t].[DDId] AND [t].[SysSrc] = 'P'
			UNION 
			SELECT TOP 100 PERCENT [ad].[CaseNumber], '' AS [Country], '' AS [SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) 
			INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN @tempAD [t] ON [dd].[DDId] = [t].[DDId] AND [t].[SysSrc] = 'I'
			UNION
			SELECT TOP 100 PERCENT [ad].[CaseNumber], [ad].[Country], [ad].[SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM [dbo].[tblTmkDueDate] [dd] WITH (NOLOCK) 
			INNER JOIN [dbo].[tblTmkActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN @tempAD [t] ON [dd].[DDId] = [t].[DDId] AND [t].[SysSrc] = 'T'
			UNION
			SELECT TOP 100 PERCENT [ad].[CaseNumber], '' AS [Country], [ad].[SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM [dbo].[tblGMDueDate] [dd] WITH (NOLOCK) 
			INNER JOIN [dbo].[tblGMActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN @tempAD [t] ON [dd].[DDId] = [t].[DDId] AND [t].[SysSrc] = 'G'
			UNION
			SELECT TOP 100 PERCENT [ad].[DisclosureNumber] AS [CaseNumber], '' AS [Country], '' AS [SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM [dbo].[tblDMSDueDate] [dd] WITH (NOLOCK) 
			INNER JOIN [dbo].[tblDMSActionDue] [ad] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
			INNER JOIN @tempAD [t] ON [dd].[DDId] = [t].[DDId] AND [t].[SysSrc] = 'D'
			UNION
			SELECT TOP 100 PERCENT [ams].[CaseNumber], [ams].[Country], [ams].[SubCase], 
							'AMS Annuity Due' AS [ActionDue], 'Due Date' AS [Indicator], [dd].[AnnuityDueDate] AS [DueDate]
			FROM [dbo].[tblAMSDue] [dd] WITH (NOLOCK) 
			INNER JOIN [dbo].[tblAMSMain] [ams] WITH (NOLOCK) ON [dd].[AnnID] = [ams].[AnnID]
			INNER JOIN @tempAD [t] ON [dd].[DueID] = [t].[DDId] AND [t].[SysSrc] = 'A'
			UNION
			SELECT TOP 100 PERCENT [dd].[CaseNumber], [dd].[Country], [dd].[SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM (
				Select t3.PLAppID, t3.PMSAppId as AppId, t3.PMSCaseNumber as CaseNumber, t3.PMSCountry as Country, t3.PMSSubCase as Subcase, PLActId AS DDId, PLActId AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblPLSearchAction t1 WITH (NOLOCK) Inner Join tblPLSearch t3 WITH (NOLOCK) on t3.PLAppId=t1.PLAppId
                              Where Not Exists(Select 1 From tblPLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction)
                              Union
                              Select  pto.PLAppID, pto.AppId as AppId,pto.CaseNumber,pto.Country,pto.SubCase,
                                                PLActId as DDID,PLActId as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.PMSIndicator as Indicator,NULL as DateTaken
                              From vwPLActionPTO_duedate pto
                                                Left Join vwPLActionPMS_duedate PMS ON (pto.AppId = PMS.AppId) 
                                                      AND (pto.ActionType = PMS.ActionType) 
                                                      AND (pto.ActionDue = PMS.ActionDue)
                                                      AND (pto.BaseDate = PMS.BaseDate)
                              Where PMS.AppId Is Null and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN @PL [t] ON [dd].[PLAppId] = [t].[PLAppId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]
			UNION
			SELECT TOP 100 PERCENT [dd].[CaseNumber], [dd].[Country], [dd].[SubCase], [dd].[ActionDue], [dd].[Indicator], [dd].[DueDate]
			FROM (
				Select t3.TLTmkID, t3.TMSTmkId as TmkID, t3.TMSCaseNumber as CaseNumber, t3.TMSCountry as Country, t3.TMSSubCase as Subcase, TLActID AS DDId, TLActID AS ActId, 
                              SearchAction AS ActionType, SearchAction AS ActionDue, 
                              BaseDate, BaseDate AS DueDate, 'Due Date' AS Indicator, null AS DateTaken
                              From tblTLSearchAction t1 WITH (NOLOCK) Inner Join tblTLSearch t3 WITH (NOLOCK) on t3.TLTmkId=t1.TLTmkId
                              Where Not Exists(Select 1 From tblTLMapActionDue t2 WITH (NOLOCK) Where t2.MapSearchAction=t1.SearchAction and IncludeUpdate=1)
                              Union
                              Select pto.TLTmkId, pto.TMSTmkId as TmkId,pto.TMSCaseNumber as CaseNumber,pto.TMSCountry as Country,pto.TMSSubCase as SubCase,
                                                TLActID as DDID,TLActID as ActId,   pto.ActionType,   pto.ActionDue,    pto.BaseDate, pto.PTODueDate AS DueDate,pto.Indicator,'' as DateTaken
                              From vwTLActionPTO_duedate pto
                                                Left Join vwTLActionTMS_duedate TMS ON (pto.TMSTmkId = TMS.TMSTmkId) 
                                                      AND (pto.ActionType = TMS.ActionType) 
                                                      AND (pto.ActionDue = TMS.ActionDue)
                                                      AND (pto.BaseDate = TMS.BaseDate)
                              Where TMS.TMSTmkId Is Null    and pto.IncludeUpdate = 1 
			) AS dd
			INNER JOIN @TL [t] ON [dd].[TLTmkId] = [t].[TLTmkId] AND [dd].[ActId] = [t].[ActId] AND [dd].[ActionDue] = [t].[ActionDue]

			) AS [due]
		ORDER BY [due].[DueDate]
		
		OPEN curAction

		FETCH NEXT FROM curAction INTO @dtDueDate, @strActionDue
		Select @dtFlag = @dtDueDate, @strResult = ''
		WHILE @@FETCH_STATUS = 0
		BEGIN
			IF (@dtFlag <> @dtDueDate)
			BEGIN
				INSERT INTO @tblResult 
				VALUES (Year(@dtFlag), Month(@dtFlag), Day(@dtFlag), 
					(DATEPART(dw, @dtFlag) + ((DATEPART(dw, CAST(Month(@dtFlag) AS varchar) + '/1/' + CAST(Year(@dtFlag) AS varchar)) + Day(@dtFlag) - 2) / 7 + 1 - 1) * 7), 
					@strResult)

				SELECT @dtFlag = @dtDueDate, @strResult = @strActionDue
			END
			Else
				SELECT @strResult = @strResult + @strActionDue
		
			FETCH NEXT FROM curAction INTO @dtDueDate, @strActionDue
		END


		IF (@strResult Is Not Null AND @strResult <> '')
			INSERT INTO @tblResult 
			VALUES (Year(@dtFlag), Month(@dtFlag), Day(@dtFlag), 
				(DATEPART(dw, @dtFlag) + ((DATEPART(dw, CAST(Month(@dtFlag) AS varchar) + '/1/' + CAST(Year(@dtFlag) AS varchar)) + Day(@dtFlag) - 2) / 7 + 1 - 1) * 7), 
				@strResult)

		Select Yr, Mo, 
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 1 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid01,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 2 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid02,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 3 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid03,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 4 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid04,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 5 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid05,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 6 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid06,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 7 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid07,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 8 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid08,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 9 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid09,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 10 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid10,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 11 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid11,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 12 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid12,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 13 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid13,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 14 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid14,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 15 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid15,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 16 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid16,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 17 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid17,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 18 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid18,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 19 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid19,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 20 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid20,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 21 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid21,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 22 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid22,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 23 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid23,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 24 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid24,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 25 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid25,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 26 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid26,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 27 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid27,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 28 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid28,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 29 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid29,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 30 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid30,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 31 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid31,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 32 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid32,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 33 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid33,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 34 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid34,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 35 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid35,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 36 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid36,
			(Select Top 1 R.ActionDue From @tblResult R Where Col = 37 And R.Yr = S.Yr And R.Mo = S.Mo) As Grid37
		From (Select Distinct Yr, Mo From @tblResult) As S
	
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                         PROCEDURE [dbo].[procWebSysCostTrackingReport]
	(	
	@SortOrder int = 1 -- 1 by Case Number, 2 by Client, 3 by Invoice Date, 4 by Country, 5 by Cost Type, 6 by Payment Date, 7 by Matter Type, 8 invoice no
	, @ReportFormat int = 0
	, @PrintSystems nvarchar(50) = null
	, @PrintRemarks bit = 0, @PrintShowCriteria bit = 0
	, @PaidOption int = 3
	, @DateType int = 0 -- 1 Invoice Date, 2 Payment Date
	, @FromDate datetime = null, @ToDate datetime = null
	, @CaseNumberFrom nvarchar(50) = null
	, @CaseNumberTo nvarchar(50) = null
	, @Area nvarchar(20) = null
	, @CountryOp nvarchar(3) = null, @Countries nvarchar(max) = null, @CountryName nvarchar(max) = null, @CountryNames nvarchar(max) = null
	, @Client nvarchar(max) = null
	, @Clients nvarchar(max) = null
	, @ClientName nvarchar(max) = null
	, @ClientNames nvarchar(max) = null
	, @CostTypesOp nvarchar(3) = null
	, @CostTypes nvarchar(max) = null
	, @Attorney nvarchar(max) = null
	, @Attorneys nvarchar(max) = null
	, @AttorneyName nvarchar(max) = null
	, @AttorneyNames nvarchar(max) = null
	, @Owner nvarchar(max) = null
	, @Owners nvarchar(max) = null
	, @OwnerName nvarchar(max) = null
	, @OwnerNames nvarchar(max) = null
	, @Agent nvarchar(max) = null
	, @Agents nvarchar(max) = null
	, @AgentName nvarchar(max) = null
	, @AgentNames nvarchar(max) = null
	, @RespOffice nvarchar(20) = null 
	, @RespOffices nvarchar(max) = null
	, @UserID nvarchar(max) = null
	, @Title nvarchar(max) = null
	, @Titles nvarchar(max) = null
)

AS

Set NoCount ON

Declare @EntityFilterType smallint
    Declare @EntityFilter table (EntityId int)

	--check entity filter type (1=client, 2=agent, 3=owner, 4=atty, 5=invtr)
	Select @EntityFilterType=EntityFilterType From [tblCPiUsers] WITH (NOLOCK) where Id=@UserID
	Insert Into @EntityFilter
	Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=@UserID

	Declare @ElementOutput bit = 0

	If @ReportFormat = 1 OR @ReportFormat = 3 OR @ReportFormat = 5
	BEGIN
	Set @ElementOutput = 1
	END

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
	Declare @RespOfficeT_IsOn bit
	Declare @RespOfficeG_IsOn bit

	DECLARE @isAdmin bit = dbo.fnIsAdmin(@UserId)
	IF @isAdmin=1
	BEGIN
	SET @RespOfficeP_IsOn = 0
	SET @RespOfficeT_IsOn = 0
	SET @RespOfficeG_IsOn = 0
	END
	ELSE
	BEGIN
	Select @RespOfficeP_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Patent'
	Select @RespOfficeT_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='Trademark'
	Select @RespOfficeG_IsOn = IsRespOfficeOn From  [tblCPiSystems] WITH (NOLOCK) where Id='GeneralMatter'
	END

    Declare @RespOfficeFilterP table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterT table (RespOffice varchar(10), RoleId varchar(450))
    Declare @RespOfficeFilterG table (RespOffice varchar(10), RoleId varchar(450))

	If @RespOfficeP_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterP Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Patent'
	End

	If @RespOfficeT_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterT Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='Trademark'
	End

	If @RespOfficeG_IsOn = 1
	Begin
	Insert Into @RespOfficeFilterG Select RespOffice, RoleId From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=@UserID And SystemId='GeneralMatter'
	End

    -- for inventor entity filter
	declare @InventorsEntityTable table (Appid int primary key, InvId int)
	if @EntityFilterType = 5
	begin
		insert into @InventorsEntityTable (AppId)
		Select distinct t1.AppId
		From tblPatInventorApp t1 WITH (NOLOCK)
		Where t1.InventorID in (Select EntityId From @EntityFilter)
		Union
		Select AppId
		From tblPatInventorInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId
		Where t1.InventorID in (Select EntityId From @EntityFilter)
	end

	DECLARE @PrintPatent bit
	DECLARE @PrintTrademark bit 
	DECLARE @PrintGM bit
	DECLARE @PrintOfficeAction bit
	DECLARE @PrintTmkLinksAction bit 

	SET @PrintSystems = ',' + @PrintSystems + ','
	SET @PrintPatent = CASE WHEN @PrintSystems LIKE '%,P,%' THEN 1 ELSE 0 END
	SET @PrintTrademark = CASE WHEN @PrintSystems LIKE '%,T,%' THEN 1 ELSE 0 END
	SET @PrintGM = CASE WHEN @PrintSystems LIKE '%,G,%' THEN 1 ELSE 0 END
	SET @PrintOfficeAction = CASE WHEN @PrintSystems LIKE '%,L,%' THEN 1 ELSE 0 END
	SET @PrintTmkLinksAction = CASE WHEN @PrintSystems LIKE '%,M,%' THEN 1 ELSE 0 END
	
	 -- for GM attorney entity filter
	declare @AttorneyEntityTable table (MatId int primary key)
	if @EntityFilterType = 4 And @PrintGM=1
	begin
		insert into @AttorneyEntityTable (MatId)
		Select t1.MatId
		From tblGMMatterAttorney t1 WITH (NOLOCK)
		Where  T1.AttorneyID in (Select EntityId From @EntityFilter)
	end

	SET @CountryOp = ISNULL(@CountryOp, 'eq')
	SET @CostTypesOp = ISNULL(@CostTypesOp, 'eq')

	DECLARE @FamilyNumberOn AS bit
	SET @FamilyNumberOn = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsFamilyNumber_ON') ) = 'YES' ) THEN 1 ELSE 0 END

	DECLARE @AppTitleOnCtryApp AS bit
	SET @AppTitleOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppTitle_ON') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @OwnerOnCtryApp AS bit
	SET @OwnerOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppOwner_On') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @t TABLE([Id] int, [SysType] varchar(1))
	
	INSERT INTO @t([Id], [SysType])
	SELECT [ct].[CostTrackId], 'P' AS [SysType]
	FROM [tblPatInvention] [i] WITH (NOLOCK) 
	INNER JOIN [tblPatCountryApplication] [ca]  WITH (NOLOCK)  ON [i].[InvId] = [ca].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
    INNER JOIN [tblPatCostTracking] [ct]  WITH (NOLOCK)  ON [ca].[AppId] = [ct].[AppId]
	WHERE (@PrintPatent <> 0)
		AND (@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] >= @FromDate AND [ct].[InvoiceDate] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[InvoiceDate] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[PayDate] >= @FromDate AND [ct].[PayDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[PayDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[PayDate] <= @ToDate  )  )
		AND (@PaidOption = 3 OR (@PaidOption = 1 AND [ct].[PayDate] IS NOT NULL)
							 OR (@PaidOption = 2 AND [ct].[PayDate] IS NULL) )
		AND (@CaseNumberFrom IS NULL OR [ct].[CaseNumber] >= @CaseNumberFrom)
		AND (@CaseNumberTo IS NULL OR [ct].[CaseNumber] <= @CaseNumberTo)
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblPatAreaCountry] [iac] WITH (NOLOCK)
						INNER JOIN [dbo].[tblPatArea] [ia] WITH (NOLOCK) ON [iac].[AreaID] = [ia].[AreaID]
					WHERE [iac].[Country] = [ca].[Country] AND [ia].[Area] LIKE @Area) )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@RespOffice IS NULL OR [ca].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [ca].[RespOffice] + '|%') 
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		
AND (@Attorneys IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @Agents LIKE '%|' + [ag].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @AgentNames LIKE '%|' + [ag].AgentName + '|%'))
		AND (@Owners IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%'))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@Client IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
		AND (@ClientName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (@OwnerOnCtryApp =  0 AND EXISTS(SELECT [ownerinv].[InvId] 
														FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
														WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName))
				OR (@OwnerOnCtryApp <> 0 AND EXISTS(SELECT [ownerapp].[AppID] 
														FROM [tblPatOwnerApp] [ownerapp] WITH (NOLOCK) 
														INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerapp].OwnerID = [o].OwnerID
														WHERE [ownerapp].[AppID] = [ca].[AppID] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].AgentName LIKE @AgentName))
		AND (@CostTypes IS NULL
			OR ( @CostTypesOp = 'eq'  AND @CostTypes LIKE '%|' + [ct].[CostType] + '|%')
			OR ( @CostTypesOp = 'neq' AND @CostTypes NOT LIKE '%|' + [ct].[CostType] + '|%'))
		AND (@Titles IS NULL OR @Titles LIKE '%|' + [ca].[AppTitle] + '|%')
		AND (@Title IS NULL OR [ca].[AppTitle] LIKE @Title)
		And (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerApp oa WITH (NOLOCK) ON f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

	INSERT INTO @t([Id], [SysType])
	SELECT [ct].[CostTrackInvId], 'I' AS [SysType]
	FROM [tblPatInvention] [i] WITH (NOLOCK) 
    INNER JOIN [tblPatCostTrackingInv] [ct]  WITH (NOLOCK)  ON [i].[InvId] = [ct].[InvId]
	WHERE ((@PrintPatent <> 0) AND EXISTS (Select 1 from tblPubOptions Where Optionkey='PMS' and OptionSubKey='IsInventionActionOn' And OptionValue in('yes','true','1')))
		AND (@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] >= @FromDate AND [ct].[InvoiceDate] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[InvoiceDate] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[PayDate] >= @FromDate AND [ct].[PayDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[PayDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[PayDate] <= @ToDate  )  )
		AND (@PaidOption = 3 OR (@PaidOption = 1 AND [ct].[PayDate] IS NOT NULL)
							 OR (@PaidOption = 2 AND [ct].[PayDate] IS NULL) )
		AND (@CaseNumberFrom IS NULL OR [ct].[CaseNumber] >= @CaseNumberFrom)
		AND (@CaseNumberTo IS NULL OR [ct].[CaseNumber] <= @CaseNumberTo)
		AND (@Area IS NULL)
		AND (@Countries IS NULL)
		AND (@CountryNames IS NULL)
		AND (@RespOffice IS NULL OR [i].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [i].[RespOffice] + '|%') 
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		
		AND (@Attorneys IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @Agents LIKE '%|' + [ag].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @AgentNames LIKE '%|' + [ag].AgentName + '|%'))
		AND (@Owners IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @Owners LIKE '%|' + [o].[Owner] + '|%')) )
		AND (@OwnerNames IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND @OwnerNames LIKE '%|' + [o].[OwnerName] + '|%')) )
		AND (@Client IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].Client LIKE @Client))
		AND (@ClientName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND [cl].ClientName LIKE @ClientName))
		AND (@CountryName IS NULL)
		AND (@Attorney IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [i].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Owner IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[Owner] LIKE @Owner)) )
		AND (@OwnerName IS NULL 
				OR (EXISTS(SELECT [ownerinv].[InvId] 
							FROM [tblPatOwnerInv] [ownerinv] WITH (NOLOCK) 
							INNER JOIN tblOwner [o] WITH (NOLOCK) ON [ownerinv].OwnerID = [o].OwnerID
							WHERE [ownerinv].[InvId] = [i].[InvId] AND [o].[OwnerName] LIKE @OwnerName)) )
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].AgentName LIKE @AgentName))
		AND (@CostTypes IS NULL
			OR ( @CostTypesOp = 'eq'  AND @CostTypes LIKE '%|' + [ct].[CostType] + '|%')
			OR ( @CostTypesOp = 'neq' AND @CostTypes NOT LIKE '%|' + [ct].[CostType] + '|%'))
		AND (@Titles IS NULL OR @Titles LIKE '%|' + [i].[InvTitle] + '|%')
		AND (@Title IS NULL OR [i].[InvTitle] LIKE @Title)
		And (@RespOfficeP_IsOn = 0 Or [i].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ct].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And (exists (Select EntityId From @EntityFilter f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON f.EntityId=oi.OwnerID AND oi.InvId = i.InvId))) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And Exists(Select 1 From tblPatInventorInv invtrFilter Where invtrFilter.InvId=i.InvId AND (InventorID in (Select EntityId From @EntityFilter))))))

	INSERT INTO @t([Id], [SysType])
	SELECT [ct].[CostTrackId], 'T' AS [SysType]
    FROM [tblTmkTrademark] [tmk] WITH (NOLOCK) 
	INNER JOIN [tblTmkCostTracking] [ct] WITH (NOLOCK)  ON [tmk].[TmkId] = [ct].[TmkId]
	WHERE (@PrintTrademark <> 0)
		AND (@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] >= @FromDate AND [ct].[InvoiceDate] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[InvoiceDate] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[PayDate] >= @FromDate AND [ct].[PayDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[PayDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[PayDate] <= @ToDate  )  )
		AND (@PaidOption = 3 OR (@PaidOption = 1 AND [ct].[PayDate] IS NOT NULL)
							 OR (@PaidOption = 2 AND [ct].[PayDate] IS NULL) )
		AND (@CaseNumberFrom IS NULL OR [ct].[CaseNumber] >= @CaseNumberFrom)
		AND (@CaseNumberTo IS NULL OR [ct].[CaseNumber] <= @CaseNumberTo)
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblTmkAreaCountry] [iac] WITH (NOLOCK)
				INNER JOIN [dbo].[tblTmkArea] [ta] WITH (NOLOCK) ON [iac].[AreaID] = [ta].[AreaID]
					WHERE [iac].[Country] = [tmk].[Country] AND [ta].[Area] LIKE @Area) )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND @Countries LIKE '%|' + [tmk].[Country] + '|%')
			OR ( @CountryOp = 'neq' AND @Countries NOT LIKE '%|' + [tmk].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [tmk].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblTmkCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [tmk].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@RespOffice IS NULL OR [tmk].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [tmk].[RespOffice] + '|%') 
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [tmk].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [tmk].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		AND (@Attorneys IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney1ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney2ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney3ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney4ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney5ID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
		AND (@AttorneyNames IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney1ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney2ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney3ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney4ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%'))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney5ID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @Agents LIKE '%|' + [ag].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @AgentNames LIKE '%|' + [ag].AgentName + '|%'))
		AND (@Owners IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [tmk].TmkId
										AND @Owners LIKE '%|' + [o].[Owner] + '|%'))
		AND (@OwnerNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [tmk].TmkId
										AND @OwnerNames LIKE '%|' + [o].OwnerName + '|%'))
		AND (@Client IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [tmk].ClientID
										AND [cl].Client LIKE @Client))
		AND (@ClientName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [tmk].ClientID
										AND [cl].ClientName LIKE @ClientName))
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [tmk].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [tmk].Country
										AND [ctry].CountryName NOT LIKE @CountryName)))
		AND (@Attorney IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney1ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney2ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney3ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney4ID
										AND [atty].Attorney LIKE @Attorney))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney5ID
										AND [atty].Attorney LIKE @Attorney)))
		AND (@AttorneyName IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney1ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney2ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney3ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney4ID
										AND [atty].AttorneyName LIKE @AttorneyName))
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [tmk].Attorney5ID
										AND [atty].AttorneyName LIKE @AttorneyName)))
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].AgentName LIKE @AgentName))
		AND (@Owner IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [tmk].TmkId AND [o].[Owner] LIKE @Owner))
		AND (@OwnerName IS NULL 
				OR EXISTS(SELECT 1 FROM [dbo].[tblOwner] [o] WITH (NOLOCK) 
										INNER JOIN [dbo].[tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID]
										WHERE [to].TmkID = [tmk].TmkId AND [o].[OwnerName] LIKE @OwnerName))
		AND (@CostTypes IS NULL
			OR ( @CostTypesOp = 'eq'  AND @CostTypes LIKE '%|' + [ct].[CostType] + '|%')
			OR ( @CostTypesOp = 'neq' AND @CostTypes NOT LIKE '%|' + [ct].[CostType] + '|%'))
		AND (@Titles IS NULL OR @Titles LIKE '%|' + [tmk].[TrademarkName] + '|%')
		AND (@Title IS NULL OR [tmk].[TrademarkName] LIKE @Title)
		And (@RespOfficeT_IsOn = 0 Or [tmk].[RespOffice] IN (Select RespOffice From @RespOfficeFilterT)) 
		AND
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([tmk].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([tmk].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And ((exists (Select EntityId From @EntityFilter f Inner join tblTmkOwner towner WITH (NOLOCK) ON f.EntityId=towner.OwnerID AND towner.TmkID = tmk.TmkID)) )) Or
			(@EntityFilterType = 4 And (([tmk].Attorney1ID In (Select EntityId From @EntityFilter)) Or([tmk].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([tmk].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([tmk].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([tmk].Attorney5ID In (Select EntityId From @EntityFilter)))) 
            ))
  		
	INSERT INTO @t([Id], [SysType])
	SELECT [ct].[CostTrackId], 'G' AS [SysType]
	FROM [tblGMMatter] [g] WITH (NOLOCK)
	INNER JOIN [tblGMCostTracking] [ct]  WITH (NOLOCK)  ON [g].[MatId] = [ct].[MatId]
	WHERE (@PrintGM <> 0)
		AND (@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] >= @FromDate AND [ct].[InvoiceDate] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[InvoiceDate] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[InvoiceDate] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ct].[PayDate] >= @FromDate AND [ct].[PayDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ct].[PayDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ct].[PayDate] <= @ToDate  )  )
		AND (@PaidOption = 3 OR (@PaidOption = 1 AND [ct].[PayDate] IS NOT NULL)
							 OR (@PaidOption = 2 AND [ct].[PayDate] IS NULL) )
		AND (@CaseNumberFrom IS NULL OR [ct].[CaseNumber] >= @CaseNumberFrom)
		AND (@CaseNumberTo IS NULL OR [ct].[CaseNumber] <= @CaseNumberTo)
		AND (@Area IS NULL
			OR EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
							INNER JOIN [dbo].[tblGMAreaCountry] [iac] WITH (NOLOCK) ON [imc].[Country] = [iac].[Country]
							INNER JOIN [dbo].[tblGMArea] [ga] WITH (NOLOCK) ON [iac].[AreaID] = [ga].[AreaID]
							WHERE [imc].[MatId] = [g].[MatId] AND [ga].[Area] LIKE @Area) )
		AND (@Countries IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK)
						WHERE [imc].[MatId] = [g].[MatId] AND @Countries LIKE '%|' + [imc].[Country] + '|%')))
		AND (@CountryNames IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%'))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND @CountryNames LIKE '%|' + [c].[CountryName] + '|%')))
		AND (@RespOffice IS NULL OR [g].[RespOffice] LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [g].[RespOffice] + '|%')  
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		AND (@Attorneys IS NULL 
			OR (EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @Attorneys LIKE '%|' + [atty].[Attorney] + '|%')) )
		AND (@AttorneyNames IS NULL 
			OR (EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND @AttorneyNames LIKE '%|' + [atty].[AttorneyName] + '|%')) )
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @Agents LIKE '%|' + [ag].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND @AgentNames LIKE '%|' + [ag].AgentName + '|%'))
		AND (@Owners IS NULL)
		AND (@OwnerNames IS NULL)
		AND (@Client IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].Client LIKE @Client))
		AND (@ClientName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [g].ClientID
										AND [cl].ClientName LIKE @ClientName))
		AND (@CountryName IS NULL 
			OR ( @CountryOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName))
			OR ( @CountryOp = 'neq' AND NOT EXISTS(SELECT 1 FROM [dbo].[tblGMMatterCountry] [imc] WITH (NOLOCK) INNER JOIN [dbo].[tblGMCountry] [c] WITH (NOLOCK) ON [imc].Country = [c].Country
						WHERE [imc].[MatId] = [g].[MatId] AND [c].[CountryName] LIKE @CountryName)))
		AND (@Attorney IS NULL 
			OR (EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[Attorney] LIKE @Attorney)) )
		AND (@AttorneyName IS NULL 
			OR (EXISTS(SELECT 1 FROM [dbo].[tblGMMatterAttorney] [ima] WITH (NOLOCK) INNER JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [ima].[AttorneyID] = [atty].[AttorneyID]
						WHERE [ima].[MatId] = [g].[MatId] AND [atty].[AttorneyName] LIKE @AttorneyName)) )
		AND (@Owner IS NULL)
		AND (@OwnerName IS NULL)
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [ag] WITH (NOLOCK) WHERE [ag].AgentID = [ct].AgentID
										AND [ag].AgentName LIKE @AgentName))
		AND (@CostTypes IS NULL
			OR ( @CostTypesOp = 'eq'  AND @CostTypes LIKE '%|' + [ct].[CostType] + '|%')
			OR ( @CostTypesOp = 'neq' AND @CostTypes NOT LIKE '%|' + [ct].[CostType] + '|%'))
		AND (@Titles IS NULL OR @Titles LIKE '%|' + [g].[MatterTitle] + '|%')
		AND (@Title IS NULL OR [g].[MatterTitle] LIKE @Title)
        And (@RespOfficeG_IsOn = 0 Or [g].[RespOffice] IN (Select RespOffice From @RespOfficeFilterG)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([g].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([g].AgentID In (Select EntityId From @EntityFilter))) 
             Or
			(@EntityFilterType = 4 And exists (select 1 from @AttorneyEntityTable t1 where t1.Matid = g.MatId))))

	SELECT *
	FROM (
	SELECT [ct].[CostTrackId], [ca].[AppId] AS [Id], 'P' AS [SysType], 'Patent' AS [SystemCaption], 'Patent' AS [TitleCaption]
        , CASE WHEN @AppTitleOnCtryApp <> 0 AND [ca].[AppTitle] IS NOT NULL AND [ca].[AppTitle] <> '' THEN [ca].[AppTitle] ELSE [i].[InvTitle] END AS [Title]
		, [i].[CaseNumber], [ca].[Country], [c].[CountryName], [ca].[SubCase], [ca].CaseType
		, [ct].[CostType]
		, [ct].[PayDate]	 --CASE WHEN [ct].[PayDate] IS NULL THEN '1/1/1920' ELSE [ct].[PayDate] END AS [PayDate]
		, [ct].[InvoiceAmount], [ct].[InvoiceNumber]
        , [ct].[InvoiceDate]
        , CASE WHEN [ct].[NetCost] IS NULL THEN 0.00 ELSE [ct].[NetCost] END AS [NetCost]
        , [ct].[ExchangeRate]
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([ct].[Remarks],''), 32767),[ct].[Remarks]) ELSE '' END AS [Remarks]
		, [cl].[Client], [cl].[ClientName], [a].[Agent], [a].[AgentName]
		, [Owners] = CASE WHEN @OwnerOnCtryApp<>0 THEN
						   LEFT(STUFF((SELECT ( '; ' + [o].[Owner] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
                           WHERE [oa].[AppID] = [ca].[AppID]
                           ORDER BY [oa].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						  ELSE
						  LEFT(STUFF((SELECT ( '; ' + [o].[Owner] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						  END
		, [OwnerNames] = CASE WHEN @OwnerOnCtryApp<>0 THEN
						   LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
                           WHERE [oa].[AppID] = [ca].[AppID]
                           ORDER BY [oa].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						  ELSE
						  LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						  END
		, [a1].[Attorney] AS Attorney1, [a2].[Attorney] AS Attorney2, [a3].[Attorney] AS Attorney3, [a4].[Attorney] AS Attorney4, [a5].[Attorney] AS Attorney5, [ca].[RespOffice]
		, '' AS [Goods]
		, [i].[ClientRef]	
        , [ca].[AgentRef]
		, [tta].Attorney AS TimeTrackerAttorney
        , ShowTimeTrackerAttorney = Case When exists(select 1 from @t [t2] INNER JOIN [tblPatCostTracking] [ct2]  WITH (NOLOCK) ON [ct2].[CostTrackID] = [t2].[Id] AND [t2].[SysType] = 'P' AND ct2.CostType='Hours' AND ct2.AppId=ct.AppId) Then '1' else '0' end
        , [CaseNumberCountrySubCase] = [ct].[CaseNumber] + ' ' + [ct].[Country] + isnull(' ' + [ct].[SubCase], '')
	FROM @t [t]
	INNER JOIN [tblPatCostTracking] [ct]  WITH (NOLOCK) ON [ct].[CostTrackID] = [t].[Id] AND [t].[SysType] = 'P'
	INNER JOIN  [tblPatCountryApplication] [ca]  WITH (NOLOCK) ON [ca].[AppId] = [ct].[AppId]
	INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvId] = [ca].[InvId]
	INNER JOIN [tblPatCountry] [c]  WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	INNER JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
    LEFT JOIN [tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ct].[AgentID] = [a].[AgentID]
	LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	LEFT JOIN [dbo].[tblTimeTracker] [tt] WITH (NOLOCK) ON [ct].[CostTrackId] = [tt].[CostTrackId] AND [tt].SystemType='P' AND [ct].CostType='Hours'
	LEFT JOIN [dbo].[tblAttorney] [tta] WITH (NOLOCK) ON [tt].[AttorneyID] = [tta].[AttorneyID]
	UNION ALL
	SELECT [ct].[CostTrackInvId], [i].[InvId] AS [Id], 'I' AS [SysType], 'Patent' AS [SystemCaption], 'Patent' AS [TitleCaption]
        , [i].[InvTitle] AS [Title]
		, [i].[CaseNumber], '' AS [Country], '' AS [CountryName], '' AS [SubCase], '' AS CaseType
		, [ct].[CostType]
		, [ct].[PayDate]	 --CASE WHEN [ct].[PayDate] IS NULL THEN '1/1/1920' ELSE [ct].[PayDate] END AS [PayDate]
		, [ct].[InvoiceAmount], [ct].[InvoiceNumber]
        , [ct].[InvoiceDate]
        , CASE WHEN [ct].[NetCost] IS NULL THEN 0.00 ELSE [ct].[NetCost] END AS [NetCost]
        , [ct].[ExchangeRate]
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([ct].[Remarks],''), 32767),[ct].[Remarks]) ELSE '' END AS [Remarks]
		, [cl].[Client], [cl].[ClientName], [a].[Agent], [a].[AgentName]
		, [Owners] = LEFT(STUFF((SELECT ( '; ' + [o].[Owner] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [OwnerNames] = LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [a1].[Attorney] AS Attorney1, [a2].[Attorney] AS Attorney2, [a3].[Attorney] AS Attorney3, [a4].[Attorney] AS Attorney4, [a5].[Attorney] AS Attorney5, [i].[RespOffice]
		, '' AS [Goods]
		, [i].[ClientRef]	
        , '' AS [AgentRef]
		, [tta].Attorney AS TimeTrackerAttorney
        , ShowTimeTrackerAttorney = Case When exists(select 1 from @t [t2] INNER JOIN [tblPatCostTrackingInv] [ct2]  WITH (NOLOCK) ON [ct2].[CostTrackInvID] = [t2].[Id] AND [t2].[SysType] = 'I' AND ct2.CostType='Hours' AND ct2.InvId=ct.InvId) Then '1' else '0' end
        , '' AS [CaseNumberCountrySubCase]
	FROM @t [t]
	INNER JOIN [tblPatCostTrackingInv] [ct]  WITH (NOLOCK) ON [ct].[CostTrackInvID] = [t].[Id] AND [t].[SysType] = 'I'
	INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [i].[InvId] = [ct].[InvId]
    LEFT JOIN [tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ct].[AgentID] = [a].[AgentID]
	LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	LEFT JOIN [dbo].[tblTimeTracker] [tt] WITH (NOLOCK) ON [ct].[CostTrackInvId] = [tt].[CostTrackId] AND [tt].SystemType='P' AND [ct].CostType='Hours'
	LEFT JOIN [dbo].[tblAttorney] [tta] WITH (NOLOCK) ON [tt].[AttorneyID] = [tta].[AttorneyID]
	UNION ALL 
	SELECT [ct].[CostTrackId], [tmk].[TmkId] AS [Id], 'T' AS [SysType], 'Trademark' AS [SystemCaption], 'Trademark' AS [TitleCaption]
		, [tmk].[TrademarkName] AS [Title]
        , [ct].[CaseNumber], [ct].[Country], [c].[CountryName], [ct].[SubCase], [tmk].CaseType
		, [ct].[CostType]
		, [ct].[PayDate]	-- CASE WHEN [ct].[PayDate] IS NULL THEN '1/1/1920' ELSE [ct].[PayDate] END AS [PayDate]
		, [ct].[InvoiceAmount], [ct].[InvoiceNumber]
		, [ct].[InvoiceDate]
        , CASE WHEN [ct].[NetCost] IS NULL THEN 0.00 ELSE [ct].[NetCost] END AS [NetCost]
		, [ct].[ExchangeRate]
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([ct].[Remarks],''), 32767),[ct].[Remarks]) ELSE '' END AS [Remarks]
        , [cl].[Client], [cl].[ClientName], [a].[Agent], [a].[AgentName]
		, [Owners] = LEFT(STUFF((SELECT ( '; ' + [o].[Owner] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID] 
                           WHERE [to].[TmkID] = [tmk].[TmkId]
                           ORDER BY [to].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [OwnerNames] = LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblTmkOwner] [to] WITH (NOLOCK) ON [o].[OwnerID] = [to].[OwnerID] 
                           WHERE [to].[TmkID] = [tmk].[TmkId]
                           ORDER BY [to].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [a1].[Attorney] AS Attorney1 , [a2].[Attorney] AS Attorney2, [a3].[Attorney] AS Attorney3, [a4].[Attorney] AS Attorney4, [a5].[Attorney] AS Attorney5, [tmk].[RespOffice]
		, IIF(@ElementOutput=1,LEFT(dbo.fnTmkGetClassGoods([tmk].[TmkId]), 32767), dbo.fnTmkGetClassGoods([tmk].[TmkId])) AS [Goods]
		, [tmk].[ClientRef]	
        , [tmk].[AgentRef]
		, [tta].Attorney AS TimeTrackerAttorney
        , ShowTimeTrackerAttorney = Case When exists(select 1 from @t [t2] INNER JOIN [tblTmkCostTracking] [ct2]  WITH (NOLOCK) ON [ct2].[CostTrackID] = [t2].[Id] AND [t2].[SysType] = 'T' AND ct2.CostType='Hours' AND ct2.TmkId=ct.TmkId) Then '1' else '0' end
        , [CaseNumberCountrySubCase] = [ct].[CaseNumber] + ' ' + [ct].[Country] + isnull(' ' + [ct].[SubCase], '')
    FROM @t [t]
	INNER JOIN [tblTmkCostTracking] [ct] WITH (NOLOCK) ON [ct].[CostTrackID] = [t].[Id] AND [t].[SysType] = 'T'
	INNER JOIN [tblTmkTrademark] [tmk] WITH (NOLOCK)   ON [tmk].[TmkId] = [ct].[TmkId]
	INNER JOIN [tblTmkCountry] [c]  WITH (NOLOCK) ON [tmk].[Country] = [c].[Country]
	LEFT JOIN [tblClient] [cl] WITH (NOLOCK) ON [tmk].[ClientID] = [cl].[ClientID]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ct].[AgentID] = [a].[AgentID]
	LEFT JOIN [dbo].[tblAttorney] [a1] WITH (NOLOCK) ON [tmk].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a2] WITH (NOLOCK) ON [tmk].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a3] WITH (NOLOCK) ON [tmk].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a4] WITH (NOLOCK) ON [tmk].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [dbo].[tblAttorney] [a5] WITH (NOLOCK) ON [tmk].[Attorney5ID] = [a5].[AttorneyID]
	LEFT JOIN [dbo].[tblTimeTracker] [tt] WITH (NOLOCK) ON [ct].[CostTrackId] = [tt].[CostTrackId] AND [tt].SystemType='T' AND [ct].CostType='Hours'
	LEFT JOIN [dbo].[tblAttorney] [tta] WITH (NOLOCK) ON [tt].[AttorneyID] = [tta].[AttorneyID]

	UNION ALL 
	SELECT [ct].[CostTrackId], [g].[MatId] AS [Id], 'G' AS [SysType], 'Gen Matters' AS [SystemCaption], ISNULL([g].[MatterType], '') AS [TitleCaption]
		, [g].[MatterTitle] AS [Title]
        , [g].[CaseNumber]
        , isnull([gc].[Country],'') as [Country]
		--, dbo.fnGetGMMatterCountries([g].[MatId],0) AS [Country]
        , isnull([gctry].[CountryName],'') as [CountryName]	
		--, dbo.fnGetGMMatterCountries([g].[MatId],1) AS [CountryName]
        , [g].[SubCase], isnull([g].[MatterType],'') as [CaseType]
        , [ct].[CostType]
		, [ct].[PayDate]	-- CASE WHEN [ct].[PayDate] IS NULL THEN '1/1/1920' ELSE [ct].[PayDate] END AS [PayDate]
        , [ct].[InvoiceAmount], [ct].[InvoiceNumber]
        , [ct].[InvoiceDate]
        , CASE WHEN [ct].[NetCost] IS NULL THEN 0.00 ELSE [ct].[NetCost] END AS [NetCost]
        , [ct].[ExchangeRate]
        , CASE WHEN @PrintRemarks <> 0 THEN IIF(@ElementOutput=1, left(ISNULL([ct].[Remarks],''), 32767),[ct].[Remarks]) ELSE '' END AS [Remarks]
        , [cl].[Client], [cl].[ClientName], [a].[Agent], [a].[AgentName]
        , '' AS [Owners], '' AS [OwnerNames]
        , '' AS [Attorney1], '' AS [Attorney2], '' AS [Attorney3], '' AS [Attorney4], '' AS [Attorney5], [g].[RespOffice]
        , '' AS [Goods]
        , [g].[ClientRef]
        , [g].ReferenceNumber as [AgentRef]
		, [tta].Attorney AS TimeTrackerAttorney
        , ShowTimeTrackerAttorney = Case When exists(select 1 from @t [t2] INNER JOIN [tblGMCostTracking] [ct2]  WITH (NOLOCK) ON [ct2].[CostTrackID] = [t2].[Id] AND [t2].[SysType] = 'G' AND ct2.CostType='Hours' AND ct2.MatId=ct.MatId) Then '1' else '0' end
		, [CaseNumberCountrySubCase] = [g].[CaseNumber] + isnull(' ' + [gc].[Country],'') + isnull(' ' + [g].[SubCase], '')
	FROM @t [t]
	INNER JOIN [tblGMCostTracking] [ct]  WITH (NOLOCK) ON [ct].[CostTrackID] = [t].[Id] AND [t].[SysType] = 'G'
	INNER JOIN [tblGMMatter] [g] WITH (NOLOCK) ON [g].[MatId] = [ct].[MatId]
	LEFT JOIN [tblClient] [cl] WITH (NOLOCK) ON [g].[ClientID] = [cl].[ClientID]
    LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ct].[AgentID] = [a].[AgentID]
	left join [tblGMMatterCountry] [gc] WITH (NOLOCK) on [g].[MatId] = [gc].[MatId] and @SortOrder = 4
	left join [tblGMCountry] [gctry] with (nolock) on [gc].[Country] = [gctry].[Country] and @SortOrder = 4
	LEFT JOIN [dbo].[tblTimeTracker] [tt] WITH (NOLOCK) ON [ct].[CostTrackId] = [tt].[CostTrackId] AND [tt].SystemType='G' AND [ct].CostType='Hours'
	LEFT JOIN [dbo].[tblAttorney] [tta] WITH (NOLOCK) ON [tt].[AttorneyID] = [tta].[AttorneyID]
	) AS [CostTracking]
	--@SortOrder int = 1 -- 1 by Case Number, 2 by Client, 3 by Invoice Date, 4 by Country, 5 by Cost Type, 6 by Payment Date, 7 by Matter Type, 8 invoice no
	cross apply (
		values( case	when @SortOrder = 2 then isnull([CostTracking].[ClientName], '')
						when @SortOrder = 3 then convert(varchar(30), [CostTracking].[InvoiceDate], 21) 
						when @SortOrder = 4 then isnull([CostTracking].[CountryName], '')
						when @SortOrder = 5 then isnull([CostTracking].[CostType], '')
						when @SortOrder = 6 then convert(varchar(30), [CostTracking].[PayDate], 21) 
						when @SortOrder = 7 then isnull([CostTracking].[TitleCaption], '')
						when @SortOrder = 8 then isnull([CostTracking].[InvoiceNumber], '')
						else isnull([CostTracking].[CaseNumber], '') 
				end		
		)
		) as SortOrder(Sort)
	order by [SortOrder].[Sort], [CostTracking].[CaseNumber], [CostTracking].[Country], [CostTracking].[SubCase]

GO
/* ethan 20240321 end */

/* ronald 20240322*/
IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND OBJECT_ID = OBJECT_ID('procDataImport_IDSRef'))
   drop proc procDataImport_IDSRef
go

IF TYPE_ID(N'TVP_DataImport_IDSRef') IS not null
begin
  DROP TYPE [dbo].[TVP_DataImport_IDSRef]
  CREATE TYPE [dbo].[TVP_DataImport_IDSRef] AS TABLE(
	[CaseNumber] [varchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [varchar](8) NULL,
	[RefCaseNumber] [varchar](25) NULL,
	[RefCountry] [varchar](5) NOT NULL,
	[RefSubCase] [varchar](8) NULL,
	[Applicable] [bit] NOT NULL,
	[RefPublicationNumber] [varchar](20) NULL,
	[RefPublicationDate] [datetime2](7) NULL,
	[RefPatentNumber] [varchar](20) NULL,
	[RefIssueDate] [datetime2](7) NULL,
	[RefApplicantName] [varchar](100) NULL,
	[RefSource] [varchar](20) NULL,
	[RefDate] [datetime2](7) NULL,
	[IDSFileDate] [datetime2](7) NULL,
	[HasTranslation] [bit] NULL,
	[ReliedUpon] [bit] NULL,
	[KindCode] [varchar](2) NULL,
	[Remarks] [nvarchar](max) NULL,
	[RefPages] [nvarchar](128) NULL,
	[cpi_rowno] [int] NULL
)
end
GO

create or ALTER PROCEDURE [dbo].[procDataImport_IDSRef] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_IDSRef readonly
		
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_IDSRef 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @AllApplicable bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end
   Set @AllApplicable=case when JSON_VALUE(@Options,'$.AllApplicable') = 'true' then 1 else 0 end
   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set 
			SubCase=isnull(SubCase,''),
			RefCaseNumber=isnull(RefCaseNumber,''),
			RefSubCase=isnull(RefSubCase,''),
			RefPublicationNumber=isnull(RefPublicationNumber,''),
			RefPatentNumber=isnull(RefPatentNumber,'')

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase
	   Where ca.AppId is null

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, 'Reference ' + @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.RefCaseNumber and ca.Country=list.RefCountry and ca.SubCase=list.RefSubCase
	   Where list.RefCaseNumber > '' and ca.AppId is null

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- log duplicate entries
	   Select CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber Having Count(*) > 1
	   Select tmp.CaseNumber,	tmp.Country, tmp.SubCase, tmp.RefCaseNumber, tmp.RefCountry, tmp.RefSubCase, tmp.RefPublicationNumber, tmp.RefPatentNumber,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and	tmp.Country=list.Country and tmp.SubCase=list.SubCase and tmp.RefCaseNumber=list.RefCaseNumber and 
	   tmp.RefCountry=list.RefCountry and tmp.RefSubCase=list.RefSubCase  and 
	   tmp.RefPublicationNumber=list.RefPublicationNumber and tmp.RefPatentNumber=list.RefPatentNumber

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.RefCaseNumber, dupes.RefCountry, dupes.RefSubCase, dupes.RefPublicationNumber, dupes.RefPatentNumber),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From vwPatIDSDataImportReferences ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.RelCaseNumber=list.RefCaseNumber and  ids.RelCountry=list.RefCountry and ids.RelSubCase=list.RefSubCase and
					ids.RelatedPubNumber=list.RefPublicationNumber and ids.RelatedPatNumber=list.RefPatentNumber))
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.RefCaseNumber, dupes.RefCountry, dupes.RefSubCase, dupes.RefPublicationNumber, dupes.RefPatentNumber),dupes.RowNo+1 From 
			  (Select CaseNumber, Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From vwPatIDSDataImportReferences ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.RelCaseNumber=list.RefCaseNumber and  ids.RelCountry=list.RefCountry and ids.RelSubCase=list.RefSubCase and
					ids.RelatedPubNumber=list.RefPublicationNumber and ids.RelatedPatNumber=list.RefPatentNumber)
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End

	   If (@AllApplicable=1)
	   Begin
			Update #tmpDataImportList
			Set Applicable = 1
			Where Applicable IS NULL OR Applicable = 0
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran   


	   Insert Into tblPatIDSRelatedCases(RelatedAppId,AppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,MatchTypeUsed
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,RelatedDateFiled
           ,ReferenceSrc,ReferenceDate,ActiveSwitch,HasTranslation,ReliedUpon,KindCode,Remarks,RefPages, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select case when ca2.AppId is null then 0 else ca2.AppId end,ca.AppId,src.RefCaseNumber,src.RefCountry,src.RefSubCase,'Cited'
           ,src.RefPublicationNumber,src.RefPublicationDate,src.RefPatentNumber,src.RefIssueDate,src.RefApplicantName,src.IDSFileDate
           ,src.RefSource,src.RefDate,isnull(src.Applicable,0),isnull(src.HasTranslation,0),isnull(src.ReliedUpon,0),src.KindCode,src.Remarks,src.RefPages,'Imp',
		   @CreatedBy,@CreatedBy,@ImportDate,@ImportDate
        From #tmpDataImportList src 
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and ca.SubCase=src.SubCase
		Left Join tblPatCountryApplication ca2 on ca2.CaseNumber=src.RefCaseNumber and ca2.Country=src.RefCountry and ca2.SubCase=src.RefSubCase
	    Where Not Exists(Select 1 From vwPatIDSDataImportReferences ids Where ids.CaseNumber=src.CaseNumber and	ids.Country=src.Country and
		            ids.SubCase=src.SubCase and ids.RelCaseNumber=src.RefCaseNumber and  ids.RelCountry=src.RefCountry and ids.RelSubCase=src.RefSubCase and
					ids.RelatedPubNumber=src.RefPublicationNumber and ids.RelatedPatNumber=src.RefPatentNumber) and					
					Not Exists(Select * From (Select CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	Country, SubCase, RefCaseNumber, RefCountry, RefSubCase, RefPublicationNumber, RefPatentNumber) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase and 
							   dupes.RefCaseNumber=src.RefCaseNumber and dupes.RefCountry=src.RefCountry and dupes.RefSubCase=src.RefSubCase and
							   dupes.RefPublicationNumber=src.RefPublicationNumber and dupes.RefPatentNumber=src.RefPatentNumber and dupes.MaxRowNo=src.RowNo)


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
go

IF EXISTS (SELECT * FROM sys.objects WHERE type = 'P' AND OBJECT_ID = OBJECT_ID('procDataImport_IDSNonPat'))
   drop proc procDataImport_IDSNonPat
go

IF TYPE_ID(N'TVP_DataImport_IDSNonPat') IS not null
begin
  DROP TYPE [dbo].[TVP_DataImport_IDSNonPat]
  CREATE TYPE [dbo].[TVP_DataImport_IDSNonPat] AS TABLE(
	[CaseNumber] [varchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [varchar](8) NULL,
	[NonPatentLiteratureInfo] [nvarchar](max) NOT NULL,
	[Applicable] [bit] NOT NULL,
	[RefSource] [nvarchar](20) NULL,
	[RefDate] [datetime2](7) NULL,
	[IDSFileDate] [datetime2](7) NULL,
	[HasTranslation] [bit] NULL,
	[Remarks] [nvarchar](max) NULL,
	[cpi_rowno] [int] NULL
  )
end
GO

create or ALTER  PROCEDURE [dbo].[procDataImport_IDSNonPat] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(50)=null,
		@List as TVP_DataImport_IDSNonPat readonly
		
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_DataImport_IDSNonPat 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @CaseNumberLabel varchar(50)

   Set @ImportDate=getdate()
   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end

   Begin Try

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo Into #tmpDataImportList  from @List 
	   Select *, cpi_rowno as RowNo Into #tmpDataImportList  from @List 

	   Update #tmpDataImportList Set SubCase='' where SubCase is null

	   Select @CaseNumberLabel=OptionValue from tblPubOptions where OptionKey='PMS' and OptionSubKey='LabelCaseNumber'

       Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, @CaseNumberLabel + ' + Country + Sub Case is not on file.',list.RowNo+1 From #tmpDataImportList list
	   Left Join tblPatCountryApplication ca on ca.CaseNumber=list.CaseNumber and ca.Country=list.Country and ca.SubCase=list.SubCase
	   Where ca.AppId is null

	   If Exists(Select 1 From @tmpError)
	    Begin
			 Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Validation issues: 1',12,1)
			 Return
	    End		     

	   -- log duplicate entries
	   Select CaseNumber,	Country, SubCase, NonPatentLiteratureInfo, Count(*) as DupeCount Into #tmpDataImportDupes From #tmpDataImportList 
	   Group By CaseNumber,	Country, SubCase, NonPatentLiteratureInfo Having Count(*) > 1
	   Select tmp.CaseNumber,	tmp.Country, tmp.SubCase, tmp.NonPatentLiteratureInfo,list.RowNo Into #dupes 
	   From #tmpDataImportDupes tmp Inner Join #tmpDataImportList list On 
	   tmp.CaseNumber=list.CaseNumber and	tmp.Country=list.Country and tmp.SubCase=list.SubCase 
	   and tmp.NonPatentLiteratureInfo=list.NonPatentLiteratureInfo

	   If (@IgnoreDupes=0) 
	   Begin
		  Declare @WithError bit
	    If Exists(Select 1 From #tmpDataImportDupes) 
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Duplicate entries:  %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.NonPatentLiteratureInfo),dupes.MaxRowNo+1 From  
				   (Select CaseNumber,	Country, SubCase, NonPatentLiteratureInfo,Max(RowNo) as MaxRowNo From #dupes 
				   group by CaseNumber,	Country, SubCase, NonPatentLiteratureInfo) dupes
			  Set @WithError=1
		  End
	
		  If Exists(Select 1 From #tmpDataImportList list Where Exists(Select 1 From (
						Select ca.CaseNumber, ca.Country,ca.SubCase, l.NonPatLiteratureInfo
                        From tblPatAppNonPatLiterature l  Inner Join tblPatCountryApplication ca on l.AppId=ca.AppId
			  ) ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.NonPatLiteratureInfo=list.NonPatentLiteratureInfo)) 					
		  Begin
			  Insert Into tblDataImportErrorLog(ImportId,ErrorType,Error,[Row])
			  Select @ImportId,4, FormatMessage('Record already exists in the database: %s %s %s %s',dupes.CaseNumber,	dupes.Country, dupes.SubCase, dupes.NonPatentLiteratureInfo),dupes.RowNo+1 From  
			  (Select CaseNumber, Country, SubCase, NonPatentLiteratureInfo, RowNo From #tmpDataImportList  list   
			  Where Exists(Select 1 From (
						Select ca.CaseNumber, ca.Country,ca.SubCase, l.NonPatLiteratureInfo
                        From tblPatAppNonPatLiterature l  Inner Join tblPatCountryApplication ca on l.AppId=ca.AppId
			  ) ids Where ids.CaseNumber=list.CaseNumber and	ids.Country=list.Country and
		            ids.SubCase=list.SubCase and ids.NonPatLiteratureInfo=list.NonPatentLiteratureInfo) 
			  ) dupes
			  Set @WithError=1
		  End	  

		  If (@WithError=1) 
		  Begin
			 RaisError('Duplicate Entry',12,1)
			 return
		  End
	     
	   End
   
	   Select Top 1 @CreatedBy = Left(Value,20) FROM STRING_SPLIT(@CreatedBy, '@')
	   Begin Tran

	   Insert Into tblPatAppNonPatLiterature(AppId
           ,NonPatLiteratureInfo
           ,RelatedDateFiled
           ,ReferenceDate
           ,ReferenceSrc
		   ,ActiveSwitch
		   ,HasTranslation
		   ,Remarks
           ,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
        Select ca.AppId, src.NonPatentLiteratureInfo, src.IDSFileDate, src.RefDate, src.RefSource,isnull(src.Applicable,1), isnull(src.HasTranslation,0),
		       src.Remarks, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate
        From #tmpDataImportList src 
		Inner Join tblPatCountryApplication ca on ca.CaseNumber=src.CaseNumber and ca.Country=src.Country and ca.SubCase=src.SubCase
	    Where Not Exists(Select 1 From (Select ca.CaseNumber, ca.Country,ca.SubCase, l.NonPatLiteratureInfo
                        From tblPatAppNonPatLiterature l  Inner Join tblPatCountryApplication ca on l.AppId=ca.AppId) ids Where ids.CaseNumber=src.CaseNumber and	ids.Country=src.Country and
		            ids.SubCase=src.SubCase and ids.NonPatLiteratureInfo=src.NonPatentLiteratureInfo) and					
					Not Exists(Select * From (Select CaseNumber,	Country, SubCase, NonPatentLiteratureInfo,Max(RowNo) as MaxRowNo From #dupes 
					           group by CaseNumber,	Country, SubCase, NonPatentLiteratureInfo) dupes 
							   Where 
							   dupes.CaseNumber=src.CaseNumber and dupes.Country=src.Country and dupes.SubCase=src.SubCase and 
							   dupes.NonPatentLiteratureInfo=src.NonPatentLiteratureInfo and dupes.MaxRowNo=src.RowNo)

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
go


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER PROCEDURE [dbo].[procPatIDSRelatedCases](
   @Action int,
   @AppId int=0,
   @RelatedCasesId int=0,
   @RelatedBy varchar(1)='C'
) AS

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

-- ctry app IDS grid
If @Action=0
Begin
  Select RelatedCasesId, AppId, RelatedAppId, ActiveSwitch, MatchTypeUsed, 
		   Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate, 
		   RelatedCaseNumber, RelatedCountry, RelatedSubCase,
		   RelatedAppNumber, RelatedFilDate, isnull(RelatedPubNumber,'') as RelatedPubNumber, 
		   RelatedPubDate, isnull(RelatedPatNumber,'') as RelatedPatNumber, RelatedIssDate,
		   RelatedDateFiled,ForeignDate,ReferenceSrc,ReferenceDate,ReliedUpon,DocURL,DocTitle,
		   RelatedFirstNamedInventor, KindCode, RefPages,HasTranslation,FileId,DocFilePath, DataSource,tStamp,
		   null as MetaUpdate,ExaminerDocDate,CPCClass,USClass
	From vwPatIDSRelatedCasesUnion Where AppIDConnect=@AppId
End
Else If (@Action=1) Begin
	Declare @CaseNumber varchar(25)
	Declare @FamilyNumber varchar(25)
	Declare @RelatedPubNumber varchar(20)
	Declare @RelatedPatNumber varchar(20)
	Declare @InvId int

	-- source
    Select @RelatedPatNumber=ids.RelatedPatNumber, @RelatedPubNumber=RelatedPubNumber From tblPatIDSRelatedCases ids Where ids.RelatedCasesId=@RelatedCasesId

	-- faster doing like this than single query
	Select @InvId=ca.InvId, @CaseNumber=inv.CaseNumber,@FamilyNumber=inv.FamilyNumber From 
	tblPatCountryApplication ca Inner Join  tblPatInvention inv ON ca.InvID = inv.InvID Where ca.AppId=@AppId

	If @RelatedBy='C'
	  Select ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,ca.CaseType,ca.ApplicationStatus,AppNumber,PatNumber
	  From tblPatCountryApplication ca 
	  Inner Join  tblPatInvention inv ON ca.InvID = inv.InvID
	  Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
	  Where st.ActiveSwitch=1 and inv.CaseNumber=@CaseNumber and ca.AppId <> @AppId
	  and Not Exists(Select 1 from tblPatIDSRelatedCases rc Where  
				rc.AppId = ca.AppId and
				isnull(dbo.fnGetNumberfromData(@RelatedPatNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPatNumber),'') and
				isnull(dbo.fnGetNumberfromData(@RelatedPubNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPubNumber),'')	
	  )
	  Order by ca.CaseNumber,ca.Country,ca.Subcase

    Else If @RelatedBy='F'
	  Select ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,ca.CaseType,ca.ApplicationStatus,AppNumber,PatNumber
	  From tblPatCountryApplication ca 
	  Inner Join  tblPatInvention inv ON ca.InvID = inv.InvID
	  Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
	  Where st.ActiveSwitch=1 and ca.AppId <> @AppId and inv.FamilyNumber=@FamilyNumber and inv.FamilyNumber > ''
	  and Not Exists(Select 1 from tblPatIDSRelatedCases rc Where  
				rc.AppId = ca.AppId and
				isnull(dbo.fnGetNumberfromData(@RelatedPatNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPatNumber),'') and
				isnull(dbo.fnGetNumberfromData(@RelatedPubNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPubNumber),'')	
	  )
	  Order by ca.CaseNumber,ca.Country,ca.Subcase

    Else If @RelatedBy='K'
	  Select ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,ca.CaseType,ca.ApplicationStatus,AppNumber,PatNumber
	  From tblPatCountryApplication ca 
	  Inner Join  tblPatInvention inv ON ca.InvID = inv.InvID
	  Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
	  Where st.ActiveSwitch=1 and ca.AppId <> @AppId and 
	  Exists(Select 1 from tblPatKeyword fkwd where fkwd.InvId=inv.InvId and exists(Select 1 from tblPatKeyword skwd where skwd.InvId=@InvId and skwd.Keyword=fkwd.Keyword))
	  and Not Exists(Select 1 from tblPatIDSRelatedCases rc Where  
				rc.AppId = ca.AppId and
				isnull(dbo.fnGetNumberfromData(@RelatedPatNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPatNumber),'') and
				isnull(dbo.fnGetNumberfromData(@RelatedPubNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPubNumber),'')	
	  )
	  Order by ca.CaseNumber,ca.Country,ca.Subcase

	  Else If @RelatedBy='R'
	  Select ca.AppId,ca.CaseNumber,ca.Country,ca.SubCase,ca.CaseType,ca.ApplicationStatus,AppNumber,PatNumber
	  From tblPatCountryApplication ca 
	  Inner Join  tblPatInvention inv ON ca.InvID = inv.InvID
	  Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
	  Where st.ActiveSwitch=1 and ca.AppId <> @AppId and 
	  Exists(Select 1 from tblPatAppRelatedCases rcs where rcs.AppId=@AppId and rcs.RelatedAppId=ca.AppId)
	  and Not Exists(Select 1 from tblPatIDSRelatedCases rc Where  
				rc.AppId = ca.AppId and
				isnull(dbo.fnGetNumberfromData(@RelatedPatNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPatNumber),'') and
				isnull(dbo.fnGetNumberfromData(@RelatedPubNumber),'') = isnull(dbo.fnGetNumberfromData(rc.RelatedPubNumber),'')	
	  )
	  Order by ca.CaseNumber,ca.Country,ca.Subcase

End
go

/* ronald 20240322 end*/


/* jay 3/22/2024 begin */
ALTER TABLE dbo.[tblDocDocument] DROP COLUMN IF EXISTS [StorageDocumentId]
GO
/* jay 3/22/2024 end */

/* jay 03/22/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-03-22'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 03/22/2024 end */
