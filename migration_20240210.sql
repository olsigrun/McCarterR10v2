/*ronald 02092024*/
IF TYPE_ID(N'TVP_SharePointToDocCopySync') IS null
begin
CREATE TYPE [dbo].[TVP_SharePointToDocCopySync] AS TABLE(
	[DocLibrary] [varchar](255) NULL,
	[Screen] [varchar](255) NULL,
	[DataKey] [varchar](20) NULL,
	[ParentId] [int] NULL,
	[RecordId] [int] NULL,
	[ScreenCode] [varchar](20) NULL,
	[SourceDriveItemId] [varchar](255) NULL,
	[NewDriveItemId] [varchar](255) NULL,
	[NewFileName] [varchar](255) NULL
)
end
go
create or ALTER   PROCEDURE [dbo].[procSharePointToDocCopy] (
		@Author nvarchar(255)=null,
		@List as TVP_SharePointToDocCopySync readonly 
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)
  Declare @DateStamp datetime2(7)

  Select Top 1 @DocLibrary=DocLibrary From @List
  Select * Into #tmpSharePointToDocCopy From @List
  Set @DateStamp=getdate()

 If @DocLibrary='Patent'
 Begin
	    Set @SystemType = 'P'
		Update lg Set lg.ScreenCode='Inv',lg.DataKey='InvId' From #tmpSharePointToDocCopy lg Where lg.Screen='Invention'
		Update lg Set lg.ScreenCode='CA',lg.DataKey='AppId' From #tmpSharePointToDocCopy lg Where lg.Screen='Application'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From #tmpSharePointToDocCopy lg Where lg.Screen='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From #tmpSharePointToDocCopy lg Where lg.Screen='Cost'
		Update lg Set lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From #tmpSharePointToDocCopy lg Where lg.Screen='Invention Action'
		Update lg Set lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From #tmpSharePointToDocCopy lg Where lg.Screen='Invention Cost'
 End

 Else If @DocLibrary='Trademark'
 Begin
	    Set @SystemType = 'T'
		Update lg Set lg.ScreenCode='Tmk',lg.DataKey='TmkId' From #tmpSharePointToDocCopy lg Where lg.Screen='Trademark'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From #tmpSharePointToDocCopy lg Where lg.Screen='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From #tmpSharePointToDocCopy lg Where lg.Screen='Cost'
 End

Else If @DocLibrary='General Matter'
Begin
	    Set @SystemType = 'G'
		Update lg Set lg.ScreenCode='GM',lg.DataKey='MatId' From #tmpSharePointToDocCopy lg Where lg.Screen='General Matter'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From #tmpSharePointToDocCopy lg Where lg.Screen='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From #tmpSharePointToDocCopy lg Where lg.Screen='Cost'
End

Else If @DocLibrary='DMS'
Begin
	Set @SystemType = 'D'
	Update lg Set lg.ScreenCode='DMS',lg.DataKey='DMSId' From #tmpSharePointToDocCopy lg Where lg.Screen='DMS'
End

Else If @DocLibrary='Patent Clearance'
Begin
	Set @SystemType = 'E'
	Update lg Set lg.ScreenCode='Pac',lg.DataKey='PacId' From #tmpSharePointToDocCopy lg Where lg.Screen='Patent Clearance'
End

Else If @DocLibrary='Trademark Request'
Begin
	Set @SystemType = 'C'
	Update lg Set lg.ScreenCode='Tmc',lg.DataKey='TmcId' From #tmpSharePointToDocCopy lg Where lg.Screen='Trademark Request'
End

	Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderID,IsPrivate,CreatedBy,UpdatedBy,DateCreated,LastUpdate,ScreenCode)           
	Select Distinct @Author,@SystemType,tmp.DataKey,tmp.RecordId,'Documents',0,0,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	getdate(),getdate(),tmp.ScreenCode From #tmpSharePointToDocCopy tmp
	Where not exists(Select 1 From tblDocFolder f Where f.SystemType=@SystemType and f.DataKey=tmp.DataKey and f.DataKeyValue=tmp.RecordId and f.FolderName='Documents')

	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
	Select tmp.NewDriveItemId,substring(tmp.NewFileName,charindex('.',tmp.NewFileName)+1,5),
	tmp.NewFileName,f.IsImage,0,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	@DateStamp,@DateStamp
	From tblDocFolder fd Inner Join #tmpSharePointToDocCopy tmp on fd.DataKey=tmp.DataKey and fd.DataKeyValue=tmp.ParentId
	Inner Join tblDocDocument d on d.FolderId=fd.FolderId
	Inner Join tblDocFile f on f.FileId=d.FileId and tmp.SourceDriveItemId=f.DriveItemId
	Where fd.SystemType=@SystemType and not 
	exists(Select 1 From tblDocFile f Where f.DriveItemId=tmp.NewDriveItemId and f.UserFileName=tmp.NewFileName)
 
	Insert Into tblDocDocument(Author,DocName,FolderId,FileId,Remarks,IsPrivate,IsDefault,IsPrintOnReport,
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],DocTypeId)           
	Select Distinct @Author,tmp.NewFileName,fd.FolderId, f.FileId,dSrc.Remarks,dSrc.IsPrivate, dSrc.IsDefault,dSrc.IsPrintOnReport,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	getdate(),getdate(),
	dSrc.Tags,dSrc.IsVerified,dSrc.IncludeInWorkflow,dSrc.IsActRequired,dSrc.[Source],dSrc.DocTypeId
	From tblDocFolder fd Inner Join #tmpSharePointToDocCopy tmp on fd.DataKey=tmp.DataKey and fd.DataKeyValue=tmp.RecordId
	Inner Join 
	(Select ds.*,fds.DataKey,fds.DataKeyValue From tblDocDocument ds Inner Join tblDocFolder fds on ds.FolderId=fds.FolderId Inner Join #tmpSharePointToDocCopy tmps on fds.DataKey=tmps.DataKey 
		and fds.DataKeyValue=tmps.ParentId) dsrc on dsrc.DataKey=tmp.DataKey and dsrc.DataKeyValue=tmp.ParentId
	Inner Join tblDocFile f on f.DriveItemId=tmp.NewDriveItemId 
	Where fd.SystemType=@SystemType and f.UserFileName=tmp.NewFileName
	


End
go
/*ronald 02092024 end*/



/* jay 02/10/2024 end */
DECLARE @ReleaseDate varchar(10) = '2024-02-10'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 02/10/2024 end */