/* Yi 12/13/2023 TL multiselect */
/****** Object:  View [dbo].[vwTLBiblioUpdate]    Script Date: 12/11/2023 12:33:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER view [dbo].[vwTLBiblioUpdate]
as
Select 
 s.TLTmkId, 
 s.TMSTmkId, 
 s.TMSCaseNumber, 
 s.TMSCountry, 
 s.TMSSubCase, 
 s.TMSCaseType, 
 s.TMSAppNo, 
 s.TMSPubNo, 
 s.TMSRegNo, 
 s.TMSFilDate, 
 s.TMSPubDate, 
 s.TMSRegDate, 
 s.TMSAllowanceDate, 
 s.TLAppNo, 
 s.TLPubNo, 
 s.TLRegNo, 
 s.TLFilDate, 
 s.TLPubDate, 
 s.TLRegDate, 
 s.TLAllowanceDate, 
 s.UpdateAppNo, 
 s.UpdatePubNo, 
 s.UpdateRegNo, 
 s.UpdateFilDate, 
 s.UpdatePubDate, 
 s.UpdateRegDate, 
 s.UpdateAllowanceDate, 
 s.UpdateGoods, 
 s.MarkAppNo,
 s.MarkPubNo,
 s.MarkRegNo,
 s.MarkFilDate,
 s.MarkPubDate,
 s.MarkRegDate,
 s.MarkAllowanceDate,
 s.UpdateGoodsCount,
 isnull(s.Exclude,0) as Exclude, 
  cast(s.LastWebUpdate as datetime2) as LastWebUpdate,
 t.RespOffice,
 t.ClientId,
 t.AgentId,
 t.Attorney1Id,
 t.Attorney2Id,
 t.Attorney3Id,
 ts.ActiveSwitch,
 t.TrademarkName,
 s.tStamp
 From tblTLSearch s
 Inner join tblTmkTrademark t on s.TMSTmkId=t.TmkId
 INNER JOIN tblTmkTrademarkStatus ts ON t.TrademarkStatus = ts.TrademarkStatus
 Where s.MarkAppNo > '' or  s.MarkPubNo > '' or s.MarkRegNo > '' or s.MarkFilDate > '' or 
 s.MarkPubDate > '' or s.MarkRegDate > '' or s.MarkAllowanceDate > '' or s.UpdateGoodsCount > 0 
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[procTLUpdateBiblio]
	@TLTmkId int=0,
	@UpdatedBy varchar(25),
	@Result int Output,
	@LastWebUpdateFrom datetime = null,
	@LastWebUpdateTo datetime = null,
	@TMSCaseNumber varchar(25) = null,
	@Client varchar(max) = null,
	@ActiveSwitch bit = 0,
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


/* get old and new values, get update flags for each field */
Select 
		t1.TLTmkId, t2.TmkId, t2.TrademarkStatus as NewTrademarkStatus,t2.TrademarkStatus as OldTrademarkStatus,
		t2.AppNumber as OldAppNo, t2.PubNumber as OldPubNo, t2.RegNumber as OldRegNo,
		t1.TLAppNo as NewAppNo, t1.TLPubNo as NewPubNo, t1.TLRegNo as NewRegNo,
		t2.FilDate as OldFilDate, t2.PubDate as OldPubDate, t2.RegDate as OldRegDate, t2.AllowanceDate as OldAllowanceDate,
		t1.TLFildate as NewFilDate, t1.TLPubDate as NewPubDate, t1.TLRegDate as NewRegDate, t1.TLAllowanceDate as NewAllowanceDate,
		t2.PriDate as OldPriDate, t2.LastRenewalDate as OldLastRenewalDate, t2.NextRenewalDate as OldNextRenewalDate,
		t1.UpdateAppNo, t1.UpdatePubNo,	t1.UpdateRegNo,	t1.UpdateFildate,  t1.UpdatePubDate,
		UpdateRegDate,UpdateAllowanceDate, UpdateGoods Into #tmpTLUpdTmkBiblio
from tblTLSearch t1 With (Nolock)
	inner join tblTmkTrademark t2 With (Nolock) on t1.TMSTmkID = t2.TmkId
    left join tblClient t3 With (Nolock) on t2.ClientId = t3.ClientId
	inner join @TLTmkIds t4 on t4.Id=t1.TLTmkId
	INNER JOIN tblTmkTrademarkStatus t5 WITH (NOLOCK) ON t2.TrademarkStatus = t5.TrademarkStatus
	Where (t1.Exclude = 0  or t1.Exclude is null)  and 	(@TMSCaseNumber is null or t2.CaseNumber = @TMSCaseNumber) and
		    (@Client is null or @Client LIKE '%"' + t3.Client + '"%') and
		    (@TMSCountry is null or @TMSCountry LIKE '%"' + t1.TMSCountry + '"%') and
		    (@LastWebUpdateFrom is null or t1.LastWebUpdate >= @LastWebUpdateFrom) and 
		    (@LastWebUpdateTo is null or t1.LastWebUpdate <= @LastWebUpdateTo) AND
			(@ActiveSwitch = 0 or t5.ActiveSwitch = @ActiveSwitch)


Set @Result=1

/* return immediately when nothing to update*/
If not exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateAppno = 1 or  UpdateFilDate = 1 or UpdatePubNo = 1 or UpdatePubDate = 1 
	or UpdateRegNo = 1 or UpdateRegDate = 1 or UpdateAllowanceDate = 1 or UpdateGoods = 1) 
Begin
  Set @Result=0
  Return
End
	
 
/*
	FIELD CODES FOR LOGS:
		AN - AppNo
		FD - FilDate
		PN - PubNo
		PD - PubDate
		RD - RegDate
		RN - RegNo
		WD - AllowanceDate
*/
Declare @ChangeDate datetime = getdate()

/* automatically determine trademark status based on existing and new values*/
Update t set t.NewTrademarkStatus = case when st.CPiTmkStatus = 1 or st.TrademarkStatus='Allowed' then 
	            Case 
					When (t.OldRegDate Is Not Null OR isnull(t.OldRegNo,'') > '' or (t.UpdateRegNo = 1 and t.NewRegNo > '') or (t.UpdateRegDate = 1 and t.NewRegDate is not null)) Then 'Registered'
					When (t.OldAllowanceDate Is Not Null  or (t.UpdateAllowanceDate = 1 and t.NewAllowanceDate is not null)) Then 'Allowed'
					When (t.OldPubDate Is Not Null OR isnull(t.OldPubNo,'') > '' or (t.UpdatePubDate = 1 and t.NewPubDate is not null) or (t.UpdatePubNo = 1 and t.NewPubNo > '')) Then 'Published'
					When (t.OldFilDate Is Not Null OR isnull(t.OldAppNo,'') > '') Then 'Pending'
					Else 'Unfiled'
				End
				else t.OldTrademarkStatus end
	from #tmpTLUpdTmkBiblio t 
	     inner join tblTmkTrademarkStatus st With (Nolock) on st.TrademarkStatus=t.OldTrademarkStatus

Begin Try

	Begin Transaction
	
	/* update trademark record*/
	Update tmk
		set AppNumber = case when t.UpdateAppno = 1 then t.NewAppNo else AppNumber end,
			PubNumber = case when t.UpdatePubNo = 1 then t.NewPubNo else PubNumber end,
			RegNumber = case when t.UpdateRegNo = 1 then t.NewRegNo else RegNumber end,
			FilDate = case when t.UpdateFilDate = 1 then t.NewFilDate else FilDate end,
			PubDate = case when t.UpdatePubDate = 1 then t.NewPubDate else PubDate end,
			RegDate = case when t.UpdateRegDate = 1 then t.NewRegDate else RegDate end,
			AllowanceDate = case when t.UpdateAllowanceDate = 1 then t.NewAllowanceDate else AllowanceDate end,
			TrademarkStatus = t.NewTrademarkStatus,
			TrademarkStatusDate = case when TrademarkStatus <> t.NewTrademarkStatus then DateAdd(Day, 0, DateDiff(Day, 0, getdate())) else TrademarkStatusDate end,   
			UpdatedBy = @UpdatedBy, 
			LastUpdate = @ChangeDate
    From tblTmkTrademark tmk inner join #tmpTLUpdTmkBiblio t on tmk.TmkId=t.TmkId
	
	Update s
		set TMSAppNo = case when t.UpdateAppno = 1 then t.NewAppNo else TMSAppNo end,
			TMSPubNo = case when t.UpdatePubNo = 1 then t.NewPubNo else TMSPubNo end,
			TMSRegNo = case when t.UpdateRegNo = 1 then t.NewRegNo else TMSRegNo end,
			TMSStdAppNo = case when t.UpdateAppno = 1 then TLStdAppNo else TMSStdAppNo end,
			TMSStdPubNo = case when t.UpdatePubNo = 1 then TLStdPubNo else TMSStdPubNo end,
			TMSStdRegNo = case when t.UpdateRegNo = 1 then TLStdRegNo else TMSStdRegNo end,
			TMSFilDate = case when t.UpdateFilDate = 1 then t.NewFilDate else TMSFilDate end,
			TMSPubDate = case when t.UpdatePubDate = 1 then t.NewPubDate else TMSPubDate end,
			TMSRegDate = case when t.UpdateRegDate = 1 then t.NewRegDate else TMSRegDate end,
			TMSAllowanceDate = case when t.UpdateAllowanceDate = 1 then t.NewAllowanceDate else TMSAllowanceDate end
	From tblTLSearch s inner join #tmpTLUpdTmkBiblio t on s.TMSTmkId=t.TmkId

	   
    Declare @JobId int
	Declare @UpdateSource char(1)='I'
	Declare @RecCount int
	Select @RecCount = Count(*) from @TLTmkIds

	if (@RecCount > 1) 
	   Set @UpdateSource='M'

    Insert Into tblTLJob(SchedId,JobDesc,JobUser,JobSource,JobType,CurrTaskStatus) Values(0,'Biblio Update',@UpdatedBy,@UpdateSource,5,'')
    Set @JobId =  scope_identity()
	Set @Result=@JobId
	
	
	/* create logs for each field on biblio	*/			
	Insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
		Select TmkId, @ChangeDate, 'AN', TLTmkId, OldAppNo, NewAppNo, @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdateAppNo = 1

	Insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'FD', TLTmkId, dbo.fnFormatDateToDisplay(OldFilDate), dbo.fnFormatDateToDisplay(NewFilDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdateFilDate = 1

	Insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
		Select TmkId, @ChangeDate, 'PN', TLTmkId, OldPubNo, NewPubNo, @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdatePubNo = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'PD', TLTmkId, dbo.fnFormatDateToDisplay(OldPubDate), dbo.fnFormatDateToDisplay(NewPubDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdatePubDate = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'RN', TLTmkId, OldRegNo, NewRegNo, @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
    From #tmpTLUpdTmkBiblio Where UpdateRegNo = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus,OldNextRenewalDate)
			Select TmkId, @ChangeDate, 'RD', TLTmkId, dbo.fnFormatDateToDisplay(OldRegDate), dbo.fnFormatDateToDisplay(NewRegDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus,OldNextRenewalDate
    From #tmpTLUpdTmkBiblio Where UpdateRegDate = 1

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'WD', TLTmkId, dbo.fnFormatDateToDisplay(OldAllowanceDate), dbo.fnFormatDateToDisplay(NewAllowanceDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
	From #tmpTLUpdTmkBiblio Where UpdateAllowanceDate = 1


	/* update goods, log changes to log table */
	if Exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateGoods=1)  
	begin
		declare @GoodsTempTable table (TmkId int, ClassId varchar(5), Goods nvarchar(max))

        insert into @GoodsTempTable (TmkId, ClassId, Goods)
		select s.TMSTmkID, t2.ClassId, t1.Goods
        from tblTLSearchGoods t1 With (Nolock)
					inner join (select sg.*,cast(sg.class as int) as intclass  from tblTmkStandardGood sg where ISNUMERIC(class)=1 and Class not like '%.%') t2
					 on t2.intclass=cast(t1.class as int)
					 inner join tblTLSearch s With (Nolock) on s.TLTmkId=t1.TLTmkId
					left outer join tblTmkTrademarkClass t3 With (Nolock) on  t2.ClassId = t3.ClassId and t3.TmkId=s.TMSTmkId
					inner join #tmpTLUpdTmkBiblio t4 on t4.TmkId=s.TMSTmkId
		where t2.classtype = 'Int.'
					and IsNumeric(t1.Class) = 1
					and t3.TmkId is null       
			
		insert into tblTmkTrademarkClass (TmkId, ClassId, Goods)
		select t1.TmkId, ClassId, Goods
		from @GoodsTempTable t1 inner join #tmpTLUpdTmkBiblio t2 on t1.TmkId=t2.TmkId
		
		insert into tblTLUpdLogGoods (TMSTmkID, ChangeDate, Class, TMSClassID, TLTmkID, Goods, UpdateSource, ChangedBy, JobId)
		select t1.TmkId, @ChangeDate, t1.ClassId, t1.ClassId , t2.TLTmkId, Goods, @UpdateSource, @UpdatedBy, @JobId
		from @GoodsTempTable t1 inner join #tmpTLUpdTmkBiblio t2 on t1.TmkId=t2.TmkId
	end

	/* Generate Law Actions when date fields are changed*/
	if Exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateFilDate = 1 or UpdatePubDate = 1 or UpdateRegDate = 1 or UpdateAllowanceDate = 1)  
	begin


        Declare  @TmkId int, @IsChgFilDate as bit, @IsChgPubDate as bit, @IsChgRegDate as bit
		Declare @IsChgAllowanceDate as bit, @IsChgLastRenewalDate as bit, @IsChgNextRenewalDate as bit
		Declare @OldLastRenewalDate date


		declare rst cursor for select t.TmkId,t.UpdateFilDate,t.UpdatePubDate,t.UpdateRegDate,t.UpdateAllowanceDate,
		                              Case When tmk.NextRenewalDate Is Null then 1 else 0 end,tmk.LastRenewalDate From #tmpTLUpdTmkBiblio t Inner Join tblTmkTrademark tmk 
		                              on tmk.TmkId=t.TmkId Where t.UpdateFilDate = 1 or t.UpdatePubDate = 1 or t.UpdateRegDate = 1 or t.UpdateAllowanceDate = 1
		Open rst 
        Fetch Next From rst Into @TmkId,@IsChgFilDate,@IsChgPubDate,@IsChgRegDate,@IsChgAllowanceDate,@IsChgNextRenewalDate,@OldLastRenewalDate

		While @@FETCH_STATUS = 0
        Begin

		    -- if old lastrenewaldate is not null then don't update the next renewal date because this was already updated based on -- last renewal date 
		    Select @IsChgNextRenewalDate=CASE When @IsChgRegDate=1 and @OldLastRenewalDate is null THEN 1 ELSE 0 END

			Declare @TmkIds as TVP_TmkActGen;
			Insert Into @TmkIds(TmkId,IsChgCtryCaseType,IsChgFilDate,IsChgPubDate,IsChgRegDate,IsChgPriDate,IsChgAllowDate,IsChgLastRenDate,IsChgNextRenDate) 
			Values(@TmkId,0,@IsChgFilDate,@IsChgPubDate,@IsChgRegDate,0,@IsChgAllowanceDate,@IsChgLastRenewalDate,@IsChgNextRenewalDate) 

			Exec procTmkGenCountryLawActions @TmkIds = @TmkIds, @Caller = 'ScrUpd', @CreatedBy = @UpdatedBy,@JobId_TL=@JobId

			If @IsChgNextRenewalDate=1
			Begin
				Update tmk Set tmk.NextRenewalDate=d1.DueDate From tblTmkTrademark tmk Inner Join tblTmkActionDue a1 on a1.TmkId=tmk.TmkID
					 Inner Join tblTmkDueDate d1 On d1.ActID=a1.ActId 
				  Where Tmk.TmkId=@TmkId And d1.ActionDue='First Renewal' and a1.ActionType='Renewal' and d1.JobId_TL=@JobId

                Update biblioLog Set biblioLog.NewNextRenewalDate = tmk.NextRenewalDate From tblTLUpdLogBiblio biblioLog Inner Join tblTmkTrademark tmk 
				       on biblioLog.TMSTmkID=tmk.TmkId Where biblioLog.ChangeField='RD'
			End
        
           Fetch Next From rst Into @TmkId,@IsChgFilDate,@IsChgPubDate,@IsChgRegDate,@IsChgAllowanceDate,@IsChgNextRenewalDate,@OldLastRenewalDate
	    End
        Close rst
        DeAllocate rst

	end

	
	-- refresh discrepancy markers
	exec procTLMarkBiblio @Action=3,@TLTmkIds=@TLTmkIds

	-- clear update flags
	Update t1 Set
	    UpdateAppno = 0,
		UpdatePubNo	= 0,
		UpdateRegNo = 0,
		UpdateFilDate = 0,
		UpdatePubDate = 0,
		UpdateRegDate = 0,
		UpdateAllowanceDate = 0,
		UpdateGoods = 0
    from tblTLSearch t1 Inner Join #tmpTLUpdTmkBiblio t2 on t1.TLTmkId=t2.TLTmkId
	
	Commit Transaction
End Try
Begin Catch
	
	RollBack Transaction
	declare @errorMessage varchar(max) = ERROR_MESSAGE()
	RAISERROR (@errorMessage, 12, 1)
	
End Catch
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[procTLUpdateTrademarkName]
	@TLTmkId int=0,
	@UpdatedBy varchar(25),
	@Result int Output,
	@LastWebUpdateFrom datetime = null,
	@LastWebUpdateTo datetime = null,
	@TMSCaseNumber varchar(25) = null,
	@Client varchar(max) = null,
	@ActiveSwitch bit = 0,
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




/* get old and new values, get update flags for each field */
Select 
		t1.TLTmkId, t2.TmkId, t2.TrademarkName as TMSTrademarkName,t5.TrademarkName as PTOTrademarkName	 Into #tmpTLUpdTmkTrademarkName
from tblTLSearch t1 With (Nolock)
	inner join tblTmkTrademark t2 With (Nolock) on t1.TMSTmkID = t2.TmkId
    left join tblClient t3 With (Nolock) on t2.ClientId = t3.ClientId
	inner join @TLTmkIds t4 on t4.Id=t1.TLTmkId
	inner join tblTLSearchTrademarkName t5 on t5.TLTmkId= t1.TLTmkId
	INNER JOIN tblTmkTrademarkStatus t6 WITH (NOLOCK) ON t2.TrademarkStatus = t6.TrademarkStatus
	Where isnull(t1.ExcludeTrademarkName,0) <> 1 and isnull(t1.UpdateTrademarkName,0)=1 and 	(@TMSCaseNumber is null or t2.CaseNumber = @TMSCaseNumber) and
		    (@Client is null or @Client LIKE '%"' + t3.Client + '"%') and
		    (@TMSCountry is null or @TMSCountry LIKE '%"' + t1.TMSCountry + '"%') and
		    (@LastWebUpdateFrom is null or t1.LastWebUpdate >= @LastWebUpdateFrom) and 
		    (@LastWebUpdateTo is null or t1.LastWebUpdate <= @LastWebUpdateTo) and
			(@ActiveSwitch = 0 or t6.ActiveSwitch = @ActiveSwitch)

Set @Result=1

/* return immediately when nothing to update*/
If not exists(Select 1 From #tmpTLUpdTmkTrademarkName) 
Begin
  Set @Result=0
  Return
End
	
Begin Try
    Declare @ChangeDate datetime = getdate()
	 Declare @JobId int
	Declare @UpdateSource char(1)='I'
	Declare @RecCount int
	Select @RecCount = Count(*) from @TLTmkIds

	if (@RecCount > 1) 
	   Set @UpdateSource='M'

	Begin Transaction

	Insert Into tblTLJob(SchedId,JobDesc,JobUser,JobSource,JobType,CurrTaskStatus) Values(0,'Trademark Name Update',@UpdatedBy,@UpdateSource,5,'')
    Set @JobId =  scope_identity()

    Update t1
			Set t1.TrademarkName = t2.PTOTrademarkName,
				UpdatedBy = @UpdatedBy, 
				LastUpdate = @ChangeDate
	  From tblTmkTrademark t1	inner join #tmpTLUpdTmkTrademarkName t2 on t1.TmkId = t2.TmkId 
	  
    Insert into tblTLUpdLogTrademarkName (TMSTmkID, ChangeDate, TLTmkID, OldTrademarkName, NewTrademarkName, UpdateSource, ChangedBy,JobId)
		select TmkId, @ChangeDate, TLTmkId, TMSTrademarkName,PTOTrademarkName, 'M', @UpdatedBy,@JobId
		from #tmpTLUpdTmkTrademarkName

    Update tblTLSearch	Set UpdateTrademarkName = 0 from tblTLSearch t1 Inner join #tmpTLUpdTmkTrademarkName t2 on t1.TLTmkId = t2.TLTmkId
	Commit Transaction

End Try
Begin Catch
	
	RollBack Transaction
	declare @errorMessage varchar(max) = ERROR_MESSAGE()
	RAISERROR (@errorMessage, 12, 1)
	
End Catch
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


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
		BaseDate,  IsElectronic,IsOfficeAction,Remarks, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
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
			@ChangeDate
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
GO
/* Yi 12/13/2023 end */

/* jay 12/14/2023 begin */
DELETE FROM tblCPiUsers
WHERE [Email] LIKE 'jwang%'
GO
/* jay 12/14/2023 end */

/* ronald 12/14/2023*/
IF (TYPE_ID(N'TVP_SharePointToAzureBlobSync') IS NOT NULL)
BEGIN
	DROP TYPE [dbo].[TVP_SharePointToAzureBlobSync]
END
GO

CREATE TYPE [dbo].[TVP_SharePointToAzureBlobSync] AS TABLE(
	
	[Id] [varchar](255) NOT NULL,
	[Name] [varchar](255) NOT NULL,
	[Key] [varchar](255) NOT NULL,
	[DocLibrary] [varchar](255) NOT NULL,
	[DocLibraryFolder] [varchar](255) NOT NULL
)
GO

IF  not EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblSharePointToAzureBlobSyncLog]') AND type in (N'U'))
begin
	CREATE TABLE [dbo].[tblSharePointToAzureBlobSyncLog](
		[LogId] [int] IDENTITY(1,1) NOT NULL,
		[DriveItemId] [nvarchar](255) NULL,
		[FileName] [nvarchar](255) NULL,
		[DocLibrary] [varchar](255) NULL,
		[DocLibraryFolder] [varchar](255) NULL,
		[RecordKey] [varchar](255) NULL,
		[RecordId] [int] NULL,
		[UpdateType] [varchar](1) NULL,
		[SyncToAzure] [bit] NULL,
		[Processed] [bit] NULL,
		[CreatedBy] [nvarchar](20) NULL,
		[UpdatedBy] [nvarchar](20) NULL,
		[DateCreated] [datetime2](7) NULL,
		[LastUpdate] [datetime2](7) NULL
	) ON [PRIMARY]
end
go

CREATE OR ALTER PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly
) 
As 
Begin
    Declare @DocLibrary varchar(255)
	Declare @DocLibraryFolder varchar(255)

	Select Top 1 @DocLibrary=DocLibrary,@DocLibraryFolder=DocLibraryFolder From @List

	Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordKey,UpdateType,Processed,
	CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,@CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
	Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id)

	Update lg Set lg.UpdateType='D', lg.Processed=0 From tblSharePointToAzureBlobSyncLog lg Inner Join 
	(Select * From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary and DocLibraryFolder=@DocLibraryFolder And UpdateType='I' and Processed=1) t1
	On t1.DriveItemId=lg.DriveItemId and not Exists(Select 1 From @List lst Where lst.Id=lg.DriveItemId)
	

End
go

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='SharePointToAzureBlobExtensions'))
  BEGIN
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey,OptionValue, OptionRemarks)
	Values('General', 'SharePointToAzureBlobExtensions', '|pdf|docx|rtf|txt|', 'Sharepoint to Azure blob files to transfer when Cognitive search is enabled')
  END
GO


CREATE OR ALTER PROCEDURE [dbo].[procSharePointToAzureBlobProcess] (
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
	End

    Select LogId,DriveItemId,DocLibrary,DocLibraryFolder, RecordId,UpdateType,FileName From tblSharePointToAzureBlobSyncLog Where DocLibrary=@DocLibrary and 
        SyncToAzure=1 and Processed <> 1 and RecordID > 0  Order by RecordId

End
go

/* ronald 12/14/2023 end*/


/* jay 12/15/2023 begin */
DECLARE @ReleaseDate varchar(10) = '2023-12-15'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 12/15/2023 end */