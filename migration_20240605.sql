/* ronald 05202034*/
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
		t2.FilDate as OldFilDate, t2.PubDate as OldPubDate, t2.RegDate as OldRegDate, t2.AllowanceDate as OldAllowanceDate, --t2.NextRenewalDate as OldNextRenewalDate,
		t1.TLFildate as NewFilDate, t1.TLPubDate as NewPubDate, t1.TLRegDate as NewRegDate, t1.TLAllowanceDate as NewAllowanceDate, t1.TLNextRenewalDate as NewNextRenewalDate,
		t2.PriDate as OldPriDate, t2.LastRenewalDate as OldLastRenewalDate, t2.NextRenewalDate as OldNextRenewalDate,
		t1.UpdateAppNo, t1.UpdatePubNo,	t1.UpdateRegNo,	t1.UpdateFildate,  t1.UpdatePubDate,
		UpdateRegDate, UpdateAllowanceDate, UpdateNextRenewalDate, UpdateGoods Into #tmpTLUpdTmkBiblio
from tblTLSearch t1 With (Nolock)
	inner join tblTmkTrademark t2 With (Nolock) on t1.TMSTmkID = t2.TmkId
    left join tblClient t3 With (Nolock) on t2.ClientId = t3.ClientId
	inner join @TLTmkIds t4 on t4.Id=t1.TLTmkId
	INNER JOIN tblTmkTrademarkStatus t5 WITH (NOLOCK) ON t2.TrademarkStatus = t5.TrademarkStatus
	Where (t1.Exclude = 0  or t1.Exclude is null)  and 	(@TMSCaseNumber is null or t2.CaseNumber = @TMSCaseNumber) and
		    (@Client is null or @Client LIKE '%"' + t3.Client + '"%') and
			(@TMSCountry is null or @TMSCountry LIKE '%"' + t1.TMSCountry + '"%' OR @TMSCountry=t1.TMSCountry) and
		    (@LastWebUpdateFrom is null or t1.LastWebUpdate >= @LastWebUpdateFrom) and 
		    (@LastWebUpdateTo is null or t1.LastWebUpdate <= @LastWebUpdateTo) AND
			(@ActiveSwitch = 0 or t5.ActiveSwitch = @ActiveSwitch)


Set @Result=1
delete from #tmpTLUpdTmkBiblio Where isnull(UpdateAppno,0) <> 1 and  isnull(UpdateFilDate,0) <> 1 and isnull(UpdatePubNo,0) <> 1 and isnull(UpdatePubDate,0) <> 1 
	and isnull(UpdateRegNo,0) <> 1 and isnull(UpdateRegDate,0) <> 1 and isnull(UpdateAllowanceDate,0) <> 1 and isnull(UpdateNextRenewalDate,0) <>1 
	and isnull(UpdateGoods,0) <>1 

/* return immediately when nothing to update*/
If not exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateAppno = 1 or  UpdateFilDate = 1 or UpdatePubNo = 1 or UpdatePubDate = 1 
	or UpdateRegNo = 1 or UpdateRegDate = 1 or UpdateAllowanceDate = 1 or UpdateNextRenewalDate = 1 or UpdateGoods = 1) 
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
		ND = NextRenewalDate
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
			NextRenewalDate = case when t.UpdateNextRenewalDate = 1 then t.NewNextRenewalDate else NextRenewalDate end,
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
			TMSAllowanceDate = case when t.UpdateAllowanceDate = 1 then t.NewAllowanceDate else TMSAllowanceDate end,
			TMSNextRenewalDate = case when t.UpdateNextRenewalDate = 1 then t.NewNextRenewalDate else TMSNextRenewalDate end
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

	insert into tblTLUpdLogBiblio (TMSTmkID, ChangeDate, ChangeField, TLTmkID, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewTrademarkStatus, OldTrademarkStatus)
			Select TmkId, @ChangeDate, 'ND', TLTmkId, dbo.fnFormatDateToDisplay(OldNextRenewalDate), dbo.fnFormatDateToDisplay(NewNextRenewalDate), @UpdateSource, @UpdatedBy, @JobId,NewTrademarkStatus, OldTrademarkStatus
	From #tmpTLUpdTmkBiblio Where UpdateNextRenewalDate = 1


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
	if Exists(Select 1 From #tmpTLUpdTmkBiblio Where UpdateFilDate = 1 or UpdatePubDate = 1 or UpdateRegDate = 1 or UpdateAllowanceDate = 1 or UpdateNextRenewalDate = 1)  
	begin


        Declare  @TmkId int, @IsChgFilDate as bit, @IsChgPubDate as bit, @IsChgRegDate as bit
		Declare @IsChgAllowanceDate as bit, @IsChgLastRenewalDate as bit, @IsChgNextRenewalDate as bit
		Declare @OldLastRenewalDate date


		declare rst cursor for select t.TmkId,t.UpdateFilDate,t.UpdatePubDate,t.UpdateRegDate,t.UpdateAllowanceDate,t.UpdateNextRenewalDate,
		                              --Case When tmk.NextRenewalDate Is Null then 1 else 0 end,
									  tmk.LastRenewalDate From #tmpTLUpdTmkBiblio t Inner Join tblTmkTrademark tmk 
		                              on tmk.TmkId=t.TmkId Where t.UpdateFilDate = 1 or t.UpdatePubDate = 1 or t.UpdateRegDate = 1 or t.UpdateAllowanceDate = 1 or t.UpdateNextRenewalDate = 1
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
		UpdateNextRenewalDate = 0,
		UpdateGoods = 0
    from tblTLSearch t1 Inner Join #tmpTLUpdTmkBiblio t2 on t1.TLTmkId=t2.TLTmkId
	
	Commit Transaction
End Try
Begin Catch
	
	RollBack Transaction
	declare @errorMessage varchar(max) = ERROR_MESSAGE()
	RAISERROR (@errorMessage, 12, 1)
	
End Catch
go
/* ronald 05202024 end*/

/* ronald 05222024*/

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'UpdateAppNo' AND Object_ID = Object_ID(N'dbo.tblPubNumberConverted'))
alter table tblPubNumberConverted
	add [UpdateAppNo] [bit] NULL,
	[UpdatePubNo] [bit] NULL,
	[UpdatePatNo] [bit] NULL,
	[UpdateFilDate] [bit] NULL,
	[UpdatePubDate] [bit] NULL,
	[UpdateIssDate] [bit] NULL,
	[UpdateParentPCTDate] [bit] NULL,
	[UpdateCaseType] [bit] NULL,
	[ExcludeUpdate] [bit] NULL,
        [tstamp] [timestamp] NULL
go


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

/* PMS data should be from tblPubNumberConverted - snapshot that was reviewed by data analysts */
CREATE OR ALTER   view [dbo].[vwPdtBiblioUpdate] as
Select t1.AppId,t2.CaseNumber,t2.Country,t2.SubCase,t2.RespOffice,t3.ClientId,t2.AgentId,
t3.Attorney1ID,t3.Attorney2ID,t3.Attorney3ID,t3.Attorney4ID,t3.Attorney5ID,
t1.CaseType as YourCaseType,t1.PubCaseType,t1.YourAppNo,t1.DispAppNo as PubAppNo,t1.YourFilDate,t1.PubFilDate,
t1.YourPubNo,t1.DispPubNo as PubPubNo,t1.YourPubDate,t1.PubPubDate,t1.YourPatNo,t1.DispPatNo as PubPatNo,t1.YourIssDate,t1.PubIssDate,
t1.YourParentPCTDate,t1.PubParentPCTDate,
t1.MarkCaseType,t1.MarkAppNo,t1.MarkPubNo,t1.MarkPatNo,t1.MarkFilDate,t1.MarkPubDate,t1.MarkIssDate,t1.MarkPCTDate as MarkParentPCTDate,
cast(case when t1.UpdateAppNo=1 and isnull(t1.ExcludeAppNo,0) <> 1 then 1 else 0 end as bit) as UpdateAppNo, 
cast(case when t1.UpdatePubNo=1 and isnull(t1.ExcludePubNo,0) <> 1 then 1 else 0 end as bit) as UpdatePubNo,	
cast(case when t1.UpdatePatNo=1 and isnull(t1.ExcludePatNo,0) <> 1 then 1 else 0 end as bit) as UpdatePatNo,	
cast(case when t1.UpdateFilDate=1 and isnull(t1.ExcludeFilDate,0) <> 1 then 1 else 0 end as bit) as UpdateFilDate,	
cast(case when t1.UpdatePubDate=1 and isnull(t1.ExcludePubDate,0) <> 1 then 1 else 0 end as bit) as UpdatePubDate,	
cast(case when t1.UpdateIssDate=1 and isnull(t1.ExcludeIssDate,0) <> 1 then 1 else 0 end as bit) as UpdateIssDate,	
cast(case when t1.UpdateParentPCTDate=1 and isnull(t1.ExcludeParentDate,0) <> 1 then 1 else 0 end as bit) as UpdateParentPCTDate,	
cast(case when t1.UpdateCaseType=1 and isnull(t1.ExcludeCaseType,0) <> 1 then 1 else 0 end as bit) as UpdateCaseType,	
cast(isnull(t1.ExcludeUpdate,0) as bit) as  Exclude,t4.ActiveSwitch, t1.SentDate, t1.tStamp
from tblPubNumberConverted t1
Inner Join tblPatCountryApplication t2 on t1.AppId=t2.AppId
Inner Join tblPatInvention t3 on t2.InvId=t3.InvId
Inner Join tblPatApplicationStatus t4 on t4.ApplicationStatus=t2.ApplicationStatus
Where t1.SentDate is not null
And (
(t1.MarkCaseType > '' and t1.ExcludeCaseType <> 1 and t1.PubCaseType > '')
or (t1.MarkAppNo > '' and t1.ExcludeAppNo <> 1) or (t1.MarkPubNo > '' and t1.ExcludePubNo <> 1) or (t1.MarkPatNo > '' and t1.ExcludePatNo <> 1) or 
(t1.MarkFilDate > '' and t1.ExcludeFilDate <> 1) or (t1.MarkPubDate > '' and t1.ExcludePubDate <> 1) or (t1.MarkIssDate > '' and t1.ExcludeIssDate <> 1) or 
(t1.MarkPCTDate > '' and t1.ExcludeParentDate <> 1)
)
GO

IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPdtUpdLogBiblio]') AND type in (N'U'))
DROP TABLE [dbo].[tblPdtUpdLogBiblio]
GO

CREATE TABLE [dbo].[tblPdtUpdLogBiblio](
	[BiblioLogId] [int] IDENTITY(1,1) NOT NULL,
	[AppId] [int] NOT NULL,
	[ChangeDate] [datetime2](7) NULL,
	[ChangeField] [varchar](2) NOT NULL,
	[OldValue] [varchar](20) NULL,
	[NewValue] [varchar](20) NULL,
	[UndoDate] [datetime2](7) NULL,
	[UndoBy] [varchar](20) NULL,
	[UpdateSource] [char](1) NULL,
	[ChangedBy] [varchar](20) NULL,
	[JobId] [int] NULL,
	[UndoId] [int] NULL,
	[OldApplicationStatus] [varchar](15) NULL,
	[NewApplicationStatus] [varchar](15) NULL,
 CONSTRAINT [PK_tblPdtUpdLogBiblio] PRIMARY KEY CLUSTERED 
(
	[BiblioLogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO


IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPdtUpdLogActionDue]') AND type in (N'U'))
DROP TABLE [dbo].[tblPdtUpdLogActionDue]
GO

CREATE TABLE [dbo].[tblPdtUpdLogActionDue](
	[LogId] [int] IDENTITY(1,1) NOT NULL,
	[BiblioLogId] [int] NULL,
	[ActId] [int] NOT NULL,
	[AppId] [int] NOT NULL,
	[CaseNumber] [nvarchar](25) NOT NULL,
	[Country] [varchar](5) NOT NULL,
	[SubCase] [nvarchar](8) NOT NULL,
	[ActionType] [nvarchar](60) NOT NULL,
	[BaseDate] [datetime2](7) NOT NULL,
	[ResponseDate] [datetime2](7) NULL,
	[VerifyDate] [datetime2](7) NULL,
	[ComputerGenerated] [bit] NOT NULL,
	[IsElectronic] [bit] NULL,
	[ResponsibleID] [int] NULL,
	[Remarks] [nvarchar](max) NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[Source] [varchar](5) NULL,
	[IsOfficeAction] [bit] NOT NULL,
	[AutoDocketWorkflowStatus] [varchar](1) NULL,
	[DateVerified] [datetime2](7) NULL,
	[VerifiedBy] [nvarchar](20) NULL,
	[VerifierId] [nvarchar](450) NULL,
	[JobId] [int] NULL,
 CONSTRAINT [PK_tblPdtUpdLogActionDue] PRIMARY KEY CLUSTERED 
(
	[LogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO


IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPdtUpdLogDueDate]') AND type in (N'U'))
DROP TABLE [dbo].[tblPdtUpdLogDueDate]
GO

CREATE TABLE [dbo].[tblPdtUpdLogDueDate](
	[DDLogId] [int] IDENTITY(1,1) NOT NULL,
	[DDId] [int] NULL,
	[ActId] [int] NOT NULL,
	[ActionDue] [nvarchar](60) NOT NULL,
	[DueDate] [datetime2](7) NOT NULL,
	[Indicator] [nvarchar](20) NOT NULL,
	[DateTaken] [datetime2](7) NULL,
	[Remarks] [nvarchar](max) NULL,
	[IsForVerify] [bit] NULL,
	[IsVerifyDate] [smalldatetime] NULL,
	[JobId_EPDS] [int] NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL,
	[Source] [varchar](5) NULL,
	[AttorneyID] [int] NULL,
	[MarkedTakenBy] [nvarchar](20) NULL,
	[JobId] [int] NULL,
 CONSTRAINT [PK_tblPdtUpdLogDueDate] PRIMARY KEY CLUSTERED 
(
	[DDLogId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

CREATE OR ALTER VIEW [dbo].[vwPdtUpdLogBiblio]
AS
SELECT
	t1.BiblioLogId as LogId,
	t1.JobId,
	t1.AppID,
	t2.CaseNumber,
	t2.Country,
	t2.SubCase,
	t2.AppNumber AS PMSAppNo,
	t2.PubNumber AS PMSPubNo,
	t2.PatNumber AS PMSPatNo,
	t2.FilDate AS PMSFilDate,
	t2.PubDate AS PMSPubDate,
	t2.IssDate AS PMSIssDate,
	case when t2.CaseType In('PCT','EPP') then t2.PCTDate else t2.ParentFilDate end as PMSParentPCTDate,
	t2.CaseType as PMSCaseType,
	t2.UpdatedBy,
	t2.LastUpdate,
	t1.ChangeDate,
	t1.ChangeField,
	dbo.fnGetChangeFieldName(ChangeField) AS ChangeFieldName,
	dbo.fnGetChangeFieldDesc(ChangeField) AS ChangeFieldDesc,
	t1.OldValue,
	t1.NewValue,
	t1.ChangedBy,
	t1.UndoDate,
	isnull(t1.UndoBy,'') as UndoBy,
    case when t1.UpdateSource='I' then 'Indiv' else 'Batch' end as UpdateSource,
	case when t1.UndoDate is null then 0 else 1 end as Reverted
FROM tblPdtUpdLogBiblio t1 	INNER JOIN tblPatCountryApplication t2 ON t1.AppId = t2.AppId
GO

CREATE OR ALTER   FUNCTION [dbo].[fnPatGetStatus]
(	@CurrentStatus varchar(20),
	@FilDate datetime2(7),
	@PubDate datetime2(7),
	@IssDate datetime2(7),
	@AppNumber nvarchar(25),
	@PubNumber nvarchar(25),
	@PatNumber nvarchar(25)
) returns varchar(20) as

begin
	Declare @status varchar(20)
	Set @status = @CurrentStatus

	If (@CurrentStatus In('Granted','Published','Unfiled', 'Pending'))
	Begin
		If @IssDate is not null or @PatNumber > ''
			Set @status = 'Granted'
		Else if @PubDate is not null or @PubNumber > ''
			Set @status = 'Published'
		Else if @FilDate is not null or @AppNumber > ''
			Set @status = 'Pending'
	End
	return @status
end
GO

ALTER FUNCTION [dbo].[fnGetChangeFieldName]
(
	@ChangeField char(2)
) returns varchar(20)
as
BEGIN

declare @FieldName varchar(20)
		
set @FieldName = 
	case @ChangeField 
		when 'AN' then 'AppNo'
		when 'PN' then 'PubNo'
		when 'RN' then 'RegNo'
		when 'IN' then 'PatNo'
		when 'FD' then 'FilDate'
		when 'PD' then 'PubDate'
		when 'ID' then 'IssDate'
		when 'RD' then 'RegDate'
		when 'CD' then 'ParentPCTDate'
		when 'CT' then 'CaseType'
		when 'WD' then 'AllowanceDate'
		WHEN 'ND' then 'Next Renewal Date'
		else '' 
	end

return @FieldName

END
GO

ALTER FUNCTION [dbo].[fnGetChangeFieldDesc]
(
	@ChangeField char(2)
) returns varchar(50)
as
BEGIN

declare @FieldDesc varchar(20)

	
set @FieldDesc = 
	case @ChangeField 
		  when 'AN' then 'Application No'
			  when 'PN' then 'Publication No'
			  when 'RN' then 'Registration No'
			  when 'FD' then 'Filing Date'
			  when 'PD' then 'Publication Date'
			  when 'RD' then 'Registration Date'
			  WHEN 'WD' then 'Allowance Date'
			  WHEN 'ND' then 'Next Renewal Date'
  			  WHEN 'IN' then 'Patent No'
			  WHEN 'ID' then 'Issue Date'
			  WHEN 'CD' then 'Parent/PCT Date'
			  WHEN 'CT' then 'Case Type'
			  else '' 
			 end
return @FieldDesc
END
GO

ALTER PROCEDURE [dbo].[procPatCL_CalcActions](
	@AppIds as TVP_RecId readonly,
	@IsChgCaseType as bit=0, @IsChgFilDate as bit=0, @IsChgPubDate as bit=0, @IsChgIssDate as bit=0,
	@IsChgParentFilDate as bit =0, @IsChgParentIssDate as bit =0, @IsChgPCTDate as bit =0, @IsChgPriorityDate as bit=0,
	@DueDateCutOff datetime = null, @CDueId int=null, @UpdatedBy varchar(20) = null,@DateCreated datetime=null,@JobId int=null
) AS

Set NoCount On;

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

if @DateCreated is null
   Set @DateCreated=getdate()

Select AppID, CaseNumber, Country, SubCase, CaseType, FilDate, PubDate, IssDate, ParentFilDate, ParentIssDate, PCTDate,  PatentTermAdj,
	   @IsChgCaseType As IsChgCtryCaseType, @IsChgFilDate As IsChgFilDate, @IsChgPubDate As IsChgPubDate, @IsChgIssDate As IsChgIssDate,
	   @IsChgParentFilDate as IsChgParentFilDate, @IsChgParentIssDate as IsChgParentIssDate,
		@IsChgPCTDate as IsChgPCTDate, @IsChgPriorityDate as IsChgPriorityDate, RespOffice Into #tmpCtryDueApplic1
	 From tblPatCountryApplication ca  Where ca.AppId in(Select Id From @AppIds);

Select   t1.AppID, t1.CaseNumber, t1.Country, t1.SubCase, t1.CaseType,
		Case When cDue.ActionType  = '' OR cDue.ActionType  Is Null Then cDue.ActionDue Else cDue.ActionType End AS ActionType, ActionDue,
		BasedOn, 
		Case cDue.BasedOn
			When 'Filing' THEN t1.FilDate
			When 'Issue' THEN t1.IssDate
			When 'Publication' THEN t1.PubDate
			When 'Parent Filing' THEN t1.ParentFilDate
			When 'Parent Issue' THEN t1.ParentIssDate
			When 'PCT' THEN t1.PCTDate
			When 'Priority' THEN prio.PriorityDate
			ELSE NULL
		End	AS BaseDate,
		cDue.Yr, cDue.Mo, cDue.Dy,
		DATEADD(DAY,cDue.Dy,DATEADD(MONTH,cDue.Mo,DATEADD(YEAR,cDue.Yr,
		Case cDue.BasedOn
			When 'Filing' THEN t1.FilDate
			When 'Issue' THEN t1.IssDate
			When 'Publication' THEN t1.PubDate
			When 'Parent Filing' THEN t1.ParentFilDate
			When 'Parent Issue' THEN t1.ParentIssDate
			When 'PCT' THEN t1.PCTDate
            When 'Priority' THEN prio.PriorityDate
			ELSE NULL
		END))) as DueDate,
		cDue.EffBasedOn,
		Case cDue.EffBasedOn
			When 'Filing' THEN t1.FilDate
			When 'Issue' THEN t1.IssDate
			When 'Publication' THEN t1.PubDate
			When 'Parent Filing' THEN t1.ParentFilDate
			When 'Parent Issue' THEN t1.ParentIssDate
			When 'PCT' THEN t1.PCTDate
			When 'Priority' THEN prio.PriorityDate
			ELSE NULL
		END as LawDate,
		cDue.EffStartDate, cDue.EffEndDate, cDue.Indicator,cDue.Recurring, -1 as ComputerGenerated, RespOffice Into #tmpCtryDueApplic2
	from #tmpCtryDueApplic1 t1 Inner Join 
		tblPatCountryDue cDue On t1.Country = cDue.Country AND
		t1.CaseType = cDue.CaseType 
		Left Join
		(
			Select  ca.AppId, Min(prio.FilDate) as PriorityDate From tblPatPriority prio Inner Join tblPatInvention inv On inv.InvId = prio.InvId Inner Join tblPatCountryApplication ca 
					On inv.InvId = ca.InvId  group by ca.AppId
		) as prio on prio.AppId=t1.AppId
		Where cDue.Calculate=1 and (@cDueId is null or cDue.cDueId=@cDueId)

Delete t2 From #tmpCtryDueApplic2 t2 INNER JOIN #tmpCtryDueApplic1 t1 On t2.AppID = t1.AppID 
		Where ((t1.IsChgFilDate=0 And (t2.BasedOn='Filing' Or t2.BasedOn Is Null Or t2.BasedOn='')) Or 
		       (t1.IsChgPubDate=0 And (t2.BasedOn='Publication' Or t2.BasedOn Is Null  Or t2.BasedOn='')) Or 
             (t1.IsChgIssDate=0 And (t2.BasedOn='Issue' Or t2.BasedOn Is Null  Or t2.BasedOn='')) Or 
             (t1.IsChgParentFilDate=0 And (t2.BasedOn='Parent Filing' Or t2.BasedOn Is Null  Or t2.BasedOn='')) Or 
             (t1.IsChgParentIssDate=0 And (t2.BasedOn='Parent Issue' Or t2.BasedOn Is Null  Or t2.BasedOn='')) Or 
             (t1.IsChgPCTDate=0 And (t2.BasedOn='PCT' Or t2.BasedOn Is Null  Or t2.BasedOn='')) Or 
             (t1.IsChgPriorityDate=0 And (t2.BasedOn='Priority' Or t2.BasedOn Is Null  Or t2.BasedOn=''))) 
		And
			 ((t1.IsChgFilDate=0 And (t2.EffBasedOn='Filing' Or t2.EffBasedOn Is Null Or t2.EffBasedOn='')) Or 
		      (t1.IsChgPubDate=0 And (t2.EffBasedOn='Publication' Or t2.EffBasedOn Is Null Or t2.EffBasedOn='')) Or 
             (t1.IsChgIssDate=0 And (t2.EffBasedOn='Issue' Or t2.EffBasedOn Is Null Or t2.EffBasedOn='')) Or 
             (t1.IsChgParentFilDate=0 And (t2.EffBasedOn='Parent Filing' Or t2.EffBasedOn Is Null Or t2.EffBasedOn='')) Or 
             (t1.IsChgParentIssDate=0 And (t2.EffBasedOn='Parent Issue' Or t2.EffBasedOn Is Null Or t2.EffBasedOn='')) Or 
             (t1.IsChgPctDate=0 And (t2.EffBasedOn='PCT' Or t2.EffBasedOn Is Null Or t2.EffBasedOn='')) Or 
             (t1.IsChgPriorityDate=0 And (t2.EffBasedOn='Priority' Or t2.EffBasedOn Is Null Or t2.EffBasedOn=''))
             )
        And t1.IsChgCtryCaseType=0     



If (@DueDateCutOff Is Not Null) Begin
	Delete From  #tmpCtryDueApplic2 WHERE DueDate <=  @DueDateCutOff 
End 

-- from retro screen
if (@CDueId > 0 )
Begin
    Declare @CurrentDate datetime
    Set @CurrentDate = GetDate()

	
	While Exists(Select 1 From  #tmpCtryDueApplic2 Where Recurring > 0 And DueDate < @CurrentDate ) 
	Begin
			Update #tmpCtryDueApplic2 
				Set DueDate = DateAdd(Day, [dy], DateAdd(Month, [mo], DateAdd(Year, [yr],[DueDate]))) 
				Where Recurring <> 0 And DueDate < @CurrentDate
	End   
End


If @IsChgCaseType = 1 
Begin
  --Delete all counry law generated actions for case type change
  Delete From tblPatActionDue Where AppId IN (Select AppId From #tmpCtryDueApplic1) AND ComputerGenerated = 1
End

Insert Into tblPatActionDue(AppID, CaseNumber, Country, Subcase, ActionType, BaseDate, ComputerGenerated, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
Select Distinct t2.AppID, t2.CaseNumber, t2.Country, t2.Subcase, t2.ActionType, t2.BaseDate, 1, @UpdatedBy, @UpdatedBy,@DateCreated,@DateCreated
From #tmpCtryDueApplic2 t2 Where t2.BaseDate IS NOT NULL AND ((t2.EffBasedOn IS NULL) OR
  				(t2.EffBasedOn  IS NOT NULL AND t2.EffStartDate IS NULL AND t2.EffEndDate IS NULL) OR
  				(t2.EffBasedOn  IS NOT NULL AND t2.EffStartDate IS NULL AND t2.EffEndDate IS NOT  NULL AND t2.LawDate <= t2.EffEndDate) OR
  				(t2.EffBasedOn  IS NOT NULL AND t2.EffStartDate IS NOT  NULL AND t2.EffEndDate IS NULL AND t2.LawDate >= t2.EffStartDate) OR
  				(t2.EffBasedOn  IS NOT NULL AND t2.EffStartDate IS NOT  NULL AND t2.EffEndDate IS NOT  NULL AND t2.LawDate >= t2.EffStartDate AND t2.LawDate <= t2.EffEndDate)) 
				And Not Exists(Select 1 From tblPatActionDue due Where due.AppID=t2.AppId and due.ActionType=t2.ActionType and due.BaseDate=t2.BaseDate)

Insert Into tblPatDueDate(ActID, ActionDue, DueDate, Indicator, CreatedBy, UpdatedBy,DateCreated,LastUpdate,JobID_EPDS)
Select Distinct due.ActID, t2.ActionDue, t2.DueDate, t2.Indicator, @UpdatedBy, @UpdatedBy, @DateCreated, @DateCreated,@JobId
From #tmpCtryDueApplic2 t2 Inner join tblPatActionDue due on due.AppID=t2.AppId and due.ActionType=t2.ActionType and due.BaseDate=t2.BaseDate
	Where 
	t2.BaseDate IS NOT NULL AND ((t2.EffBasedOn IS NULL) OR
 							(t2.EffBasedOn IS NOT NULL AND t2.EffStartDate IS NULL AND t2.EffEndDate IS NULL) OR
							(t2.EffBasedOn IS NOT NULL AND t2.EffStartDate IS NULL AND t2.EffEndDate IS NOT NULL AND t2.LawDate <= t2.EffEndDate) OR
							(t2.EffBasedOn IS NOT NULL AND t2.EffStartDate IS NOT NULL AND t2.EffEndDate IS NULL AND t2.LawDate >= t2.EffStartDate) OR
							(t2.EffBasedOn IS NOT NULL AND t2.EffStartDate IS NOT NULL AND t2.EffEndDate IS NOT NULL AND t2.LawDate >= t2.EffStartDate AND 
							t2.LawDate <= t2.EffEndDate))
	 and Not Exists(Select 1 From tblPatActionDue due Inner Join tblPatDueDate dueDate on due.ActId=dueDate.ActId Where  
	 due.AppId=t2.AppId and due.ActionType=t2.ActionType and dueDate.ActionDue=t2.ActionDue and duedate.DueDate=t2.DueDate)

go

CREATE OR ALTER   PROCEDURE [dbo].[procPdtUpdateBiblio]
	@AppId int=0,
	@UpdatedBy varchar(25),
	@Result int Output,
	@SentDateFrom datetime = null,
	@SentDateTo datetime = null,
	@CaseNumber varchar(25) = null,
	@Country varchar(max) = null,
	@SubCase varchar(3) = null,
	@Client varchar(max) = null,
	@ActiveSwitch bit = 0
AS
	
Declare @AppIds as TVP_RecId
Set NoCount on

If @AppId > 0
  Insert Into @AppIds(Id) Values(@AppId)

Else Begin
  Declare @EntityFilterType char(1)
  Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)

  Declare @RespOfficePatModify varchar(max)
  Set @RespOfficePatModify = cast(SESSION_CONTEXT(N'RespOfficePatModify') as varchar)

  Declare @RespOffice varchar(max)
  Set @RespOffice = cast(SESSION_CONTEXT(N'RespOffice') as varchar)
  
  Insert Into @AppIds(Id)
  Select AppId from fnPatApplication_Filter_RespOffice_Entity(@EntityFilterType) app
	 Where @RespOffice is null or 
	      (@RespOffice is not null and  @RespOfficePatModify  like '%|'+ app.RespOffice + '|%') 
End



/* get old and new values, get update flags for each field */
Select 
		t1.AppId, t2.ApplicationStatus as OldApplicationStatus,t2.ApplicationStatus as NewApplicationStatus,
		t2.AppNumber as OldAppNo, t2.PubNumber as OldPubNo, t2.PatNumber as OldPatNo,
		t1.DispAppNo as NewAppNo, t1.DispPubNo as NewPubNo, t1.DispPatNo as NewPatNo,t1.PubCaseType,
		t2.FilDate as OldFilDate, t2.PubDate as OldPubDate, t2.IssDate as OldIssDate, 
		case when t2.CaseType in('PCT','EPP') or t2.ParentFilDate is null then t2.PCTDate else t2.ParentFilDate end as OldParentPCTDate,
		t1.PubFildate as NewFilDate, t1.PubPubDate as NewPubDate, t1.PubIssDate as NewIssDate, t1.PubParentPCTDate as NewParentPCTDate,
		t1.CaseType as OldCaseType, t1.PubCaseType as NewCaseType,
		case when t1.UpdateAppNo=1 and isnull(t1.ExcludeAppNo,0) <> 1 then 1 else 0 end as UpdateAppNo, 
		case when t1.UpdatePubNo=1 and isnull(t1.ExcludePubNo,0) <> 1 then 1 else 0 end as UpdatePubNo,	
		case when t1.UpdatePatNo=1 and isnull(t1.ExcludePatNo,0) <> 1 then 1 else 0 end as UpdatePatNo,	
		case when t1.UpdateFilDate=1 and isnull(t1.ExcludeFilDate,0) <> 1 then 1 else 0 end as UpdateFilDate,	
		case when t1.UpdatePubDate=1 and isnull(t1.ExcludePubDate,0) <> 1 then 1 else 0 end as UpdatePubDate,	
		case when t1.UpdateIssDate=1 and isnull(t1.ExcludeIssDate,0) <> 1 then 1 else 0 end as UpdateIssDate,	
		case when t1.UpdateParentPCTDate=1 and isnull(t1.ExcludeParentDate,0) <> 1 then 1 else 0 end as UpdateParentPCTDate,	
		case when t1.UpdateCaseType=1 and isnull(t1.ExcludeCaseType,0) <> 1 and t1.PubCaseType <> t2.CaseType then 1 else 0 end as UpdateCaseType	
		Into #tmpPdtUpdBiblio
from tblPubNumberConverted t1 With (Nolock)
	inner join tblPatCountryApplication t2 With (Nolock) on t1.AppId = t2.AppId
	inner join tblPatInvention inv on inv.InvId=t2.InvId
    left join tblClient t3 With (Nolock) on inv.ClientId = t3.ClientId
	inner join @AppIds t4 on t4.Id=t1.AppId
	INNER JOIN tblPatApplicationStatus t5 WITH (NOLOCK) ON t2.ApplicationStatus = t5.ApplicationStatus
	Where (t1.ExcludeUpdate = 0  or t1.ExcludeUpdate is null)  
	and 	(@CaseNumber is null or t2.CaseNumber = @CaseNumber) and
	        (@SubCase is null or t2.SubCase = @SubCase) and
		    (@Country is null or @Country LIKE '%"' + t1.Country + '"%' OR @Country=t1.Country) and
			(@Client is null or @Client LIKE '%"' + t3.Client + '"%') and
			(@ActiveSwitch = 0 or t5.ActiveSwitch = @ActiveSwitch) and
			(@SentDateFrom is null or t1.SentDate >= @SentDateFrom) and 
		    (@SentDateTo is null or t1.SentDate <= @SentDateTo) and
			t1.SentDate is not null
			And (
			(t1.MarkCaseType > '' and t1.ExcludeCaseType <> 1 and t1.PubCaseType > '')
			or (t1.MarkAppNo > '' and t1.ExcludeAppNo <> 1) or (t1.MarkPubNo > '' and t1.ExcludePubNo <> 1) or (t1.MarkPatNo > '' and t1.ExcludePatNo <> 1) or 
			(t1.MarkFilDate > '' and t1.ExcludeFilDate <> 1) or (t1.MarkPubDate > '' and t1.ExcludePubDate <> 1) or (t1.MarkIssDate > '' and t1.ExcludeIssDate <> 1) or 
			(t1.MarkPCTDate > '' and t1.ExcludeParentDate <> 1)
			)

Set @Result=1

delete from #tmpPdtUpdBiblio Where isnull(UpdateAppno,0) <> 1 and  isnull(UpdateFilDate,0) <> 1 and isnull(UpdatePubNo,0) <> 1 and isnull(UpdatePubDate,0) <> 1 
	and isnull(UpdatePatNo,0) <> 1 and isnull(UpdateIssDate,0) <> 1 and isnull(UpdateParentPCTDate,0) <> 1 and isnull(UpdateCaseType,0) <>1 

/* return immediately when nothing to update*/
If not exists(Select 1 From #tmpPdtUpdBiblio Where UpdateAppno = 1 or  UpdateFilDate = 1 or UpdatePubNo = 1 or UpdatePubDate = 1 
	or UpdatePatNo = 1 or UpdateIssDate = 1 or UpdateParentPCTDate= 1 or UpdateCaseType=1) 
Begin
  Set @Result=0
  Return
End

Declare @ChangeDate datetime = getdate()

/* automatically determine trademark status based on existing and new values*/
Update t set t.NewApplicationStatus = case when st.CPiAppStatus = 1 then 
	            Case 
					When (t.OldIssDate Is Not Null OR isnull(t.OldPatNo,'') > '' or (t.UpdatePatNo = 1 and t.NewPatNo > '') or (t.UpdateIssDate = 1 and t.NewIssDate is not null)) Then 'Granted'
					When (t.OldPubDate Is Not Null OR isnull(t.OldPubNo,'') > '' or (t.UpdatePubDate = 1 and t.NewPubDate is not null) or (t.UpdatePubNo = 1 and t.NewPubNo > '')) Then 'Published'
					When (t.OldFilDate Is Not Null OR isnull(t.OldAppNo,'') > '') Then 'Pending'
					Else 'Unfiled'
				End
				else t.OldApplicationStatus end
	from #tmpPdtUpdBiblio t 
	     inner join tblPatApplicationStatus st With (Nolock) on st.ApplicationStatus=t.OldApplicationStatus



Begin Try

    Declare @JobId int
	Declare @UpdateSource char(1)='I'
	Declare @RecCount int
	Select @RecCount = Count(*) from @AppIds

	if (@RecCount > 1) 
	   Set @UpdateSource='M'

    Begin Transaction
    Insert Into tblPdtJob(SchedId,JobDesc,JobUser,JobSource,JobType,CurrTaskStatus) Values(0,'Biblio Update from Compare',@UpdatedBy,@UpdateSource,5,'')
    Set @JobId =  scope_identity()
	Set @Result=@JobId

	/* update application record*/
	Update app
		set AppNumber = case when t.UpdateAppno = 1 and isnull(app.AppNumber,'') <> isnull(t.NewAppNo,'') then t.NewAppNo else AppNumber end,
			PubNumber = case when t.UpdatePubNo = 1 and isnull(app.PubNumber,'') <> isnull(t.NewPubNo,'') then t.NewPubNo else PubNumber end,
			PatNumber = case when t.UpdatePatNo = 1 and isnull(app.PatNumber,'') <> isnull(t.NewPatNo,'') then t.NewPatNo else PatNumber end,
			FilDate = case when t.UpdateFilDate = 1 and isnull(app.FilDate,'1/1/1900') <> isnull(t.NewFilDate,'1/1/1900') then t.NewFilDate else FilDate end,
			PubDate = case when t.UpdatePubDate = 1 and isnull(app.PubDate,'1/1/1900') <> isnull(t.NewPubDate,'1/1/1900') then t.NewPubDate else PubDate end,
			IssDate = case when t.UpdateIssDate = 1 and isnull(app.IssDate,'1/1/1900') <> isnull(t.NewIssDate,'1/1/1900') then t.NewIssDate else IssDate end,
			PCTDate = case when t.UpdateParentPCTDate = 1 then (case when app.CaseType in('PCT','EPP') 
			and isnull(app.PCTDate,'1/1/1900') <> isnull(t.NewParentPCTDate,'1/1/1900') then t.NewParentPCTDate else app.PCTDate end) else app.PCTDate end,
			ParentFilDate = case when t.UpdateParentPCTDate = 1 then (case when app.CaseType not in('PCT','EPP') 
			and isnull(app.ParentFilDate,'1/1/1900') <> isnull(t.NewParentPCTDate,'1/1/1900') then t.NewParentPCTDate else app.ParentFilDate end) else app.ParentFilDate end,
			CaseType = case when t.UpdateCaseType = 1 and app.CaseType <> t.NewCaseType then t.NewCaseType else app.CaseType end,
			UpdatedBy = @UpdatedBy, 
			LastUpdate = @ChangeDate
    From tblPatCountryApplication app inner join #tmpPdtUpdBiblio t on app.AppId=t.AppId
	
    Update t set t.NewApplicationStatus = dbo.fnPatGetStatus(t1.ApplicationStatus, t1.FilDate, t1.PubDate, t1.IssDate, t1.AppNumber,t1.PubNumber,t1.PatNumber)
	from #tmpPdtUpdBiblio t Inner join tblPatCountryApplication t1 on t.AppId=t1.AppId

    Update app	set 
			ApplicationStatus = t.NewApplicationStatus,
			ApplicationStatusDate = case when app.IssDate is not null then app.IssDate 
			                             when app.PubDate is not null then app.PubDate 
										 when app.FilDate is not null then app.FilDate 
										 else app.ApplicationStatusDate end
    From tblPatCountryApplication app inner join #tmpPdtUpdBiblio t on app.AppId=t.AppId Where app.ApplicationStatus <> t.NewApplicationStatus
	
	-- refresh 
    Update t1 
		   Set t1.YourAppNo = t2.AppNumber,
		   t1.YourPubNo = t2.PubNumber,
		   t1.YourPatNo = t2.PatNumber,
		   t1.YourFilDate = t2.FilDate,
		   t1.YourPubDate = t2.PubDate,
		   t1.YourIssDate = t2.IssDate,
		   t1.YourParentPCTDate = case when t2.CaseType in('PCT','EPP') then t2.PCTDate else t2.ParentFilDate end,
		   t1.CaseType = t2.CaseType,
		   t1.MarkAppNo = Case when isnull(t2.AppNumber,'') = isnull(t3.NewAppNo,'') then '' else t1.MarkAppNo  End, 
		   t1.MarkFilDate = Case when isnull(t2.FilDate,'1/1/1900') = isnull(t3.NewFilDate,'1/1/1900') then '' else t1.MarkFilDate  End, 
		   t1.MarkPubNo = Case when isnull(t2.PubNumber,'') = isnull(t3.NewPubNo,'') then '' else t1.MarkPubNo  End, 
		   t1.MarkPubDate = Case when isnull(t2.PubDate,'1/1/1900') = isnull(t3.NewPubDate,'1/1/1900') then '' else t1.MarkPubDate  End, 
		   t1.MarkPatNo = Case when isnull(t2.PatNumber,'') = isnull(t3.NewPatNo,'') then '' else t1.MarkPatNo  End, 
		   t1.MarkIssDate = Case when isnull(t2.IssDate,'1/1/1900') = isnull(t3.NewIssDate,'1/1/1900') then '' else t1.MarkIssDate  End, 
		   t1.MarkPCTDate = case when isnull((Case when t2.CaseType in('PCT','EPP') then t2.PCTDate else t2.ParentFilDate end),'1/1/1900') = isnull(t3.NewParentPCTDate,'1/1/1900') then '' else t1.MarkIssDate  End,
   		   t1.MarkCaseType = Case when t2.CaseType = t3.NewCaseType then '' else t1.MarkCaseType  End 
		   from tblPubNumberConverted t1
           Inner Join tblPatCountryApplication t2 on t1.AppId=t2.AppId
		   Inner Join #tmpPdtUpdBiblio t3 on t3.AppId=t2.AppId

	/*
	FIELD CODES FOR LOGS:
		AN - AppNo
		FD - FilDate
		PN - PubNo
		PD - PubDate
		IN - PatNo
		ID - IssDate
		CD - ParentPCTDate
		CT - Case Type
	*/
	
	/* create logs for each field on biblio	*/			
	Insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
		Select @ChangeDate, 'AN', AppId, OldAppNo, NewAppNo, @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdateAppNo = 1
	
	Insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
			Select @ChangeDate, 'FD', AppId, dbo.fnFormatDateToDisplay(OldFilDate), dbo.fnFormatDateToDisplay(NewFilDate), @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdateFilDate = 1

	
	Insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
		Select @ChangeDate, 'PN', AppId, OldPubNo, NewPubNo, @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdatePubNo = 1

	insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
			Select @ChangeDate, 'PD', AppId, dbo.fnFormatDateToDisplay(OldPubDate), dbo.fnFormatDateToDisplay(NewPubDate), @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdatePubDate = 1

	
	insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
			Select @ChangeDate, 'IN', AppId, OldPatNo, NewPatNo, @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdatePatNo = 1

	insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
			Select @ChangeDate, 'ID', AppId, dbo.fnFormatDateToDisplay(OldIssDate), dbo.fnFormatDateToDisplay(NewIssDate), @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdateIssDate = 1

	insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
			Select @ChangeDate, 'CD', AppId, dbo.fnFormatDateToDisplay(OldParentPCTDate), dbo.fnFormatDateToDisplay(OldParentPCTDate), @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
	From #tmpPdtUpdBiblio Where UpdateParentPCTDate = 1

	insert into tblPdtUpdLogBiblio (ChangeDate, ChangeField, AppId, OldValue, NewValue, UpdateSource, ChangedBy, JobId, NewApplicationStatus, OldApplicationStatus)
			Select @ChangeDate, 'CT', AppId, OldCaseType, NewCaseType, @UpdateSource, @UpdatedBy, @JobId,NewApplicationStatus, OldApplicationStatus
    From #tmpPdtUpdBiblio Where UpdateCaseType = 1
	
	--log previous country law actions
	if Exists(Select 1 From #tmpPdtUpdBiblio Where UpdateCaseType=1)  
	begin
	  Insert Into tblPdtUpdLogActionDue(BiblioLogId, ActId,AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ResponseDate,VerifyDate,ComputerGenerated,IsElectronic,ResponsibleID,
           Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate,[Source],IsOfficeAction,AutoDocketWorkflowStatus,DateVerified,VerifiedBy,VerifierId,JobId)
      Select  Distinct l.BiblioLogId, ad.ActId,ad.AppId,ad.CaseNumber,ad.Country,ad.SubCase,ad.ActionType,ad.BaseDate,ad.ResponseDate,ad.VerifyDate,ad.ComputerGenerated,ad.IsElectronic,ad.ResponsibleID,
           ad.Remarks,ad.CreatedBy,ad.UpdatedBy,ad.DateCreated,ad.LastUpdate,ad.[Source],ad.IsOfficeAction,ad.AutoDocketWorkflowStatus,ad.DateVerified,ad.VerifiedBy,
		   ad.VerifierId,@JobId From tblPatActionDue ad Inner Join #tmpPdtUpdBiblio t on t.AppId=ad.AppId 
		   Inner Join tblPdtUpdLogBiblio l on l.AppId=t.AppId
		   Where t.UpdateCaseType=1 and ad.ComputerGenerated=1 and l.JobId=@JobId and l.ChangeField='CT'

      Insert Into tblPdtUpdLogDueDate(DDId,ActId,ActionDue,DueDate,Indicator,DateTaken,Remarks,IsForVerify,IsVerifyDate,JobId_EPDS,CreatedBy,UpdatedBy,DateCreated,LastUpdate,[Source],
           AttorneyID,MarkedTakenBy,JobId)
		   Select dd.DDId,dd.ActId,dd.ActionDue,dd.DueDate,dd.Indicator,dd.DateTaken,dd.Remarks,dd.IsForVerify,dd.IsVerifyDate,dd.JobId_EPDS,
		   dd.CreatedBy,dd.UpdatedBy,dd.DateCreated,dd.LastUpdate,dd.[Source],dd.AttorneyID,dd.MarkedTakenBy,@JobId from tblPatDueDate dd
		   Inner Join tblPatActionDue ad on ad.ActId=dd.ActId Inner Join #tmpPdtUpdBiblio t on t.AppId=ad.AppId Where t.UpdateCaseType=1 and ad.ComputerGenerated=1
	end

	/* Generate Law Actions when date fields are changed*/
	if Exists(Select 1 From #tmpPdtUpdBiblio Where UpdateFilDate = 1 or UpdatePubDate = 1 or UpdateIssDate = 1 or UpdateParentPCTDate = 1 or UpdateCaseType=1)  
	begin
        Declare  @IsChgFilDate as bit, @IsChgPubDate as bit, @IsChgIssDate as bit,@IsChgParentFilDate as bit, @IsChgPCTDate as bit, @IsChgCaseType as bit
		Declare  @IsChgAppNo as bit, @IsChgPubNo as bit, @IsChgPatNo as bit
		Declare @AppIdToCompute as TVP_RecId,@DueDateCutoff datetime2(7)

		Declare rst cursor for select t.AppId,t.UpdateFilDate,t.UpdatePubDate,t.UpdateIssDate,
					case when app.CaseType not in('PCT','EPP') and t.UpdateParentPCTDate=1 then 1 else 0 end,
					case when app.CaseType in('PCT','EPP') and t.UpdateParentPCTDate=1 then 1 else 0 end,	t.UpdateCaseType,
					t.UpdateAppNo,t.UpdatePubNo,t.UpdatePatNo
									  From #tmpPdtUpdBiblio t Inner Join tblPatCountryApplication app
		                              on app.AppId=t.AppId Where t.UpdateFilDate = 1 or t.UpdatePubDate = 1 or t.UpdateIssDate = 1 or t.UpdateParentPCTDate = 1 or t.UpdateCaseType = 1
		Open rst 
        Fetch Next From rst Into @AppId,@IsChgFilDate,@IsChgPubDate,@IsChgIssDate,@IsChgParentFilDate,@IsChgPCTDate, @IsChgCaseType,@IsChgAppNo, @IsChgPubNo, @IsChgPatNo

		Set @DueDateCutoff = dbo.fngetdate(getdate(),1)
		While @@FETCH_STATUS = 0
        Begin
		   Delete From @AppIdToCompute
		   Insert Into @AppIdToCompute(Id) Values(@AppId)

	       exec procPatCL_CalcActions @AppIds=@AppIdToCompute,
			@IsChgCaseType=@IsChgCaseType, @IsChgFilDate=@IsChgFilDate, @IsChgPubDate=@IsChgPubDate, @IsChgIssDate=@IsChgIssDate,
			@IsChgParentFilDate=@IsChgParentFilDate, @IsChgParentIssDate=0, @IsChgPCTDate=@IsChgPCTDate, @IsChgPriorityDate=0,
			@DueDateCutOff = @DueDateCutOff, @UpdatedBy = @Updatedby,@JobId=@JobId
	
           Fetch Next From rst Into @AppId,@IsChgFilDate,@IsChgPubDate,@IsChgIssDate,@IsChgParentFilDate,@IsChgPCTDate, @IsChgCaseType,@IsChgAppNo, @IsChgPubNo, @IsChgPatNo
	    End
        Close rst
        DeAllocate rst

	end

	
	Commit Transaction
End Try
Begin Catch
	
	RollBack Transaction
	declare @errorMessage varchar(max) = ERROR_MESSAGE()
	RAISERROR (@errorMessage, 12, 1)
	
End Catch

GO

CREATE OR ALTER   PROCEDURE [dbo].[procPdtUpdateWorkflow]
  @Action int=0,
  @AppId int=0,
  @JobId int
as
Begin
  
  Declare @Tmp TABLE(AppId int,OldApplicationStatus nvarchar(20) , TriggerDate datetime, ClientId int)

 	/*
	FIELD CODES FOR LOGS:
		PN - PubNo
		PD - PubDate
		IN - PatNo
		ID - IssDate
	*/

  Insert Into @Tmp(AppId,OldApplicationStatus, TriggerDate, ClientId)
      Select Distinct app.AppId,OldApplicationStatus,(Select Cast(NewValue as Datetime) From tblPdtUpdlogbiblio Where ChangeField='ID' and AppId=l.AppId and JobId=l.JobId ) as TriggerDate, 
		inv.ClientId from tblPdtupdlogbiblio l Inner Join tblPatCountryApplication app on app.AppId=l.AppId  
		Inner Join tblPatInvention inv on inv.InvId=app.InvId
		Where ChangeField In('IN','ID') and OldApplicationStatus <> NewApplicationStatus and NewApplicationStatus In('Granted','Issued') and (@AppId=0 or l.AppId=@AppId) and JobId=@JobId

  Insert Into @Tmp(AppId,OldApplicationStatus, TriggerDate, ClientId)
	    Select Distinct app.AppId,OldApplicationStatus,(Select Cast(NewValue as Datetime) From tblPdtupdlogbiblio Where ChangeField='PD' and AppId=l.AppId and JobId=l.JobId ) as TriggerDate,
		inv.ClientId from tblPdtupdlogbiblio l Inner Join tblPatCountryApplication app on app.AppId=l.AppId  
		Inner Join tblPatInvention inv on inv.InvId=app.InvId
		Where ChangeField In('PN','PD') and OldApplicationStatus <> NewApplicationStatus and NewApplicationStatus='Published' and JobId=@JobId
		and not exists(Select 1 From @Tmp Where AppId=l.AppId) and (@AppId=0 or l.AppId=@AppId) and JobId=@JobId

  Select * From @Tmp

End
GO

CREATE OR ALTER PROCEDURE [dbo].[procPdtUpdLogBiblioUndo]
(   @JobId int = 0,
	@AppId int = 0,
	@LogId int = 0,
	@UpdatedBy varchar(20)
)
as
Declare @UndoDate datetime
Set @UndoDate = getdate()


Set NoCount off

/* create temporary table */
Declare @tmpUndo table(
	LogId int,
	AppId int, 
	ChangeDate datetime,
	ChangeField char(2),
	OldValue varchar(50),
	NewValue varchar(50),
	PMSValue varchar(50),
	FieldIsDate bit,
	FieldUndoOK bit,
	RecordUndoOK bit,
	JobId int
)
	
		
/* populate temporary table */
If @JobId > 0 or @AppId > 0
	Insert into @tmpUndo (LogId, AppId, ChangeDate, ChangeField, OldValue, NewValue, PMSValue, RecordUndoOK,JobId)
	select LogId, AppId, ChangeDate, ChangeField, OldValue, NewValue,
		case ChangeField 
			when 'AN' then PMSAppNo
			when 'PN' then PMSPubNo
			when 'IN' then PMSPatNo
			when 'FD' then dbo.fnFormatDateToDisplay(PMSFilDate)
			when 'PD' then dbo.fnFormatDateToDisplay(PMSPubDate)
			when 'ID' then dbo.fnFormatDateToDisplay(PMSIssDate)
			when 'CD' then dbo.fnFormatDateToDisplay(PMSParentPCTDate)
			when 'CT' then PMSCaseType
		end as PMSValue,
		0 as RecordUndoOK,
		JobId
	FROM vwPdtUpdLogBiblio
	Where JobId = @JobId or AppId = @AppId
		and UndoDate is null

Else If @LogId > 0
	Insert into @tmpUndo (LogId, AppId, ChangeDate, ChangeField, OldValue, NewValue, PMSValue, RecordUndoOK,JobId)
	select LogId, t1.AppId, ChangeDate, ChangeField, OldValue, NewValue,
		case ChangeField 
			when 'AN' then PMSAppNo
			when 'PN' then PMSPubNo
			when 'IN' then PMSPatNo
			when 'FD' then dbo.fnFormatDateToDisplay(PMSFilDate)
			when 'PD' then dbo.fnFormatDateToDisplay(PMSPubDate)
			when 'ID' then dbo.fnFormatDateToDisplay(PMSIssDate)
			when 'CD' then dbo.fnFormatDateToDisplay(PMSParentPCTDate)
			when 'CT' then PMSCaseType
		end as PMSValue,
		0 as RecordUndoOK,
		t1.JobId
	FROM vwPdtUpdLogBiblio t1
		Inner Join (select AppId, JobId
					from vwPdtUpdLogBiblio 
					WHERE LogId = @LogId) t2 on t1.AppId = t2.AppId and t1.JobId = t2.JobId
	where UndoDate is null

Else
  Return 0

--Mark all 
Update @tmpUndo 
		Set FieldUndoOK = case when IsNull(PMSValue, '') = IsNull(NewValue, '') then 1 else 0 end

/* If any of the field in a single ctry app record is not valid for Update, 
	mark all records as not valid for Undo*/
If exists(select 1 from @tmpUndo where FieldUndoOK = 0)
	Update t1
		Set FieldUndoOK = 0, 
		RecordUndoOK = 0
	from @tmpUndo t1
		Inner Join @tmpUndo t2 on t1.AppId = t2.AppId 
	where t2.FieldUndoOK = 0

		
Update @tmpUndo Set RecordUndoOK = 1 Where FieldUndoOK = 1
	
If @@rowcount = 0
return 0


Begin Transaction
		
--AppNo
If exists(select 1 from @tmpUndo where ChangeField = 'AN' and RecordUndoOK = 1)
Begin
	Update t1 Set AppNumber = t3.OldValue	from tblPatCountryApplication t1	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'AN' and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourAppNo = t2.AppNumber,t1.MarkAppNo = case when t1.DispAppNo = t2.AppNumber then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'AN' and RecordUndoOK = 1
	
end

--PubNo
If exists(select 1 from @tmpUndo where ChangeField = 'PN' and RecordUndoOK = 1)
Begin
	Update t1 Set PubNumber = t3.OldValue from tblPatCountryApplication t1	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'PN'
		and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourPubNo = t2.PubNumber,t1.MarkPubNo = case when t1.DispPubNo = t2.PubNumber then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'PN' and RecordUndoOK = 1
end

--PatNo
If exists(select 1 from @tmpUndo where ChangeField = 'IN' and RecordUndoOK = 1)
Begin
	Update t1 Set PatNumber = t3.OldValue from tblPatCountryApplication t1	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'IN' and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourPatNo = t2.PatNumber,t1.MarkPatNo = case when t1.DispPatNo = t2.PatNumber then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'IN' and RecordUndoOK = 1
end

	
--Filing Date
If exists(select 1 from @tmpUndo where ChangeField = 'FD' and RecordUndoOK = 1)
Begin
	Update t1
		Set FilDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end	from tblPatCountryApplication t1	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId 
		where t3.ChangeField = 'FD'		and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourFilDate = t2.FilDate,t1.MarkFilDate = case when t1.PubFilDate = t2.FilDate then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'FD' and RecordUndoOK = 1
end

--Pub Date
If exists(select 1 from @tmpUndo where ChangeField = 'PD' and RecordUndoOK = 1)
Begin
	Update t1
		Set PubDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end	from tblPatCountryApplication t1 	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId
	    where t3.ChangeField = 'PD'	and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourPubDate = t2.PubDate,t1.MarkPubDate = case when t1.PubPubDate = t2.PubDate then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'PD' and RecordUndoOK = 1
end

--Iss Date
If exists(select 1 from @tmpUndo where ChangeField = 'ID' and RecordUndoOK = 1)
Begin
	Update t1
		Set IssDate = case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end	from tblPatCountryApplication t1	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId
	    where t3.ChangeField = 'ID'		and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourIssDate = t2.IssDate,t1.MarkIssDate = case when t1.PubIssDate = t2.IssDate then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'ID' and RecordUndoOK = 1
end

--Parent/PCT Date
If exists(select 1 from @tmpUndo where ChangeField = 'CD' and RecordUndoOK = 1)
Begin
	Update t1
		Set PCTDate = case when t1.CaseType In('PCT','EPP') then case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end
		              else t1.PCTDate end,
		    ParentFilDate = case when t1.CaseType Not In('PCT','EPP') then case when isdate(t3.OldValue) = 1 then convert(smalldatetime, t3.OldValue) else null end
		              else t1.ParentFilDate end
		from tblPatCountryApplication t1
		Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'CD'and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.YourParentPCTDate = case when t2.CaseType In('PCT','EPP') then t2.PCTDate else t2.ParentFilDate end,
	t1.MarkPCTDate = case when t1.PubParentPCTDate = case when t2.CaseType In('PCT','EPP') then t2.PCTDate else t2.ParentFilDate end then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'CD' and RecordUndoOK = 1
end

--Case Type
If exists(select 1 from @tmpUndo where ChangeField = 'CT' and RecordUndoOK = 1)
Begin
	Update t1
		Set CaseType = case when t3.OldValue > '' then t3.OldValue else t1.CaseType end from tblPatCountryApplication t1
		Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'CT'and RecordUndoOK = 1
	If @@error <> 0 goto Error
	Update t1 Set t1.CaseType = t2.CaseType,t1.MarkCaseType = case when t1.PubCaseType = t2.CaseType then '' else '*' end from tblPubNumberConverted t1	Inner Join 
	tblPatCountryApplication t2 on t1.AppId=t2.AppId Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where t3.ChangeField = 'CT' and RecordUndoOK = 1

	--restore previous country law actions
	Set Identity_Insert tblPatActionDue On
	Insert Into tblPatActionDue(ActId,AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ResponseDate,VerifyDate,ComputerGenerated,IsElectronic,ResponsibleID,
           Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate,[Source],IsOfficeAction,AutoDocketWorkflowStatus,DateVerified,VerifiedBy,VerifierId)
      Select  Distinct adLog.ActId, adLog.AppId,adLog.CaseNumber,adLog.Country,adLog.SubCase,adLog.ActionType,adLog.BaseDate,adLog.ResponseDate,adLog.VerifyDate,adLog.ComputerGenerated,adLog.IsElectronic,
	       adLog.ResponsibleID,adLog.Remarks,adLog.CreatedBy,adLog.UpdatedBy,adLog.DateCreated,adLog.LastUpdate,adLog.[Source],adLog.IsOfficeAction,adLog.AutoDocketWorkflowStatus,
		   adLog.DateVerified,adLog.VerifiedBy,adLog.VerifierId From tblPdtUpdLogActionDue adLog Where (adLog.JobId=@JobId or adLog.BiblioLogId=@LogId) 
		   and not exists(select 1 from tblPatActionDue ad Where ad.ActId=adLog.ActId)
    Set Identity_Insert tblPatActionDue Off

	Set Identity_Insert tblPatDueDate On
	Insert Into tblPatDueDate(DDId,ActId,ActionDue,DueDate,Indicator,DateTaken,Remarks,IsForVerify,IsVerifyDate,JobId_EPDS,CreatedBy,UpdatedBy,DateCreated,LastUpdate,[Source],
           AttorneyID,MarkedTakenBy)
		   Select Distinct ddLog.DdId, ddLog.ActId,ddLog.ActionDue,ddLog.DueDate,ddLog.Indicator,ddLog.DateTaken,ddLog.Remarks,ddLog.IsForVerify,ddLog.IsVerifyDate,ddLog.JobId_EPDS,
		   ddLog.CreatedBy,ddLog.UpdatedBy,ddLog.DateCreated,ddLog.LastUpdate,ddLog.[Source],ddLog.AttorneyID,ddLog.MarkedTakenBy from tblPdtUpdLogDueDate ddLog
		   Inner Join tblPdtUpdLogActionDue adLog On adLog.ActId=ddLog.ActId and adLog.JobId=ddLog.JobId Where (adLog.JobId=@JobId or adLog.BiblioLogId=@LogId)  
    	   and not exists(select 1 from tblPatDueDate dd Where dd.DdId=ddLog.DdId)
     Set Identity_Insert tblPatDueDate Off
end

-- Application Status
If exists(select 1 from @tmpUndo where ChangeField IN ('AN','PN','IN','FD','PD','ID') and RecordUndoOK = 1)
Begin
	Update t1
		Set ApplicationStatus = dbo.fnPatGetStatus(t1.ApplicationStatus, t1.FilDate, t1.PubDate, t1.IssDate, t1.AppNumber,t1.PubNumber,t1.PatNumber),
		    ApplicationStatusDate = case when t1.IssDate is not null then t1.IssDate 
								  when t1.PubDate is not null then t1.PubDate 
								  when t1.FilDate is not null then t1.FilDate 
								else t1.ApplicationStatusDate end
	from tblPatCountryApplication t1	Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId where ChangeField IN ('AN','PN','IN','FD','PD','ID')
		and RecordUndoOK = 1
	If @@error <> 0 goto Error
end

/* Set Last Update and User who Updated the country application*/
Update t1
	Set LastUpdate = @UndoDate,
		UpdatedBy = @UpdatedBy
from tblPatCountryApplication t1
		Inner Join @tmpUndo t3 ON t1.AppId = t3.AppId
where RecordUndoOK = 1
If @@error <> 0 goto Error

/* delete ctry law generated actions */
Delete d From tblPatDueDate d Inner Join tblPatActionDue a on a.ActId=d.ActId Inner Join @tmpUndo tmp on tmp.AppId=a.AppId and d.JobId_EPDS=tmp.JobId Where d.JobId_EPDS > 0 
Delete a From tblPatActionDue a Inner Join @tmpUndo tmp on tmp.AppId=a.AppId Where a.ComputerGenerated=1 and Not Exists(Select 1 From tblPatDueDate d Where d.actId=a.ActId)

Logs:

	/* mark undone records. UndoDate is null when record is to be undone but conditions to undo it were not met*/
	Update t1
		Set UndoBy = case when RecordUndoOK = 1 then @UpdatedBy else null end,
			UndoDate = case when RecordUndoOK = 1 then @UndoDate else null end
	from tblPdtUpdLogBiblio t1
		Inner Join @tmpUndo t2 on t1.BiblioLogId = t2.LogId
	
	If @@error <> 0 goto Error

	If @@trancount > 0 begin
	  Commit Transaction
	   return 1
    End


Error:
	If @@trancount > 0 rollback tran
	return -1
GO

ALTER PROCEDURE [dbo].[procPdtCompareData_UpdateSentDate_EPDS]
as 
begin

	Declare @SentDate datetime

	Set @SentDate = getdate()

	-- update sent date
	Update [00] Set [00].SentDate=@SentDate FROM (Select * From tblPubNumberConverted Where
	((PubAppNo=StdAppNo Or MarkAppNo='') And PubAppNo > '')  Or ((PubPubNo=StdPubNo Or MarkPubNo='') And PubPubNo > '') Or 
	((PubPatNo=StdPatNo Or MarkPatNo='') And PubPatNo > '')  Or (PubAppNo=YourAppNo And PubAppNo > '') Or 
	(PubPubNo=YourPubNo And PubPubNo > '') Or (PubPatNo=YourPatNo And PubPatNo > '') Or 
	((Left([StdAppNo],2) + [YearAppNo] + right(replicate('0',2) + Substring([StdAppNo],3,6),6) = PubAppNo Or MarkAppNo='e') And 
    (Country='WO'))) As [00] 
	Inner Join tblPatCountryApplication ca On ca.appid=[00].appid 
	Where [00].Active = 1 And ((Case When IsNull([00].ExCludeCaseType,0)=1 Then '' 
	 Else [MarkCaseType] End) + (Case When IsNull([00].ExCludeFilDate,0)=1 Then '' Else [MarkFilDate] End) + 
	(Case When  IsNull([00].ExCludeAppNo,0)=1 Then '' Else [MarkAppNo] End) + (Case When  IsNull([00].ExCludePubNo,0)=1 Then '' 
	 Else [MarkPubNo] End) + (Case When  IsNull([00].ExCludePubDate,0)=1 Then ''  Else [MarkPubDate] End) + 
	(Case When  IsNull([00].ExCludePatNo,0)=1 Then '' Else [MarkPatNo] End) + (Case When  IsNull([00].ExCludeIssDate,0)=1 Then '' 
	Else [MarkIssDate] End) + (Case When  IsNull([00].ExCludeParentDate,0)=1 Then '' Else [MarkPCTDate] End) +
	Case When [Send]=1 Then '1' Else '' End > '') And [00].ExcludeCompare=0 And [00].SentDate Is Null 

    -- log sent records
    Insert Into tblPubNumberConvertedLog
           (AppID,CaseNumber,Country,SubCase,CaseType,YourAppNo,YourPubNo,YourPatNo,StdAppNo,StdPubNo,StdPatNo,PubAppNo,PubPubNo,
            PubPatNo,PubFilDate,PubPubDate,PubIssDate,YourFildate,YourPubDate,YourIssDate,YourParentPCTDate,UpdatedAppNo,UpdatedPubNo,
            UpdatedPatNo,TempAppNo,TempPubNo,TempPatNo,YearAppNo,YearPubNo,YearPatNo,ChkDigitAppNo,ChkDigitPubNo,ChkDigitPatNo,Active,
            ExcludeCompare,UserID,DateCreated,LastUpdate,CityAppNo,CityPubNo,CityPatNo,MarkAppNo,MarkPubNo,MarkPatNo,MarkFilDate,MarkPubDate,
            MarkIssDate,ProcessFlag,UpdatePMS,Remarks,MarkCaseType,MarkPCTDate,MarkPCTNo,SentDate,ExcludeCaseType,ExcludeFilDate,[Send],
            PFSId,ExcludeAppNo,PubParentPCTDate,ExcludePubNo,ExcludePubDate,ExcludePatNo,ExcludeIssDate,ExcludeParentDate,DispAppNo,
            DispPubNo,DispPatNo,YourApplicationStatus,ExcludedReviewed,PubCaseType,PubCaseType2,CaseTypeMarker)
     Select AppID,CaseNumber,Country,SubCase,CaseType,YourAppNo,YourPubNo,YourPatNo,StdAppNo,StdPubNo,StdPatNo,PubAppNo,PubPubNo,
            PubPatNo,PubFilDate,PubPubDate,PubIssDate,YourFildate,YourPubDate,YourIssDate,YourParentPCTDate,UpdatedAppNo,UpdatedPubNo,
            UpdatedPatNo,TempAppNo,TempPubNo,TempPatNo,YearAppNo,YearPubNo,YearPatNo,ChkDigitAppNo,ChkDigitPubNo,ChkDigitPatNo,Active,
            ExcludeCompare,UserID,DateCreated,LastUpdate,CityAppNo,CityPubNo,CityPatNo,MarkAppNo,MarkPubNo,MarkPatNo,MarkFilDate,MarkPubDate,
            MarkIssDate,ProcessFlag,UpdatePMS,Remarks,MarkCaseType,MarkPCTDate,MarkPCTNo,SentDate,ExcludeCaseType,ExcludeFilDate,[Send],
            PFSId,ExcludeAppNo,PubParentPCTDate,ExcludePubNo,ExcludePubDate,ExcludePatNo,ExcludeIssDate,ExcludeParentDate,DispAppNo,
            DispPubNo,DispPatNo,YourApplicationStatus,ExcludedReviewed,PubCaseType,PubCaseType2,CaseTypeMarker  From tblPubNumberConverted
      Where SentDate >= CAST( @SentDate AS Date) And SentDate <= CAST( @SentDate + 1 AS Date)
     --Where SentDate = @SentDate

	-- update reviewed flag for excluded cases
	Update c Set c.ExcludedReviewed = 1 From tblPubNumberConverted c Where (c.ExcludedReviewed is null or c.ExcludedReviewed=0) And
		   (c.ExcludeCaseType=1 or c.ExcludeFilDate=1 or c.ExcludeAppNo=1 or c.ExcludePubNo=1 or
 		   c.ExcludePubDate=1 or c.ExcludePatNo=1 or c.ExcludeIssDate=1 or c.ExcludeParentDate=1 or c.ExcludeCompare=1) and c.sentdate is null

    --for the RTS Compare - update screen
    Update t1 Set t1.UpdateAppNo=Case When t1.MarkAppNo > '' and isnull(t1.ExcludeAppNo,0) <> 1 then 1 else 0 end, 
		t1.UpdatePubNo=Case When t1.MarkPubNo > '' and isnull(t1.ExcludePubNo,0) <> 1 then 1 else 0 end, 
		t1.UpdatePatNo=Case When t1.MarkPatNo > '' and isnull(t1.ExcludePatNo,0) <> 1 then 1 else 0 end, 
		t1.UpdateFilDate=Case When t1.MarkFilDate > '' and isnull(t1.ExcludeFilDate,0) <> 1 then 1 else 0 end, 
		t1.UpdatePubDate=Case When t1.MarkPubDate > '' and isnull(t1.ExcludePubDate,0) <> 1 then 1 else 0 end, 
		t1.UpdateIssDate=Case When t1.MarkIssDate > '' and isnull(t1.ExcludeIssDate,0) <> 1 then 1 else 0 end, 
		t1.UpdateParentPCTDate=Case When t1.MarkPCTDate > '' and isnull(t1.ExcludeParentDate,0) <> 1 then 1 else 0 end, 
		t1.UpdateCaseType=Case When t1.MarkCaseType > '' and isnull(t1.ExcludeCaseType,0) <> 1 then 1 else 0 end 
        From tblPubNumberConverted t1 Where SentDate >= CAST( @SentDate AS Date) And SentDate <= CAST( @SentDate + 1 AS Date)

end
go
/* ronald 05222024 end*/

/* ty 20240524 */
/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp]    Script Date: 5/24/2024 11:33:46 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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
	   Select  @ImportId,2, FormatMessage('Priority Country is not on file: %s',list.PriorityCountry),list.RowNo+1 From #tmpDataImportList list 
	   Where ISNULL(list.PriorityCountry,'')>'' And Not Exists(Select 1 From tblPatCountry ctry Where ctry.Country=list.PriorityCountry)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Priority Case Type is not on file: %s',list.PriorityCaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where ISNULL(list.PriorityCaseType,'')>'' And Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.PriorityCaseType)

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

GO

/****** Object:  StoredProcedure [dbo].[procDataImport_CountryApp]    Script Date: 5/29/2024 10:39:07 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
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
	   Select  @ImportId,2, FormatMessage('Priority Country is not on file: %s',list.PriorityCountry),list.RowNo+1 From #tmpDataImportList list 
	   Where ISNULL(list.PriorityCountry,'')>'' And Not Exists(Select 1 From tblPatCountry ctry Where ctry.Country=list.PriorityCountry)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Case Type is not on file: %s',list.CaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.CaseType)

	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select  @ImportId,2, FormatMessage('Priority Case Type is not on file: %s',list.PriorityCaseType),list.RowNo+1 From #tmpDataImportList list 
	   Where ISNULL(list.PriorityCaseType,'')>'' And Not Exists(Select 1 From tblPatCaseType cType Where cType.CaseType=list.PriorityCaseType)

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
        and Not Exists(Select 1 From tblPatAssignmentStatus st Where st.AssignmentStatus=list.AssignmentStatus)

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

GO


/****** Object:  Index [IX_tblPatCostEstimatorCountry]    Script Date: 5/29/2024 12:44:00 PM ******/
ALTER TABLE [dbo].[tblPatCostEstimatorCountry] DROP CONSTRAINT [IX_tblPatCostEstimatorCountry] WITH ( ONLINE = OFF )
GO

SET ANSI_PADDING ON
GO

/****** Object:  Index [IX_tblPatCostEstimatorCountry]    Script Date: 5/29/2024 12:44:01 PM ******/
ALTER TABLE [dbo].[tblPatCostEstimatorCountry] ADD  CONSTRAINT [IX_tblPatCostEstimatorCountry] UNIQUE CLUSTERED 
(
	[KeyId] ASC,
	[Country] ASC,
	[CaseType] ASC,
	[EntityStatus] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

/****** Object:  UserDefinedFunction [dbo].[fnPatGetCostEstimatorCostDetail]    Script Date: 5/29/2024 3:21:17 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER         function [dbo].[fnPatGetCostEstimatorCostDetail](
	@showAnnuity bit = 0
)
RETURNS @Result TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float, CaseType varchar(8))
AS 

BEGIN

-- Source: C for Country Cost, G for General Cost, F for Fee, A for Annuity.

declare @QuestionList table ( KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, Country varchar(5), CountryName varchar(50), CaseType varchar(8), Description nvarchar(max), Answer nvarchar(max)
	, DataType int, DefaultValue nvarchar(max), Cost money, AltCost money, MultCost money, Opts nvarchar(2), ExchangeRate float
	, AllowanceRate float, IsChild bit, ActualCost float, ConvertedCost float)

--GET MAIN COSTS tblPatCECountryCost
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, 0, cs.Country, c.CountryName, cs.CaseType, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0, ActualCost = CAST(0 AS float), ConvertedCost = CAST(0 AS float)
--INTO #QuestionList
From tblPatCEQuestionCountry qc WITH(NOLOCK) 
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType <> 5 and cc.DataType <> 6 and qc.CCId is null and cc.ActiveSwitch = 1

--GET CHILD COSTS tblPatCECountryCostChild
INSERT INTO @QuestionList
Select distinct qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cs.CaseType, ccc.CDescription, qc.Answer, cc.DataType, ccc.CDefaultValue
, ccc.CCost, ccc.CAltCost, ccc.CMultCost, ccc.COpts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 1, ActualCost = 0, ConvertedCost = 0
From tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 and ccc.CDataType = 4 and qc.CCId is not null and ccc.CActiveSwitch = 1



declare @CountryListWithRate table ( KeyId INT, CECountryId INT, Country varchar(5), CountryName varchar(50), ExchangeRate float, AllowanceRate float, EntityStatus varchar(8), CaseType varchar(8))

INSERT INTO @CountryListWithRate
select distinct q.KeyId, q.CECountryId, q.Country, CountryName, ExchangeRate, AllowanceRate, EntityStatus = CASE ce.Applicant WHEN 0 THEN 'LE' WHEN 1 THEN 'SE' WHEN 2 THEN 'ME' ELSE '' END, cs.CaseType
From @QuestionList q 
INNER JOIN tblPatCostEstimator ce WITH(NOLOCK) ON q.KeyId = ce.KeyId
INNER JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON q.CECountryId = cs.CECountryId

----select * from #CountryListWithRate


--INSERT INTO @QuestionList
--select clwr.KeyId, 0, clwr.Country, clwr.CountryName, gc.Description, qg.Answer, gc.DataType, gc.DefaultValue
--, gc.Cost, gc.AltCost, gc.MultCost, gc.Opts, clwr.ExchangeRate
--, clwr.AllowanceRate, IsChild = 0, ActualCost = 0, ConvertedCost = 0
--From @CountryListWithRate clwr
--INNER JOIN tblPatCEQuestionGeneral qg WITH(NOLOCK) ON clwr.KeyId=qg.KeyId
--INNER JOIN tblPatCEGeneralCost gc WITH(NOLOCK) ON qg.CostId=gc.CostId
--LEFT JOIN tblPatCountry c WITH(NOLOCK) ON clwr.Country = c.Country

--FeeSetupName and GeneralSetupName START
/*
FeeSetupName and GeneralSetupName are setup in tblClient;
If ContactPerson is linked to only 1 client, use settings from Client - use Default if settings from Client are null
If ContactPerson is not linked to any client, check AppId/InvId/DDId from tblPatCostEstimator to link to a Client record - if all are null, use Default
If ContactPerson is linked to multiple client, same as above - check AppId/InvId/DDId
*/
DECLARE @FeeGeneralSetup table ( KeyId INT, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100))

--Get all KeyIds that need to check from Base Application (AppId/InvId/DDId)
--ContactPerson is not linked to any client OR ContactPerson is linked to multiple clients
DECLARE @FeeGeneralSetupBaseApp TABLE (KeyId int, FeeSetupName nvarchar(100), GeneralSetupName nvarchar(100), ClientId int)
INSERT INTO @FeeGeneralSetupBaseApp(KeyId, FeeSetupName, GeneralSetupName, ClientId)
SELECT DISTINCT c.KeyId, cl.CEFeeSetupName, ce.CostSetup, ISNULL(cc.ClientID, 0)
		FROM tblPatCostEstimator c
		INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
		INNER JOIN tblCPiUserEntityFilter uef WITH(NOLOCK) ON uef.UserId = u.Id
		LEFT JOIN tblClientContact cc WITH(NOLOCK) ON uef.EntityId = cc.ContactID
		LEFT JOIN tblClient cl WITH(NOLOCK) ON cc.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE u.UserType = 2 AND c.UserId IS NOT NULL 

--Get settings from records w/o dups; use Default if null
--Get all KeyIds where ContactPeron is linked to only 1 client - use Default if null
INSERT INTO @FeeGeneralSetup (KeyId)
SELECT KeyId FROM @FeeGeneralSetupBaseApp WHERE ClientId <> 0 GROUP BY KeyId HAVING count(*) = 1

UPDATE main
SET main.FeeSetupName = ISNULL(sub.FeeSetupName, 'Default'), main.GeneralSetupName = ISNULL(sub.GeneralSetupName, 'Default')
FROM @FeeGeneralSetup main
INNER JOIN @FeeGeneralSetupBaseApp sub ON main.KeyId = sub.KeyId

DELETE FROM @FeeGeneralSetupBaseApp WHERE KeyId IN (SELECT KeyId FROM @FeeGeneralSetup)

--Process @FeeGeneralSetupBaseApp - try to link to Client from AppId/InvId/DDId
DECLARE @TempKeyId int, @InvId int, @AppId int, @DDId int
DECLARE crs CURSOR FOR 
SELECT KeyId, ISNULL(InvId, 0), ISNULL(AppId, 0), ISNULL(DDId, 0)
FROM tblPatCostEstimator WHERE KeyId IN (SELECT DISTINCT KeyId FROM @FeeGeneralSetupBaseApp)
OPEN crs  
FETCH NEXT FROM crs INTO @TempKeyId, @InvId, @AppId, @DDId
WHILE @@FETCH_STATUS = 0  
BEGIN  
      --Check from InvId
	  IF (@InvId > 0) 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.CEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblPatInvention inv 
		LEFT JOIN tblClient cl WITH(NOLOCK) ON inv.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE inv.InvId = @InvId
	  END
	  --Check from AppId
	  ELSE IF (@AppId > 0)
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.CEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblPatCountryApplication app
		INNER JOIN tblPatInvention inv WITH(NOLOCK) ON app.InvId = inv.InvId
		LEFT JOIN tblClient cl WITH(NOLOCK) ON inv.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE app.AppId = @AppId
	  END
	  --Check from DDId (Foreign Filing)
	  ELSE IF (@DDId > 0)
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		SELECT DISTINCT @TempKeyId, ISNULL(cl.CEFeeSetupName, 'Default'), ISNULL(ce.CostSetup, 'Default')
		FROM tblPatDueDate dd 
		INNER JOIN tblPatActionDue ad WITH(NOLOCK) ON dd.ActId = ad.ActId
		INNER JOIN tblPatCountryApplication app WITH(NOLOCK) ON ad.AppId = app.AppId
		INNER JOIN tblPatInvention inv WITH(NOLOCK) ON app.InvId = inv.InvId
		LEFT JOIN tblClient cl WITH(NOLOCK) ON inv.ClientID = cl.ClientID
		LEFT JOIN tblPatCEGeneralSetup ce WITH(NOLOCK) ON cl.PatCEGeneralId = ce.CEGeneralId
		WHERE dd.DDId = @DDId
	  END
	  --If everything is null, use Default
	  ELSE 
	  BEGIN
		INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
		VALUES (@TempKeyId, 'Default', 'Default')
	  END

      FETCH NEXT FROM crs INTO @TempKeyId, @InvId, @AppId, @DDId 
END 
CLOSE crs  
DEALLOCATE crs 

--Use Default for non-ContactPerson
INSERT INTO @FeeGeneralSetup(KeyId, FeeSetupName, GeneralSetupName)
SELECT DISTINCT c.KeyId, 'Default', 'Default'
FROM tblPatCostEstimator c
INNER JOIN tblCPiUsers u WITH(NOLOCK) on c.UserId = u.Id
LEFT JOIN @FeeGeneralSetup fee ON fee.KeyId = c.KeyId
WHERE u.UserType <> 2 AND fee.KeyId IS NULL

--Get General costs from @FeeGeneralSetup
INSERT INTO @QuestionList
select clwr.KeyId, 'G', gc.CEGeneralId, gc.CostId, 0, clwr.Country, clwr.CountryName, '' AS CaseType, gc.[Description], gc.DefaultValue AS Answer, gc.DataType, gc.DefaultValue
, gc.Cost, gc.AltCost, gc.MultCost, gc.Opts, 1 AS ExchangeRate
, 0 AS AllowanceRate, IsChild = 0, ActualCost = 0, ConvertedCost = 0
From @CountryListWithRate clwr
INNER JOIN @FeeGeneralSetup qg ON clwr.KeyId=qg.KeyId
INNER JOIN tblPatCEGeneralSetup gs WITH(NOLOCK) ON qg.GeneralSetupName = gs.CostSetup
INNER JOIN tblPatCEGeneralCost gc WITH(NOLOCK) ON gs.CEGeneralId=gc.CEGeneralId
WHERE gc.ActiveSwitch = 1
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
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cs.CaseType, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
, cc.Cost, cc.AltCost, cc.MultCost, cc.Opts, isnull(ct.ExchangeRate, 0) AS ExchangeRate
, isnull(ct.AllowanceRate, 0) AS AllowanceRate, IsChild = 0
, ActualCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')<>'' Then 0 Else
					ISNULL(ccc.CCost, 0)					
				End
, ConvertedCost = CASE WHEN ccc.CCId is null OR ISNULL(ccc.CurrencyType,'')='' Then 0 Else
					ISNULL(ccc.CCost, 0)*(ISNULL(cct.ExchangeRate,0)+ISNULL(cct.AllowanceRate,0))
				End
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId AND qc.Answer = ccc.CDescription
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 5 and ccc.CActiveSwitch = 1

--DataType is NumericRange(6)
INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cs.CaseType, cc.Description, qc.Answer, cc.DataType, cc.DefaultValue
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
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CostId = ccc.CostId 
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
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
where --keyid
cc.DataType = 6 AND ccc.CActiveSwitch=1

-- Sub Numeric Cost

declare @SNCParentList table ( KeyId INT, CostId INT, Country varchar(5), CountryName varchar(50), CaseType varchar(8), Answer nvarchar(max))

INSERT INTO @SNCParentList
Select qc.KeyId, qc.CostId, cs.Country, c.CountryName, cs.CaseType, qc.Answer
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
where --keyid
cc.DataType = 4 AND qc.CCId is null AND ISNULL(qc.Answer,'')<>'' and cc.ActiveSwitch = 1


INSERT INTO @QuestionList
Select qc.KeyId, 'C', cs.CECountryId, qc.CostId, ISNULL(ccc.CCId, 0), cs.Country, c.CountryName, cs.CaseType, ccc.CDescription, qc.Answer, ccc.CDataType, ccc.CDefaultValue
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
From
tblPatCEQuestionCountry qc WITH(NOLOCK)
INNER JOIN tblPatCECountryCost cc WITH(NOLOCK) ON qc.CostId=cc.CostId
LEFT JOIN tblPatCECountryCostChild ccc WITH(NOLOCK) ON qc.CCId = ccc.CCId 
LEFT JOIN tblPatCECountrySetup cs WITH(NOLOCK) ON cs.CECountryId = cc.CECountryId
LEFT JOIN tblPatCountry c WITH(NOLOCK) ON cs.Country = c.Country
LEFT JOIN tblCurrencyType ct WITH(NOLOCK) ON cs.CurrencyType = ct.CurrencyType
LEFT JOIN tblCurrencyType cct WITH(NOLOCK) ON ccc.CurrencyType = cct.CurrencyType
INNER JOIN @SNCParentList p ON p.KeyId = qc.KeyId and p.CostId = qc.CostId
AND NOT (p.Answer = 'yes' AND ccc.CCost=0 AND ccc.CAltCost > 0) AND NOT (p.Answer = 'no' AND ccc.CCost>0 AND ccc.CAltCost = 0)
where --keyid
cc.DataType = 4 AND ccc.CDataType = 3 AND qc.CCId is not null and ccc.CActiveSwitch = 1


-- FEE COST

--declare @FeeSetUpList table ( KeyId INT, FeeSetUpName nvarchar(100))

--INSERT INTO @FeeSetUpList
--SELECT distinct KeyId, 
--FeeSetupName = CASE WHEN u.Id is null Then ''
--	When u.UserType <> 2 Then 'Default'
--	Else 
--		cl.CEFeeSetupName
--	End
--FROM tblPatCostEstimator ce WITH(NOLOCK)
--LEFT JOIN tblCPiUsers u WITH(NOLOCK) ON ce.UserId = u.Id
--LEFT JOIN (SELECT top 1 * FROM tblCPiUserEntityFilter uef WITH(NOLOCK)) AS uef ON u.UserType = 2 AND uef.UserId = u.Id
--LEFT JOIN tblClient cl WITH(NOLOCK) ON EXISTS(SELECT 1 FROM tblClientContact cc WHERE cc.ClientID=cl.ClientID and uef.EntityId=cc.ContactID)


Declare @now datetime
Set @now = GETDATE()

--tblPatCostEstimator.Applicante => 0 = LE (large entity); 1 = SE (Small Entity); 2 = ME (Micro Entity)
INSERT INTO @QuestionList
SELECT c.KeyId, 'F', 0, 0, 0, c.Country, c.CountryName, c.CaseType, Description = cef.CEFeeSetupName, 'Fee' AS Answer, 0 AS DataType, 0 AS DefaultValue
, 0 AS Cost, 0 AS AltCost, 0 AS MultCost, '' AS Opts, c.ExchangeRate
, c.AllowanceRate, IsChild = 0, ActualCost = cefd.Amount, ConvertedCost = 0 
FROM @CountryListWithRate c 
INNER JOIN tblPatCEFee_Dtl cefd WITH(NOLOCK) ON c.Country=cefd.Country 
												AND (c.CaseType = cefd.CaseType OR ISNULL(cefd.CaseType,'') = '') 
												AND (cefd.EntityStatus = c.EntityStatus OR ISNULL(cefd.EntityStatus,'') = '')
INNER JOIN tblPatCEFee cef WITH(NOLOCK) ON  cef.FeeSetupId = cefd.FeeSetupId
INNER JOIN @FeeGeneralSetup fgl ON c.KeyId = fgl.KeyId AND cef.CEFeeSetupName = fgl.FeeSetupName
WHERE (cefd.EffFromDate is null or @now>=cefd.EffFromDate) 
AND (cefd.EffToDate is null or @now<=cefd.EffToDate) 


-- ANNUITY COST
If @showAnnuity = 1 
BEGIN
	DECLARE @AnnuityCountryListWithRate table (KeyId INT, CEAnnuityId INT, Country varchar(5), CountryName varchar(50), CaseType varchar(8), ExchangeRate float, AllowanceRate float)

	--GET MATCHED ANNUITIES FROM COUNTRY AND CASETYPES AND ENTITY STATUS
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName, list.CaseType
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND ISNULL(list.EntityStatus, '') = ISNULL(ann.EntityStatus, '') AND ann.CaseType LIKE '%|' + list.CaseType + '|%' 
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType

	--GET MATCHED ANNUITIES FROM COUNTRY AND ENTITY STATUS AND empty CASETYPE
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName, list.CaseType
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND ISNULL(list.EntityStatus, '') = ISNULL(ann.EntityStatus, '') AND (ann.CaseType IS NULL OR ann.CaseType LIKE '')
	LEFT JOIN @AnnuityCountryListWithRate al ON list.KeyId = al.KeyId AND al.Country = list.Country
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType
	WHERE al.KeyId IS NULL AND al.Country IS NULL

	--GET MATCHED ANNUITIES FROM COUNTRY AND empty ENTITY STATUS AND CASETYPE
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName, list.CaseType
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND (ann.EntityStatus IS NULL OR ann.EntityStatus LIKE '') AND ann.CaseType LIKE '%|' + list.CaseType + '|%' 
	LEFT JOIN @AnnuityCountryListWithRate al ON list.KeyId = al.KeyId AND al.Country = list.Country
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType
	WHERE al.KeyId IS NULL AND al.Country IS NULL

	--GET MATCHED ANNUITIES FROM COUNTRY AND empty ENTITY STATUS AND empty CASETYPE 
	INSERT INTO @AnnuityCountryListWithRate
	SELECT list.KeyId, ann.CEAnnuityId, list.Country, list.CountryName, list.CaseType
	--, list.ExchangeRate, list.AllowanceRate
	, isnull(cur.ExchangeRate, 0) AS ExchangeRate
	, isnull(cur.AllowanceRate, 0) AS AllowanceRate
	FROM tblPatCEAnnuitySetup ann WITH(NOLOCK)
	INNER JOIN @CountryListWithRate list ON list.Country = ann.Country AND (ann.EntityStatus IS NULL OR ann.EntityStatus LIKE '') AND (ann.CaseType IS NULL OR ann.CaseType LIKE '')
	LEFT JOIN @AnnuityCountryListWithRate al ON list.KeyId = al.KeyId AND al.Country = list.Country
	LEFT JOIN tblCurrencyType cur WITH(NOLOCK) ON ann.CurrencyType = cur.CurrencyType
	WHERE al.KeyId IS NULL AND al.Country IS NULL


	INSERT INTO @QuestionList
	SELECT ann.KeyId, 'A', ann.CEAnnuityId, cost.CostId, 0, ann.Country, ann.CountryName, ann.CaseType,
	'Annuity' AS [Description], '' AS [Answer], 
	0 AS DataType, 0 AS DefaultValue, 0 AS Cost, 0 AS AltCost, 0 AS MultCost, '' AS Opts, 
	ann.ExchangeRate, ann.AllowanceRate, IsChild = 0, 
	ActualCost = (cost.Y1+cost.Y2+cost.Y3+cost.Y4+cost.Y5+cost.Y6+cost.Y7+cost.Y8+cost.Y9+cost.Y10+cost.Y11+cost.Y12+cost.Y13+cost.Y14+cost.Y15+cost.Y16+cost.Y17+cost.Y18+cost.Y19+cost.Y20), 
	ConvertedCost = 0 
	FROM tblPatCEAnnuityCost cost WITH(NOLOCK)
	INNER JOIN @AnnuityCountryListWithRate ann ON cost.CEAnnuityId = ann.CEAnnuityId
	WHERE cost.ActiveSwitch = 1

END
-- ANNUITY COST

INSERT INTO @Result
SELECT KeyId, Source, CECountryId, CostId, CCId, IsChild, Country, CountryName, Description, Answer, DataType, Cost = Case When ActualCost <> 0 Then ActualCost*(ExchangeRate+AllowanceRate) Else ConvertedCost End, CaseType
FROM @QuestionList

RETURN
END
GO

/****** Object:  StoredProcedure [dbo].[procWebPatCostEstimatorGetAllCost]    Script Date: 5/29/2024 3:39:18 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER   PROCEDURE [dbo].[procWebPatCostEstimatorGetAllCost]
       (      
              @KeyId int = 0
              )
AS

Set NoCount ON

Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

Declare @showAnnuity bit = 0
--SELECT KeyId, Country, CountryName, ROUND(SUM(Cost), 2) AS EstimatedCost FROM [fnPatGetCostEstimatorCostDetail]() 
SELECT KeyId, Country, CountryName, CaseType, CEILING(SUM(Cost)) AS EstimatedCost FROM [fnPatGetCostEstimatorCostDetail](@showAnnuity) 
WHERE Keyid = @KeyId
GROUP BY KeyId, Country, CountryName, CaseType

GO

/****** Object:  StoredProcedure [dbo].[procWebPatCostEstimatorPrintScreen]    Script Date: 5/29/2024 3:29:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER                                                                     PROCEDURE [dbo].[procWebPatCostEstimatorPrintScreen]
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
		, @PrintAnnuityCost bit = 0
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
	FROM [tblPatCostEstimator] [ce] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [ce].[KeyId] = [t].[Id]

	Declare @CostDetail TABLE (KeyId INT, Source varchar(1), CECountryId INT, CostId INT, CCId INT, IsChild bit, Country varchar(5), CountryName varchar(50), Description nvarchar(max), Answer nvarchar(max), DataType int, Cost float, CaseType varchar(8))
	
	Insert Into @CostDetail
	Select * From [fnPatGetCostEstimatorCostDetail](1)

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY CE_KeyId) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY CE_KeyId ORDER BY 
				CE_CostEstimatorName
				, DATA_KeyId desc, DATA_EntityId
				, CEC_OrderOfEntry desc, CEA_OrderOfEntry
				) AS DATA_OrderOfEntry, *
				--, CEC_KeyId desc
				--, CEC_OrderOfEntry) AS DATA_OrderOfEntry, *
	FROM
	(-- 0 CountryApplication
	SELECT DISTINCT [ce].[KeyId] AS CE_KeyId
	    , [ce].[Name] AS CE_CostEstimatorName, [CE_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId)
		, [ce].[Applicant] AS CE_Applicant, [ce].[ApplicationType] AS CE_ApplicationType
		, [ca].[AppTitle] AS CE_BaseTitle, [ca].[ApplicationStatus] AS CE_BaseApplicationStatus
		, [ca].[ParentFilDate] AS CE_BasePriorityDate
		, [ce].[FileEPO] AS CE_FileEPO, [ce].[FilePCT] AS CE_FilePCT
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
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_AnnuityCost],0)),'')
								+@FieldDelimiter+' '+ISNULL(Convert(varchar(max), Round(ctry.[CEC_TotalCost],0)),'')
								+Case When @LayoutFormat = 1 Then @FieldDelimiter+' '+ISNULL(ctry.[CEC_CostDetails],'') Else '' End
								)
								FROM ( 
								SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
								, [cec].[KeyId] AS [CEC_KeyId]
								, [cec].[Country] AS [CEC_Country]
								, [c].[CountryName] AS [CEC_CountryName]
								, [cec].[CaseType] AS [CEC_CaseType]
								, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source <> 'A')
								, [CEC_AnnuityCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source = 'A')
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
											When costdetail.Source = 'A' Then ISNULL(anncost.CostType, '')
											When costdetail.Source = 'F' Then 'Fee'
											End
										, Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
											When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
											When costdetail.Source = 'A' Then ''
											When costdetail.Source = 'F' Then ''
											End
										, ROW_NUMBER() OVER(PARTITION BY costdetail.[KeyId], costdetail.[Country] ORDER BY costdetail.CostId, costdetail.IsChild) AS OrderOfEntry
										From @CostDetail costdetail
										LEFT JOIN [tblPatCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
										LEFT JOIN [tblPatCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId
										LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = costdetail.CECountryId
										LEFT JOIN [tblPatCEAnnuityCost] AS anncost ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = anncost.CEAnnuityId and anncost.CostId = costdetail.CostId
										WHERE costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country AND @LayoutFormat = 1
										) AS detail
        										Order by detail.OrderOfEntry
        										FOR XML PATH( '' )), 1, 0, '')
								, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId] ORDER BY [cec].[Country]) AS CEC_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
								LEFT JOIN [tblPatCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
								LEFT JOIN 
									(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
									, bm.ForecastCost
									, RealCost = sum(ct.InvoiceAmount)
									, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
									From @t [t]
									INNER JOIN [tblPatCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
									INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
									LEFT JOIN [tblPatBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
									LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, ca.Country,ca.CaseType, ct.CurrencyType FROM [tblPatCostTracking] [ct]  WITH (NOLOCK)
									INNER JOIN [tblPatCountryApplication] [ca]  WITH (NOLOCK)  ON [ca].[AppId] = [ct].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0))
									AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
									AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
									where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
									group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
								) AS ctry
								WHERE ctry.CEC_KeyId = ce.KeyId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t]
	INNER JOIN [tblPatCostEstimator] [ce] WITH (NOLOCK) ON [ce].[KeyId] = [t].[KeyId]
	LEFT JOIN  [tblPatCountryApplication] [ca] WITH (NOLOCK) ON [ca].[AppId] = [ce].[AppId]
	LEFT JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
	LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	
		) AS MainTable

	LEFT JOIN
	(select DATA_KeyId = CASE WHEN CEC_KeyId IS NOT null THEN CEC_KeyId
							  WHEN CEA_KeyId IS NOT null THEN CEA_KeyId
					 END,
			DATA_EntityId = CASE WHEN CEC_EntityId IS NOT null THEN CEC_EntityId
							  WHEN CEA_EntityId IS NOT null THEN CEA_EntityId
					 END
	, * from
	(
	--2 Countries
	SELECT [cec].[EntityId] AS CEC_EntityId, [cec].[CECountryId] AS [CEC_CECountryId]
		, [cec].[KeyId] AS [CEC_KeyId]
		, [cec].[Country] AS [CEC_Country]
		, [c].[CountryName] AS [CEC_CountryName]
		, [cec].[CaseType] AS [CEC_CaseType]
		, [CEC_CountryCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source <> 'A')
		, [CEC_AnnuityCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source = 'A')
		, [CEC_CountAnnuitiesNo] = (SELECT Count(cd.KeyId) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country AND cd.Source = 'A')
		, [CEC_TotalCost] = (SELECT SUM(Cost) From @CostDetail cd Where cd.KeyId=t.KeyId AND cd.Country = cec.Country)
		, [CEC_Budget] = ISNULL(cost.RemainingAmount, 0)
		, ctryct.CurrencyType AS CEC_CtryCurrencyType
		, ctryct.ExchangeRate AS CEC_CtryExchangeRate
		, annct.CurrencyType AS CEC_CurrencyType
		, annct.ExchangeRate AS CEC_ExchangeRate
		, costdetail.Source AS [CEC_Source]
		, CEC_CostType = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'A' Then ISNULL(anncost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End
		, CEC_Stage = Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'A' Then ''
							  When costdetail.Source = 'F' Then ''
							  End
		, costdetail.[Description] AS [CEC_Description]
		, costdetail.[Answer] AS [CEC_Answer]
		, costdetail.[DataType] AS [CEC_DataType]
		, costdetail.[Cost] AS [CEC_Cost]
, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId], [cec].[CECountryId] ORDER BY [cec].[Country] desc, 
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.Stage, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.Stage, '')
							  When costdetail.Source = 'A' Then ''
							  When costdetail.Source = 'F' Then ''
							  End desc
							  ,
							Case When costdetail.Source = 'C' Then ISNULL(ctrycost.CostType, '')
							  When costdetail.Source = 'G' Then ISNULL(gencost.CostType, '')
							  When costdetail.Source = 'A' Then ISNULL(anncost.CostType, '')
							  When costdetail.Source = 'F' Then 'Fee'
							  End desc
							  , costdetail.CostId desc, costdetail.IsChild desc ) AS CEC_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
	LEFT JOIN [tblPatCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
	LEFT JOIN 
	(Select distinct top 100 percent t.KeyId, bm.BMId, bm.CostType, bm.Country, Year(bm.FromDate) AS [Year] --, bm.CurrencyType AS BM_CurrencyType
	, bm.ForecastCost
		, RealCost = sum(ct.InvoiceAmount)
		, RemainingAmount = bm.ForecastCost - ISNULL(sum(ct.InvoiceAmount),0)
		From @t [t]
		INNER JOIN [tblPatCostEstimator] ce WITH (NOLOCK) ON [t].[KeyId] = [ce].[KeyId] 
		INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [ce].[KeyId] = [cec].[KeyId]
		LEFT JOIN [tblPatBudgetManagement] [bm] WITH (NOLOCK) ON [bm].[Country] = [cec].[Country]
		LEFT JOIN (SELECT ct.InvoiceAmount, ct.CostType, ct.InvoiceDate, ca.Country,ca.CaseType, ct.CurrencyType FROM [tblPatCostTracking] [ct]  WITH (NOLOCK)
		INNER JOIN [tblPatCountryApplication] [ca]  WITH (NOLOCK)  ON [ca].[AppId] = [ct].[AppId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0))
		AS ct  ON ct.CostType = bm.CostType AND ([bm].Country is null OR [bm].Country = ct.Country) AND ([bm].CaseType is null OR [bm].CaseType = ct.CaseType) AND ([bm].CurrencyType is null OR [bm].CurrencyType = ct.CurrencyType) 
		AND (ct.InvoiceDate >= bm.FromDate AND ct.InvoiceDate <= bm.ToDate)
		where @ShowBudget <> 0 AND bm.CostType like '%filing%' AND (ce.ProjectedFilDate is null or (bm.FromDate >= ce.ProjectedFilDate AND bm.ToDate <= ce.ProjectedFilDate))
		group by t.KeyId, bm.BMId, bm.CostType, bm.Country, bm.FromDate, bm.CurrencyType, bm.ForecastCost) AS cost ON cec.Country = cost.Country  AND cost.KeyId = cec.KeyId
	LEFT JOIN @CostDetail AS costdetail ON costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country
	LEFT JOIN [tblPatCECountryCost] AS ctrycost ON costdetail.Source = 'C' AND ctrycost.CostId = costdetail.CostId
	LEFT JOIN [tblPatCEGeneralCost] AS gencost ON costdetail.Source = 'G' AND gencost.CostId = costdetail.CostId
	LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = costdetail.CECountryId
	LEFT JOIN [tblPatCEAnnuityCost] AS anncost ON costdetail.Source = 'A' AND annsetup.CEAnnuityId = anncost.CEAnnuityId and anncost.CostId = costdetail.CostId

	LEFT JOIN (Select distinct cec2.KeyId, cec2.EntityId, annct2.CurrencyType, annct2.ExchangeRate FROM @t [t2] 
	INNER JOIN [tblPatCostEstimatorCountry] cec2 WITH (NOLOCK) ON [t2].[KeyId] = [cec2].[KeyId]
	LEFT JOIN @CostDetail AS costdetail2 ON costdetail2.Source = 'A' AND costdetail2.KeyId = [t2].[KeyId] AND cec2.Country = costdetail2.Country
	LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup2 ON annsetup2.CEAnnuityId = costdetail2.CECountryId
	LEFT JOIN tblCurrencyType AS annct2 ON annsetup2.CurrencyType = annct2.CurrencyType
	) AS annct ON t.KeyId = annct.KeyId AND cec.EntityId = annct.EntityId

	LEFT JOIN (Select distinct cec3.KeyId, cec3.EntityId, ctryct3.CurrencyType, ctryct3.ExchangeRate FROM @t [t3] 
	INNER JOIN [tblPatCostEstimatorCountry] cec3 WITH (NOLOCK) ON [t3].[KeyId] = [cec3].[KeyId]
	LEFT JOIN @CostDetail AS costdetail3 ON costdetail3.Source = 'C' AND cec3.CECountryId = costdetail3.CECountryId
	LEFT JOIN [tblPatCECountrySetup] AS ctrysetup3 ON ctrysetup3.CECountryId = costdetail3.CECountryId
	LEFT JOIN tblCurrencyType AS ctryct3 ON ctrysetup3.CurrencyType = ctryct3.CurrencyType
	) AS ctryct ON t.KeyId = ctryct.KeyId AND cec.EntityId = ctryct.EntityId
	WHERE (@ElementOutput<>1 OR @ReportFormat=1)
	) AS Countries

	FULL OUTER JOIN

	-- 3 Annuity Details
	(SELECT [cec].[EntityId] AS CEA_EntityId, [cec].[CECountryId] AS [CEA_CECountryId]
		, [cec].[KeyId] AS [CEA_KeyId]
		, anncost.CostType AS CEA_CostType
		--, RowNumber AS CEA_RowNumber
		, anncost.Y1 AS CEA_Y1, anncost.Y2 AS CEA_Y2, anncost.Y3 AS CEA_Y3, anncost.Y4 AS CEA_Y4, anncost.Y5 AS CEA_Y5
		, anncost.Y6 AS CEA_Y6, anncost.Y7 AS CEA_Y7, anncost.Y8 AS CEA_Y8, anncost.Y9 AS CEA_Y9, anncost.Y10 AS CEA_Y10
		, anncost.Y11 AS CEA_Y11, anncost.Y12 AS CEA_Y12, anncost.Y13 AS CEA_Y13, anncost.Y14 AS CEA_Y14, anncost.Y15 AS CEA_Y15
		, anncost.Y16 AS CEA_Y16, anncost.Y17 AS CEA_Y17, anncost.Y18 AS CEA_Y18, anncost.Y19 AS CEA_Y19, anncost.Y20 AS CEA_Y20
		, ROW_NUMBER() OVER(PARTITION BY [t].[KeyId], [cec].[CECountryId] ORDER BY [cec].[Country]
							  , costdetail.CostId) AS CEA_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblPatCostEstimatorCountry] cec WITH (NOLOCK) ON [t].[KeyId] = [cec].[KeyId]
	LEFT JOIN [tblPatCountry] c WITH (NOLOCK) ON [cec].[Country] = [c].[Country]
	INNER JOIN @CostDetail AS costdetail ON costdetail.KeyId = [t].[KeyId] AND cec.Country = costdetail.Country AND costdetail.Source='A'
	LEFT JOIN [tblPatCEAnnuitySetup] AS annsetup ON annsetup.CEAnnuityId = costdetail.CECountryId
	LEFT JOIN [tblPatCEAnnuityCost] AS anncost ON annsetup.CEAnnuityId = anncost.CEAnnuityId and anncost.CostId = costdetail.CostId
	--CROSS APPLY (SELECT  1 AS RowNumber
	--UNION SELECT 2 AS RowNumber) AS rowHelper
	
	where @LayoutFormat = 1
		) AS Annuities
	ON 1=0
		
	) AS SubTable
	ON MainTable.CE_KeyId = SubTable.DATA_KeyId
	) AS DataTable

GO

/****** Object:  StoredProcedure [dbo].[procWebTmkCostEstimatorGetAllCost]    Script Date: 5/29/2024 4:06:27 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



ALTER     PROCEDURE [dbo].[procWebTmkCostEstimatorGetAllCost]
       (      
              @KeyId int = 0
              )
AS
BEGIN

Set NoCount ON

Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

SELECT * INTO #tempCE
FROM [fnTmkGetCostEstimatorCostDetail]() AS main
WHERE KeyId = @KeyId

SELECT tmp.KeyId, tmp.Country, CAST(ISNULL(tmp.Answer, 1) AS int) AS Classes INTO #classCE 
FROM #tempCE AS tmp
INNER JOIN tblTmkCountry AS ctry ON tmp.Country = ctry.Country
WHERE [Description] = 'How many classes?' AND (ctry.SingleClassApplication <> 1 OR ctry.SingleClassApplication IS NULL)

SELECT tmp.KeyId, tmp.Country, CountryName, '' AS CaseType, tmp.EstimatedCost * ISNULL(cl.Classes, 1) AS EstimatedCost
FROM (SELECT main.KeyId, main.Country, main.CountryName, CEILING(SUM(main.Cost)) AS EstimatedCost 
		FROM #tempCE AS main
		WHERE main.KeyId = @KeyId
		GROUP BY main.KeyId, main.Country, main.CountryName) tmp
LEFT JOIN #classCE cl ON tmp.Country = cl.Country and cl.KeyId = tmp.KeyId

END
GO


--20240603
IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'ExRateUpdatedBy'
          AND Object_ID = Object_ID(N'dbo.tblCurrencyType'))
BEGIN    
	EXEC('
UPDATE tblCurrencyType SET ExchangeRate = 0.2722, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AED'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01411, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AFN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01076, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ALL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002574, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5495, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ANG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001148, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AOA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001114, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ARS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6666, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AUD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5435, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AWG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5865, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4902, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.008478, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BDT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5548, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.6521, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BHD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003462, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BIF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.741, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1429, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BOB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1901, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BRL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01202, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BTN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.073, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BWP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.305, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BYN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4918, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7339, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1101, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CHF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 40.979, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001094, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.138, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CNY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002591, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''COP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001916, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CRC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CUP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0098, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CVE'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04393, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CZK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005601, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DJF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1455, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DKK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01683, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0074, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ECS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06934, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02119, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EGP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01727, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ETB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.0851, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4389, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FJD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2735, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FKP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2736, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.355, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GEL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0671, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GHS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2735, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GIP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0146, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000115, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GNF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1286, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GTQ'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.004751, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1279, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0404, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HNL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1419, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HRK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0075, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HTG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002769, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HUF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00006159, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IDR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2727, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ILS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01203, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''INR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000763, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IQD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IRR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00725, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ISK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00642, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.4085, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JOD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.006382, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JPY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.007634, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0114, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KGS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000243, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KHR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002195, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KMF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1646, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KPW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0007264, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KRW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 3.2601, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1976, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002234, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KZT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000464, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LAK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000011, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003311, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05364, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LSL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.206, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1003, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0567, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MDL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MGA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0176, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00047, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MMK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002916, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MNT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.124, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02543, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MRU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0215, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06452, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MVR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00057, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MWK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05715, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MXN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2123, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MYR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01565, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05366, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000674, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NIO'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09526, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NOK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00752, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NPR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6163, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.5971, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''OMR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PAB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2672, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PEN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2533, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PGK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00358, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2533, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PLN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0001326, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PYG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2743, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''QAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2179, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RON'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00927, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0112, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RUB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000765, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RWF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2666, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1158, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.07252, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SCR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SDG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0953, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.741, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SGD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2734, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000437, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SLL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001739, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SOS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03063, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04341, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''STN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1142, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SVC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00008, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SYP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05366, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SZL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0272, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''THB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.093, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TJS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2853, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TMT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.32, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4159, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0311, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TRY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1465, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TTD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03084, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003839, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02451, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UAH'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002615, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UGX'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02576, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UYU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00007923, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02737, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000393, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00814, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VUV'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3591, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''WST'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001599, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XAF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3676, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XCD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001645, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XOF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00904, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XPF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003992, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''YER'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05367, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0384, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZMW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
')
END
GO

/****** Object:  StoredProcedure [dbo].[procPrdProductImport]    Script Date: 6/3/2024 9:09:37 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER         PROCEDURE [dbo].[procPrdProductImport] (
        @Action int=0,
		@ImportId int=0,
		@Options varchar(4000)=null,
		@CreatedBy varchar(20)=null,
		@List as TVP_PrdProductImport readonly
) 
As 

If @Action=0
Begin
   Declare @Structure as TVP_PrdProductImport 
   Select * From @Structure
End

Else If @Action=1
Begin
   Declare @IgnoreDupes bit  
   Declare @UpdateProducts bit
   Declare @UpdateSales bit
   Declare @ImportDate datetime
   Declare @tmpError table (ImportId int, ErrorType int, Error varchar(max), RowNo int)
   Declare @RowCount int  
   Declare @RowUpdated int = 0
   Declare @SaleCount int
   Declare @SaleUpdated int = 0

   Update tblPrdProductImportHistory Set Status='Processing',Options=@Options Where ImportId=@ImportId

   Begin Try

	   Set @ImportDate=getdate()
	   Set @IgnoreDupes=case when JSON_VALUE(@Options,'$.IgnoreDupes') = 'true' then 1 else 0 end	  
	   Set @UpdateProducts=case when JSON_VALUE(@Options,'$.UpdateProducts') = 'true' then 1 else 0 end	  
	   Set @UpdateSales=case when JSON_VALUE(@Options,'$.UpdateSales') = 'true' then 1 else 0 end	  

	   --Select *, Row_Number() Over (Order by (Select 1)) as RowNo, IsNull(ProductName,'') as ProductName_  Into #tmpPrdProductImportList  from @List 
	   Select *, cpi_rowno as RowNo, IsNull(ProductName,'') as ProductName_  Into #tmpPrdProductImportList  from @List 
   
	   /* Validation  */	   
	   --1. Check for required fields: ProductCode
	   Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
	   Select @ImportId,2, 'Product Code is empty',RowNo+1 From #tmpPrdProductImportList
			Where (ProductCode is null or ProductCode = '')			   


	   --let the user fix the above errors first
	   If Exists(Select 1 From @tmpError)
	   Begin
			 Insert Into tblPrdProductImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,isnull([RowNo],0) From @tmpError
			 RaisError('Required Entry',12,1)
			 Return
	   End

	   -- log duplicate entries from import list
	   Select ProductCode, Count(*) as DupeCount Into #tmpPrdProductImportDupes From #tmpPrdProductImportList 
			 Group By ProductCode Having Count(*) > 1 

	   Select tmp.ProductCode, list.RowNo Into #dupes 
		From #tmpPrdProductImportDupes tmp 
		Inner Join #tmpPrdProductImportList list On tmp.ProductCode=list.ProductCode 

		-- if user choose not to ignore dupes in import list
	   If (@IgnoreDupes=0 AND @UpdateProducts=0 AND @UpdateSales=0) 
	   Begin	  
		  If Exists(Select 1 From #tmpPrdProductImportDupes) 
		  Begin
			--Dupes from import list
			Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			Select @ImportId,4, FormatMessage('Duplicate entry: %s',ProductCode),dupes.RowNo+1 
			From  (Select ProductCode,RowNo 
						From #dupes dupe 
						Where Not Exists(Select 1 From
											(Select ProductCode,Min(RowNo) As MinRowNo 
												From #dupes group by ProductCode) noDupe
										Where dupe.ProductCode=noDupe.ProductCode 
											and dupe.RowNo=noDupe.MinRowNo
										)
				) dupes
		  End

		  --Records from import list match with existing record (dupes in database)
		  Insert Into @tmpError(ImportId,ErrorType,Error,RowNo)
			  Select @ImportId,4, FormatMessage('Existing entry: %s',ProductCode),RowNo+1 
				From #tmpPrdProductImportList list
				Where Exists(Select 1 From (Select prd.ProductCode
											From tblPrdProduct prd) existing 
								Where existing.ProductCode=list.ProductCode 								
							)
					 
		  --Log errors
		  If Exists(Select 1 From @tmpError)
		  Begin 
			 Insert Into tblPrdProductImportErrorLog(ImportId,ErrorType,Error,[Row])
			 Select ImportId,ErrorType,Error,[RowNo] From @tmpError
			 RaisError('Duplicate Entry',12,1)
			 Return
		  End
		  
	   End

   
	   Begin Tran

	   -- auto add product-aux tables  
		Insert Into tblPrdProductGroup(ProductGroup,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct ProductGroup, 'Added from Product import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPrdProductImportList 
				Where ProductGroup is not null and ProductGroup <> '' 
				And Not Exists(Select 1 From tblPrdProductGroup Where tblPrdProductGroup.ProductGroup=#tmpPrdProductImportList.ProductGroup)

		Insert Into tblPrdProductCategory(ProductCategory,[Description],CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct ProductCategory, 'Added from Product import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPrdProductImportList 
				Where ProductCategory is not null and ProductCategory <> '' 
				And Not Exists(Select 1 From tblPrdProductCategory Where tblPrdProductCategory.ProductCategory=#tmpPrdProductImportList.ProductCategory)

		Insert Into tblPrdBrand(Brand,BrandType,[Remarks],CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select Distinct Brand,'Product','Added from Product import', @CreatedBy, @CreatedBy, @ImportDate, @ImportDate 
			From #tmpPrdProductImportList 
				Where Brand is not null and Brand <> '' 
				And Not Exists(Select 1 From tblPrdBrand Where tblPrdBrand.Brand=#tmpPrdProductImportList.Brand)	
		
	   
	   --Update tblPrdProduct where ProductCode matches with existing ones
	   If (@UpdateProducts=1)
	   Begin
			Update tblPrdProduct
			Set ProductName = product.ProductName,
			[Description] = product.[Description],
			Active = product.Active,
			ProductGroup = product.ProductGroup,
			ProductCategory = product.ProductCategory,
			Brand = product.Brand,
			Supplier = product.Supplier,
			Manufacturer = product.Manufacturer,
			Country = ctry.Country,
			CountryName = ctry.CountryName,
			UpdatedBy = @CreatedBy,
			LastUpdate = @ImportDate
			From (Select *,Row_Number() Over (Partition By ProductCode Order By RowNo) as RowNum 
						From #tmpPrdProductImportList) product				
				Left Join tblPatCountry ctry ON ctry.Country = product.Country OR ctry.CountryName = product.Country
				Where product.RowNum = 1 And tblPrdProduct.ProductCode=product.ProductCode;

			Set @RowUpdated = @@ROWCOUNT
	   End

	   --Append to tblPrdProduct where ProductCode doesn't exist
	   Insert Into tblPrdProduct
	       (ProductCode,ProductName,[Description],Active, ProductGroup, ProductCategory, Brand, Supplier, Manufacturer, Country, CountryName,
			CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
			Select 
				product.ProductCode, Case When product.ProductName_ like '' Then product.ProductCode else product.ProductName_ end,
				product.[Description],ISNULL(product.Active,1),product.ProductGroup,product.ProductCategory,product.Brand,product.Supplier,product.Manufacturer, 
				ctry.Country, ctry.CountryName,			
				@CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (Select *,Row_Number() Over (Partition By ProductCode Order By RowNo) as RowNum 
						From #tmpPrdProductImportList) product				
				Left Join tblPatCountry ctry ON ctry.Country = product.Country OR ctry.CountryName = product.Country
				Where product.RowNum = 1 And Not Exists(Select 1 From tblPrdProduct Where ProductCode=product.ProductCode);

       Set @RowCount=@@RowCount   

	   --Update tblPrdSale where Sale records match with existing ones based on key: ProductId, Year, and Country
	   If (@UpdateSales=1)
	   Begin
			Update tblPrdSale
			Set Q1 = product.Q1Total,
			Q2 = product.Q2Total,
			Q3 = product.Q3Total,
			Q4 = product.Q4Total,
			CurrencyType = ISNULL(product.CurrencyType, 'USD'),
			RecentUpdatedByImport = 1,
			CurrencyTypeBeforeImport = tblPrdSale.CurrencyType
			From (SELECT ProductCode, [Year], SaleCountry, CurrencyType, SUM(Q1) AS Q1Total, SUM(Q2) AS Q2Total, SUM(Q3) AS Q3Total, SUM(Q4) AS Q4Total
						FROM #tmpPrdProductImportList
						GROUP BY ProductCode, [Year], SaleCountry, CurrencyType) product	
				Inner Join tblPrdProduct prd ON product.ProductCode = prd.ProductCode
				Left Join tblPatCountry ctry ON ctry.Country = product.SaleCountry OR ctry.CountryName = product.SaleCountry
				WHERE tblPrdSale.ProductId = prd.ProductId AND tblPrdSale.Yr = product.[Year] AND ISNULL(tblPrdSale.Country,'') = ISNULL(ctry.Country,'');

			Set @SaleUpdated = @@ROWCOUNT
	   End

	   --Append to tblPrdSale for new records only based on key: ProductId, Year, and Country
	   Insert Into tblPrdSale
			(ProductId, CurrencyType, Yr, Country, Q1, Q2, Q3, Q4, RecentAddedByImport, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Select 
				prd.ProductId, ISNULL(product.CurrencyType, 'USD'), product.[Year], ctry.Country, ISNULL(product.Q1Total,0), ISNULL(product.Q2Total,0), ISNULL(product.Q3Total,0), ISNULL(product.Q4Total,0), 1, @CreatedBy,@CreatedBy,@ImportDate,@ImportDate 
				From (SELECT ProductCode, [Year], SaleCountry, CurrencyType, SUM(Q1) AS Q1Total, SUM(Q2) AS Q2Total, SUM(Q3) AS Q3Total, SUM(Q4) AS Q4Total
						FROM #tmpPrdProductImportList
						GROUP BY ProductCode, [Year], SaleCountry, CurrencyType) product	
				Inner Join tblPrdProduct prd ON product.ProductCode = prd.ProductCode
				Left Join tblPatCountry ctry ON ctry.Country = product.SaleCountry OR ctry.CountryName = product.SaleCountry
				WHERE Not Exists(Select 1 From tblPrdSale WHERE ProductId = prd.ProductId AND Yr = product.[Year] AND ISNULL(Country, '') = ISNULL(ctry.Country,''))
				And ISNULL(product.[Year],0) > 0 AND (ISNULL(product.[Q1Total],0) > 0 OR ISNULL(product.[Q2Total],0) > 0 OR ISNULL(product.[Q3Total],0) > 0 OR ISNULL(product.[Q4Total],0) > 0);

		Set @SaleCount = @@ROWCOUNT
		
		Update tblPrdProductImportHistory Set NoOfRecordsImported=@RowCount, NoOfRecordsUpdated=@RowUpdated, NoOfSalesImported=@SaleCount, NoOfSalesUpdated=@SaleUpdated,Status='Imported',Error='' Where ImportId=@ImportId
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

		Update tblPrdProductImportHistory Set Status='Import Failed',Error=@msg Where ImportId=@ImportId
		RaisError (@msg,12,1)
  End Catch




End

GO
/* ty 20240524 */



/* jay 06/05/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-06-05'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 06/05/2024 end */