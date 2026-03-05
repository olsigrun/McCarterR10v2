/* ronald 20240325*/
if not exists(select 1 from tblQERoleSource where roletype='MA')
begin
	INSERT INTO [dbo].[tblQERoleSource]
			   ([SystemType]
			   ,[RoleType]
			   ,[RoleName]
			   ,[SourceSQL]
			   ,[Description]
			   ,[OrderOfEntry]
			   ,[CreatedBy]
			   ,[UpdatedBy]
			   ,[DateCreated]
			   ,[LastUpdate])
	values('','NA','NewAtty','custom','New Attorney',0,'CPI','CPI',getdate(),getdate())

	INSERT INTO [dbo].[tblQERoleSource]
			   ([SystemType]
			   ,[RoleType]
			   ,[RoleName]
			   ,[SourceSQL]
			   ,[Description]
			   ,[OrderOfEntry]
			   ,[CreatedBy]
			   ,[UpdatedBy]
			   ,[DateCreated]
			   ,[LastUpdate])
	values('','MA','ModifiedAtty','custom','Modified Attorney',0,'CPI','CPI',getdate(),getdate())

end
go

ALTER   view [dbo].[vwQE_Pat_InventionAttyModified]
AS
SELECT   ISNULL(invention.InvId, 0) AS InvId, invention.CaseNumber, invention.FamilyNumber, invention.InvTitle, tblAtty1.Attorney AS Attorney1, 
                      tblAtty1.AttorneyName AS AttorneyName1, tblAtty2.Attorney AS Attorney2, tblAtty2.AttorneyName AS AttorneyName2, tblAtty3.Attorney AS Attorney3, 
                      tblAtty3.AttorneyName AS AttorneyName3, tblAtty7.Attorney AS Attorney4, tblAtty7.AttorneyName AS AttorneyName4, tblAtty8.Attorney AS Attorney5, tblAtty8.AttorneyName AS AttorneyName5, 
					  owner.[Owner], owner.OwnerName, client.Client, client.ClientName, invention.ClientRef, invention.DisclosureStatus, 
                      invention.DisclosureDate, abstract.Abstract, invention.InvMatterNumber, invention.Remarks, 
                      invention.RespOffice, invention.CreatedBy, invention.DateCreated, 
					  tblAtty4.Attorney as OldAttorney1,tblAtty5.Attorney as OldAttorney2,tblAtty6.Attorney as OldAttorney3,
					  tblAtty9.Attorney as OldAttorney4,tblAtty10.Attorney as OldAttorney5,
					  tblAtty4.AttorneyName AS OldAttorneyName1, tblAtty5.AttorneyName AS OldAttorneyName2,tblAtty6.AttorneyName AS OldAttorneyName3,
					  tblAtty9.AttorneyName as OldAttorneyName4,tblAtty10.AttorneyName as OldAttorneyName5,
					  invLog.UpdatedBy,invLog.DateUpdated as LastUpdate,
					  tblAtty1.Email AS Attorney1Email, tblAtty2.Email AS Attorney2Email, tblAtty3.Email AS Attorney3Email, tblAtty7.Email AS Attorney4Email, tblAtty8.Email AS Attorney5Email, 
					  tblAtty4.Email as OldAttorney1Email,tblAtty5.Email as OldAttorney2Email,tblAtty6.Email as OldAttorney3Email,
					  tblAtty9.Email as OldAttorney4Email,tblAtty10.Email as OldAttorney5Email,
					  CONVERT(nvarchar(50), DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday

FROM     (Select l.UpdatedBy, l.DateUpdated, attyLog.InvId, attyLog.Attorney1ID as OldAttorney1ID, attyLog.Attorney2ID as OldAttorney2ID,
              attyLog.Attorney3ID as OldAttorney3ID,attyLog.Attorney4ID as OldAttorney4ID,attyLog.Attorney5ID as OldAttorney5ID from tblUpdateLog l Inner Join
			  (Select SystemType,DataKey,DataKeyValue,max(UpdateLogId) as MaxUpdateLogId From tblUpdateLog Where DataKey='InvId'
               Group By SystemType,DataKey,DataKeyValue) ulog on ulog.MaxUpdateLogId = l.UpdateLogId
			  cross apply openjson(l.record)
                  With(InvId int '$.InvId',
				  Attorney1ID int '$.Attorney1ID',
				  Attorney2ID int '$.Attorney2ID',
				  Attorney3ID int '$.Attorney3ID',
				  Attorney4ID int '$.Attorney4ID',
				  Attorney5ID int '$.Attorney5ID'
				  ) as attyLog
               Where l.DataKey='InvId' and l.SystemType='P') AS invLog INNER JOIN
           dbo.tblPatInvention AS invention WITH (NOLOCK) On invLog.InvId=invention.InvId LEFT JOIN 
		   dbo.tblAttorney AS tblAtty1 WITH (NOLOCK) ON invention.Attorney1ID = tblAtty1.AttorneyID LEFT JOIN
           dbo.tblAttorney AS tblAtty2 WITH (NOLOCK) ON invention.Attorney2ID = tblAtty2.AttorneyID LEFT JOIN
		   dbo.tblAttorney AS tblAtty3 WITH (NOLOCK) ON invention.Attorney3ID = tblAtty3.AttorneyID   LEFT JOIN

		   dbo.tblAttorney AS tblAtty4 WITH (NOLOCK) ON invLog.OldAttorney1ID = tblAtty4.AttorneyID LEFT JOIN
           dbo.tblAttorney AS tblAtty5 WITH (NOLOCK) ON invLog.OldAttorney2ID = tblAtty5.AttorneyID LEFT JOIN
		   dbo.tblAttorney AS tblAtty6 WITH (NOLOCK) ON invLog.OldAttorney3ID = tblAtty6.AttorneyID LEFT JOIN

		   dbo.tblAttorney AS tblAtty7 WITH (NOLOCK) ON invention.Attorney4ID = tblAtty7.AttorneyID   LEFT JOIN
		   dbo.tblAttorney AS tblAtty8 WITH (NOLOCK) ON invention.Attorney5ID = tblAtty8.AttorneyID   LEFT JOIN
		   dbo.tblAttorney AS tblAtty9 WITH (NOLOCK) ON invLog.OldAttorney4ID = tblAtty9.AttorneyID LEFT JOIN
		   dbo.tblAttorney AS tblAtty10 WITH (NOLOCK) ON invLog.OldAttorney5ID = tblAtty10.AttorneyID LEFT JOIN


           dbo.tblClient AS client WITH (NOLOCK) ON invention.ClientID = client.ClientID LEFT  JOIN
					  (Select oi.InvId, o.[Owner],o.OwnerName From tblOwner o
						Inner Join (Select * From 
						(Select InvId, OwnerId,row_number() over(partition by InvId order by OrderOfEntry) as rowno From tblPatOwnerInv) t Where rowno=1
					  ) oi on o.OwnerId=oi.OwnerId) as owner  ON invention.InvID = owner.InvId
					  left join
                      (select invid,[Language],abstract,row_number() over (partition by invid order by invid,[Language]) as rowno from tblpatabstract) abstract
                      on abstract.invid=invention.invid and abstract.rowno=1


GO

ALTER view [dbo].[vwQE_Tmk_TrademarkAttyModified]
AS
SELECT   ISNULL(tmk.TmkId, 0) AS TmkId, tmk.CaseNumber, tmk.Country, tmk.SubCase, tmk.TrademarkName, tblAtty1.Attorney AS Attorney1, 
                      tblAtty1.AttorneyName AS AttorneyName1, tblAtty2.Attorney AS Attorney2, tblAtty2.AttorneyName AS AttorneyName2, tblAtty3.Attorney AS Attorney3, 
                      tblAtty3.AttorneyName AS AttorneyName3, tblAtty7.Attorney AS Attorney4, tblAtty7.AttorneyName AS AttorneyName4, tblAtty8.Attorney AS Attorney5, tblAtty8.AttorneyName AS AttorneyName5, 
					  client.Client, client.ClientName, tmk.ClientRef, tmk.TrademarkStatus, tmk.Remarks, 
                      tmk.RespOffice, tmk.CreatedBy, tmk.DateCreated, 
					  tblAtty4.Attorney as OldAttorney1,tblAtty5.Attorney as OldAttorney2,tblAtty6.Attorney as OldAttorney3,
					  tblAtty9.Attorney as OldAttorney4,tblAtty10.Attorney as OldAttorney5,
					  tblAtty4.AttorneyName AS OldAttorneyName1, tblAtty5.AttorneyName AS OldAttorneyName2,tblAtty6.AttorneyName AS OldAttorneyName3,
					  tblAtty9.AttorneyName as OldAttorneyName4,tblAtty10.AttorneyName as OldAttorneyName5,
					  tmkLog.UpdatedBy,tmkLog.DateUpdated as LastUpdate,
					  tblAtty1.Email AS Attorney1Email, tblAtty2.Email AS Attorney2Email, tblAtty3.Email AS Attorney3Email, tblAtty7.Email AS Attorney4Email, tblAtty8.Email AS Attorney5Email, 
					  tblAtty4.Email as OldAttorney1Email,tblAtty5.Email as OldAttorney2Email,tblAtty6.Email as OldAttorney3Email,
					  tblAtty9.Email as OldAttorney4Email,tblAtty10.Email as OldAttorney5Email,
					  CONVERT(nvarchar(50), DATENAME(m, GETDATE()) + ' ' + DATENAME(d, GETDATE()) + ', ' + DATENAME(yyyy, GETDATE())) AS DateToday

FROM     (Select l.UpdatedBy, l.DateUpdated, attyLog.TmkId, attyLog.Attorney1ID as OldAttorney1ID, attyLog.Attorney2ID as OldAttorney2ID,
              attyLog.Attorney3ID as OldAttorney3ID,attyLog.Attorney4ID as OldAttorney4ID,attyLog.Attorney5ID as OldAttorney5ID from tblUpdateLog l Inner Join
			  (Select SystemType,DataKey,DataKeyValue,max(UpdateLogId) as MaxUpdateLogId From tblUpdateLog Where DataKey='TmkId'
               Group By SystemType,DataKey,DataKeyValue) ulog on ulog.MaxUpdateLogId = l.UpdateLogId
			  cross apply openjson(l.record)
                  With(TmkId int '$.TmkId',
				  Attorney1ID int '$.Attorney1ID',
				  Attorney2ID int '$.Attorney2ID',
				  Attorney3ID int '$.Attorney3ID',
				  Attorney4ID int '$.Attorney4ID',
				  Attorney5ID int '$.Attorney5ID'
				  ) as attyLog
               Where l.DataKey='TmkId' and l.SystemType='T') AS tmkLog INNER JOIN
           dbo.tblTmkTrademark AS tmk WITH (NOLOCK) On tmkLog.TmkId=tmk.TmkId LEFT JOIN 
		   dbo.tblAttorney AS tblAtty1 WITH (NOLOCK) ON tmk.Attorney1ID = tblAtty1.AttorneyID LEFT JOIN
           dbo.tblAttorney AS tblAtty2 WITH (NOLOCK) ON tmk.Attorney2ID = tblAtty2.AttorneyID LEFT JOIN
		   dbo.tblAttorney AS tblAtty3 WITH (NOLOCK) ON tmk.Attorney3ID = tblAtty3.AttorneyID   LEFT JOIN

		   dbo.tblAttorney AS tblAtty4 WITH (NOLOCK) ON tmkLog.OldAttorney1ID = tblAtty4.AttorneyID LEFT JOIN
           dbo.tblAttorney AS tblAtty5 WITH (NOLOCK) ON tmkLog.OldAttorney2ID = tblAtty5.AttorneyID LEFT JOIN
		   dbo.tblAttorney AS tblAtty6 WITH (NOLOCK) ON tmkLog.OldAttorney3ID = tblAtty6.AttorneyID LEFT JOIN

		   dbo.tblAttorney AS tblAtty7 WITH (NOLOCK) ON tmk.Attorney4ID = tblAtty7.AttorneyID   LEFT JOIN
		   dbo.tblAttorney AS tblAtty8 WITH (NOLOCK) ON tmk.Attorney5ID = tblAtty8.AttorneyID   LEFT JOIN
		   dbo.tblAttorney AS tblAtty9 WITH (NOLOCK) ON tmkLog.OldAttorney4ID = tblAtty9.AttorneyID LEFT JOIN
		   dbo.tblAttorney AS tblAtty10 WITH (NOLOCK) ON tmkLog.OldAttorney5ID = tblAtty10.AttorneyID LEFT JOIN
           dbo.tblClient AS client WITH (NOLOCK) ON tmk.ClientID = client.ClientID

GO

/* ronald 20240325 end */

/* yi 20240326 */
UPDATE tblDOCXMain SET DOCXCatId = (SELECT DOCXCatId FROM tblDOCXCategory WHERE DOCXCatDesc = 'Information Disclosure Statement') WHERE DOCXName = 'IDS Form'
GO

DELETE FROM tblDOCXMain
WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER  37 CFR 1.138' OR TemplateFile = 'EXPRESS ABANDONMENT UNDER 37 CFR 1.docx'
GO

INSERT INTO tblDOCXMain (DOCXName, ScreenId, DOCXCatId, TemplateFile, IsCPiTemplate, HasImage, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
VALUES ('EXPRESS ABANDONMENT UNDER 37 CFR 1', 78, (SELECT DOCXCatId FROM tblDOCXCategory WHERE DOCXCatDesc = 'Post Grant'), 'EXPRESS ABANDONMENT UNDER 37 CFR 1.docx', 0, 0, 'yxia', 'yxia', GETDATE(), GETDATE())
GO

IF EXISTS (SELECT 1 FROM tblDOCXMain WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER 37 CFR 1')
BEGIN
	INSERT INTO tblDOCXRecSource (DOCXId, DataSourceId, ParentRecSourceId, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ((SELECT TOP 1 DOCXId FROM tblDOCXMain WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER 37 CFR 1'), (SELECT DataSourceId FROM tblDOCXDataSource WHERE DataSourceDescMain = 'Country Application'), 0, 'yxia', 'yxia', GETDATE(), GETDATE()) 


	DECLARE @parentId int = IDENT_CURRENT('tblDOCXRecSource');

	INSERT INTO tblDOCXRecSource (DOCXId, DataSourceId, ParentRecSourceId, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ((SELECT TOP 1 DOCXId FROM tblDOCXMain WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER 37 CFR 1'), (SELECT DataSourceId FROM tblDOCXDataSource WHERE DataSourceDescMain = 'IDS US Patent'), @parentId, 'yxia', 'yxia', GETDATE(), GETDATE()) 

	INSERT INTO tblDOCXRecSource (DOCXId, DataSourceId, ParentRecSourceId, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ((SELECT TOP 1 DOCXId FROM tblDOCXMain WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER 37 CFR 1'), (SELECT DataSourceId FROM tblDOCXDataSource WHERE DataSourceDescMain = 'IDS US Publication'), @parentId, 'yxia', 'yxia', GETDATE(), GETDATE()) 

	INSERT INTO tblDOCXRecSource (DOCXId, DataSourceId, ParentRecSourceId, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ((SELECT TOP 1 DOCXId FROM tblDOCXMain WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER 37 CFR 1'), (SELECT DataSourceId FROM tblDOCXDataSource WHERE DataSourceDescMain = 'IDS Foreign Patent'), @parentId, 'yxia', 'yxia', GETDATE(), GETDATE()) 

	INSERT INTO tblDOCXRecSource (DOCXId, DataSourceId, ParentRecSourceId, CreatedBy, UpdatedBy, DateCreated, LastUpdate)
	VALUES ((SELECT TOP 1 DOCXId FROM tblDOCXMain WHERE DOCXName = 'EXPRESS ABANDONMENT UNDER 37 CFR 1'), (SELECT DataSourceId FROM tblDOCXDataSource WHERE DataSourceDescMain = 'IDS Non-Patent Literature'), @parentId, 'yxia', 'yxia', GETDATE(), GETDATE()) 
END
GO

DELETE  FROM tblDOCXUSPTOHeaderKeyword
DBCC CHECKIDENT ('tblDOCXUSPTOHeaderKeyword', RESEED, 0);
DELETE  FROM tblDOCXUSPTOHeader
DBCC CHECKIDENT ('tblDOCXUSPTOHeader', RESEED, 0);

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Spec Section', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'INVENTION TITLE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'INVENTION SPECIFICATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'INVENTION DESCRIPTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'TITLE OF (THE) INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DESCRIPTION OF (THE) INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SPECIFICATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT TO THE SPECIFICATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUBSTITUTE SPECIFICATION', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Claims Section', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'Claim', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'Claims', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'Patent Claims', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'What is claimed', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'What is claimed is', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'Claimed are', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'I claim', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'We (hereby) claim', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'We Claim', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'In the claims', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'The claims(here) defining the invention are', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'Claimor Claims', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'What is put forth is', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Abstract Section', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ABSTRACT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ABSTRACT OF (THE) INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'INVENTION ABSTRACT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DISCLOSURE ABSTRACT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ABSTRACT OF (THE) DISCLOSURE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT TO THE ABSTRACT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), ' SUBSTITUTE ABSTRACT', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Spec Subsection', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REFERENCE TO RELATED APPLICATIONS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RELATED APPLICATIONS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'CROSS[-]REFERENCES', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REFERENCE TO RELATED PATENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'STATEMENT OF GOVERNMENT INTEREST', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RIGHTS TO INVENTION UNDER FEDERAL RESEARCH', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FEDERALLY SPONSORED RESEARCH AND DEVELOPMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'GOVERNMENT INTEREST', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'GOVERNMENT RIGHTS IN THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FEDERAL FUNDS STATEMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'STATEMENT AS TO RIGHTS TO INVENTIONS MADE UNDER FEDERALLY SPONSORED RESEARCH AND DEVELOPMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ORIGIN OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FEDERALLY SPONSORED RIGHTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'STATEMENT OF FEDERALLY SPONSORED RESEARCH', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ACKNOWLEDGMENT OF GOVERNMENT SUPPORT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BACKGROUND OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DESCRIPTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BACKGROUND OF (THE) INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BRIEF STATEMENT OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUMMARY OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'OBJECT OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'OBJECT AND SUMMARY OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FIELD AND BACKGROUND OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FIELD OF (THE) INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'TECHNICAL FIELD', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'TECHNICAL FIELD OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'PRIORART', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DESCRIPTION OF THE PRIOR ART', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BRIEF STATEMENT OF THE PRIOR ART', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BACKGROUND ART', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DESCRIPTION OF RELATED ART', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DESCRIPTION OF THE RELATED ART', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BRIEF DESCRIPTION OF DRAWINGS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BRIEF DESCRIPTION OF THE DRAWINGS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BRIEF DESCRIPTION OF FIGURES', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BRIEF DESCRIPTION OF THE FIGURES', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'JOINT RESEARCH AGREEMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'BEST MODE FOR CARRYING OUT THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DETAILED DESCRIPTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DESCRIPTION OF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DETAILED DESCRIPTIONOF THE INVENTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DETAILED DESCRIPTIONOF THE DRAWINGS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'CROSS[-]REFERENCETO RELATED APPLICATIONS', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Drawings/Figures', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DRAWING', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'DRAWINGS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FIGURE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'FIGURES', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'NEW SHEET', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLACEMENT SHEET', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Amendment(All types) – Main Heading *REQUIRED', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'IN THE UNITED STATES PATENT AND TRADEMARK OFFICE', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Preliminary Amendment', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'PRELIMINARY AMENDMENT', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Response to Election Restriction', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO RESTRICTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO ELECTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO RESTRICTION/ELECTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO ELECTION/RESTRICTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT TO RESTRICTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT TO ELECTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT TO RESTRICTION/ELECTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT TO ELECTION/RESTRICTION REQUIREMENT', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Amendment/Request After Non-Final Rejection', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER NON-FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER NON-FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER NON FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER NON FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER NONFINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER NONFINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO NON-FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO NON-FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO NON FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO NON FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO NONFINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO NONFINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Remarks/Arguments', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REMARKS/ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ARGUMENTS/REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REMARKS AND ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ARGUMENTS AND REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S ARGUMENTS AND/OR REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S REMARKS AND/OR ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S ARGUMENTS AND REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANTS REMARKS AND ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S ARGUMENTS OR REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'APPLICANT’S REMARKS OR ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REMARKS AND ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ARGUMENTS AND REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REMARKS OR ARGUMENTS', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'ARGUMENTS OR REMARKS', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Response after Final Action', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Amendment after Notice of Allowance (Rule 312)', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT UNDER 37 C.F.R 1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT UNDER 37 CFR 1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT UNDER 37 C.F.R §1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT UNDER 37 CFR §1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE UNDER 37 C.F.R 1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE UNDER 37 CFR 1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE UNDER 37 C.F.R §1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE UNDER 37 CFR §1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER ALLOWANCE UNDER 37 C.F.R 1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER ALLOWANCE UNDER 37 CFR 1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER ALLOWANCE UNDER 37 C.F.R §1.312', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER ALLOWANCE 37 CFR §1.312', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Supplemental Response or Supplemental Amendment', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE TO FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE TO FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE TO NON-FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE TO NON-FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE TO NONFINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE TO NONFINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO NON-FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO NON-FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO NONFINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO NONFINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO FINAL OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL AMENDMENT TO FINAL REJECTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'SUPPLEMENTAL RESPONSE OR SUPPLEMENTAL AMENDMENT', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Response after Ex Parte Quayle Action', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT IN RESPONSE TO QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT IN RESPONSE TO EX PARTE QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT IN RESPONSE TO EX PARTE QUAYLE OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT IN RESPONSE TO EX PARTE QUAYLE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER RESPONSE TO QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER RESPONSE TO EX PARTE QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER RESPONSE TO EX PARTE QUAYLE OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER RESPONSE TO EX PARTE QUAYLE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO EX PARTE QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO EX PARTE QUAYLE OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO EX PARTE QUAYLE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AND RESPONSE TO QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AND RESPONSE TO EX PARTE QUAYLE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AND RESPONSE TO EX PARTE QUAYLE OFFICE ACTION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AND RESPONSE TO EX PARTE QUAYLE', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Amendments/Responses', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION WITH RCE UNDER 37 C.F.R. §1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION WITH RCE UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION WITH REQUEST FOR', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL OFFICE ACTION WITH REQUEST FOR', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION WITH RCE UNDER 37 C.F.R. §1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION WITH RCE UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION WITH REQUEST FOR CONTINUED EXAMINATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION WITH REQUEST FOR CONTINUED EXAMINATIONUNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER FINAL REJECTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT WITH RCE UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT WITH REQUEST FOR CONTINUED EXAMINATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL OFFICE ACTION WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL OFFICE ACTION WITH RCE UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL OFFICE ACTION WITH RCE UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL REJECTION WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL REJECTION WITH RCE UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL REJECTION WITH RCE UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL REJECTION WITH REQUEST FOR CONTINUED', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL REJECTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER FINAL REJECTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION WITH RCE UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION WITH RCE UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO FINAL OFFICE ACTION WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE WITH RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE WITH RCE UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE WITH REQUEST FOR CONTINUED EXAMINATION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE WITH REQUEST FOR CONTINUED EXAMINATION UNDER 37 C.F.R. § 1.114', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT SUBMITTED WITH FILING OF CPA/RCE', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT ENTERED WITH FILING OF CPA/RCE', 'yxia', 'yxia', GETDATE(), GETDATE())

INSERT INTO tblDOCXUSPTOHeader (HeaderName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES ('Amendments/Reply after Decision by Board', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER DECISION BY BOARD', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER DECISION BY PTAB', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER DECISION BY BPAI', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER DECISION ON APPEAL', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER DECISION ON BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER DECISION ON PTAB DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BOARD', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON APPEAL', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON BPAI DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON RESPONSE TO DECISION BY BOARD', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON RESPONSE TO DECISION BY BPAI', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON RESPONSE TO DECISION ON APPEAL', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION REPLY AFTER DECISION BY BPAI DECISION ON RESPONSE TO DECISION ON BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER PTAB DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BPAI DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER DECISION ON APPEAL', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER DECISION BY PTAB', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER DECISION BY BPAI', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER DECISION ON APPEAL', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER PTAB DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'REPLY AFTER BPAI DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO DECISION BY BOARD', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO DECISION BY PTAB', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO DECISION BY BPAI', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO DECISION ON APPEAL', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO PTAB DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'RESPONSE TO BPAI DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())
INSERT INTO tblDOCXUSPTOHeaderKeyword (HId, KeywordName, CreatedBy, UpdatedBy, DateCreated, LastUpdate) VALUES(IDENT_CURRENT('tblDOCXUSPTOHeader'), 'AMENDMENT AFTER BOARD DECISION', 'yxia', 'yxia', GETDATE(), GETDATE())

GO


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_agent]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_agent f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_agent_RO]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_agent_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_client]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_client f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_client_RO]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_client_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_agent]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_agent f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_agent_RO]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_agent_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_client]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_client f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_client_RO]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_client_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_inventor]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_inventor f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_inventor_RO]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_inventor_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_owner]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_owner f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_detail_owner_RO]
AS
SELECT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, ca.AppTitle, ca.AppClientRef, agt.Agent, agt.AgentName, ca.AgentRef, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 
	'CN', ';') AS AppOwners, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') 
	AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, ca.AppNumber, ca.FilDate, dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT) 
	AS FilDate_Formatted, ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) 
	AS IssDate_Formatted, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, 
	dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) 
	AS ParentFilDate_Formatted, ca.ParentPatNumber, ca.ParentFilCountry, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, 
	dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.BillingNumber, ca.Storage, ca.TerminalDisclaimer, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.OldCaseNumber, 
	ca.RespOffice, ca.CREATEdBy, ca.DateCREATEd, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, ca.AppId AS [@ID]
FROM dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_owner_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	LEFT OUTER JOIN dbo.tblAgent AS agt WITH (NOLOCK) ON ca.AgentID = agt.AgentID
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_inventor]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_inventor f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_inventor_RO]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_inventor_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_owner]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_owner f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW  [dbo].[_DOCX_pat_CtryApp_owner_RO]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_owner_RO f ON ca.AppId = f.AppId
	
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_DOCX_pat_CtryApp_RO]
AS
SELECT TOP (100) PERCENT ca.InvId, ca.AppId, ca.CaseNumber, ca.Country, ctry.CountryName, ca.SubCase, ca.CaseType, caseType.Description AS CaseTypeDescription, ca.ApplicationStatus, ca.ApplicationStatusDate, 
	dbo.fnLet_FormatDateLang(ca.ApplicationStatusDate, DEFAULT, DEFAULT) AS ApplicationStatusDate_Formatted, AppNumber, ca.FilDate, ISNULL(dbo.fnLet_FormatDateLang(ca.FilDate, DEFAULT, DEFAULT), '') AS FilDate_Formatted, 
	ca.PubNumber, ca.PubDate, dbo.fnLet_FormatDateLang(ca.PubDate, DEFAULT, DEFAULT) AS PubDate_Formatted, ca.PatNumber, ca.IssDate, dbo.fnLet_FormatDateLang(ca.IssDate, DEFAULT, DEFAULT) AS IssDate_Formatted, 
	inv.InvTitle, ca.AppTitle, clt.Client, clt.ClientName, inv.ClientRef, ca.AppClientRef, ca.AgentRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 'CN', ';') AS InvOwners, dbo.fnLet_GetOwnersPat(ca.AppId, 'App', 0, 'CN', ';') 
	AS AppOwners, ca.Remarks, ca.ExpDate, dbo.fnLet_FormatDateLang(ca.ExpDate, DEFAULT, DEFAULT) AS ExpDate_Formatted, ca.OldCaseNumber, ca.RespOffice, atty1.Attorney AS Attorney1, 
	atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
	atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
	atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
	atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4,atty4.EMail AS AttorneyEmail4, 
	atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 1, '') AS Inventor01, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 2, '') AS Inventor02, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 3, '') AS Inventor03, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 4, '') AS Inventor04, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 5, '') AS Inventor05, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 6, '') AS Inventor06, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 7, '') AS Inventor07, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 8, '') AS Inventor08, 
	dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 9, '') AS Inventor09, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', 10, '') AS Inventor10, dbo.fnLet_GetInventors(ca.AppId, 'App', 'Proper', - 1, '') AS InventorAll, 
	ca.ConfirmationNumber, ca.PatentTermAdj, ca.TaxSchedule, ca.TaxStartDate, dbo.fnLet_FormatDateLang(ca.TaxStartDate, DEFAULT, DEFAULT) AS TaxStartDate_Formatted, ca.ParentAppNumber, ca.ParentFilDate, 
	dbo.fnLet_FormatDateLang(ca.ParentFilDate, DEFAULT, DEFAULT) AS ParentFilDate_Formatted, ca.ParentFilCountry, ca.ParentPatNumber, ca.ParentIssDate, dbo.fnLet_FormatDateLang(ca.ParentIssDate, DEFAULT, DEFAULT) 
	AS ParentIssDate_Formatted, ca.PCTNumber, ca.PCTDate, dbo.fnLet_FormatDateLang(ca.PCTDate, DEFAULT, DEFAULT) AS PCTDate_Formatted, ca.PatNationalNumber, ca.PatCertificateNumber, ca.Claim, ca.TerminalDisclaimer, 
	ca.BillingNumber, ca.Storage, r.GroupArtUnit, r.Examiner, r.AttorneyDocketNo, r.CustomerNo, ca.CreatedBy, ca.DateCreated, ca.UpdatedBy, ca.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, 
	ca.AppId AS [@ID], defImg.ImageTitle, defImg.ImageFile
FROM  dbo.tblPatCountryApplication AS ca WITH (NOLOCK)
	INNER JOIN dbo._filter_ctryapp_RO f On ca.AppId = f.AppId
	INNER JOIN dbo.tblPatCountry AS ctry WITH (NOLOCK) ON ca.Country = ctry.Country 
	INNER JOIN dbo.tblPatCaseType AS caseType WITH (NOLOCK) ON ca.CaseType = caseType.CaseType 
	INNER JOIN dbo.tblPatInvention AS inv WITH (NOLOCK) ON ca.InvId = inv.InvId 
	LEFT OUTER JOIN dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID 
	LEFT OUTER JOIN	dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID 
	LEFT OUTER JOIN	dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID 
	LEFT OUTER JOIN	dbo._DOCX_pat_default_image_ctryapp AS defImg WITH (NOLOCK) ON ca.AppId = defImg.ParentId
	LEFT OUTER JOIN dbo.tblPatIDSRelatedCasesInfo AS r WITH (NOLOCK) ON r.AppId = ca.AppId
WHERE ca.Country = 'US'
GO

DELETE FROM tblLetDataSource WHERE DataSourceMain = '_let_pat_CostTrackInv_ToAgent'
GO

/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent]
AS
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
                         atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 
						  recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
						  dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN						 
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_agent]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_agent]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
						 --dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
                         atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
                         recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_agent f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_agent_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_agent_RO]
As
SELECT       cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
						 --dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
                         atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_agent_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_client]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_client]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,

    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
                         atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_client f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_client_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_client_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                         cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
                         atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_client_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_owner]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_owner]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                          cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_owner f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_owner_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_owner_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
                         atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 
						 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_owner_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToAgent_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToAgent_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Agent, recipient.EntityName AS AgentName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
                         cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, 
                         tmk.TrademarkStatus, tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, 
                         atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, 
                         atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON tmk.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk AS recipient ON tmk.AgentID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_agent]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_agent]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_agent f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_agent_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_agent_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						  recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_agent_RO f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_client]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_client]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_client f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_client_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_client_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_client_RO f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_owner]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_owner]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_owner f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_owner_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_owner_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						  recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_owner_RO f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToClient_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToClient_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS Client, recipient.EntityName AS ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent, agt.AgentName, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_RO f On tmk.TmkId = f.TmkId Inner JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk AS recipient ON tmk.ClientID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_agent]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_agent]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_agent f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_agent_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_agent_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_agent_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_client]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_client]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_client f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_client_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_client_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_client_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_owner]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_owner]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
 ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted,
						  recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_owner f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_owner_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_owner_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_owner_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO
/****** Object:  View [dbo].[_let_tmk_CostTrack_ToOwner_RO]    Script Date: 3/27/2024 1:14:01 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER VIEW [dbo].[_let_tmk_CostTrack_ToOwner_RO]
As
SELECT        cost.CostTrackId,  cost.TmkId, recipient.EntityCode AS [Owner], recipient.EntityName AS OwnerName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, 
                         recipient.ContactName, cost.CaseNumber, cost.Country, ctry.CountryName, cost.SubCase, tmk.CaseType, caseType.Description AS CaseTypeDescription, tmk.TrademarkName, tmk.ClientRef, tmk.MarkType, markType.Description AS MarkTypeDescription, tmk.TrademarkStatus, 
                         tmk.TrademarkStatusDate, dbo.fnLet_FormatDateLang(tmk.TrademarkStatusDate, DEFAULT, DEFAULT) AS TrademarkStatusDate_Formatted, 
--						 dbo.fnLet_GetTmkClass(tmk.TmkId, ', ') AS Class, 
Class = (STUFF((SELECT '; ' + g.Class + ' ' + g.ClassType 
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 2, N'')),
ClassGoods = (STUFF((SELECT char(10) + g.Class + ' ' + g.ClassType + ': '  + c.Goods
  FROM dbo.tblTmkTrademarkClass AS c inner join dbo.tblTmkStandardGood g on c.ClassId=g.ClassId
   WHERE c.tmkid = tmk.tmkid
   ORDER BY g.Class, g.ClassType
   FOR XML PATH(N''), TYPE).value(N'.[1]', N'nvarchar(max)'), 1, 1, N'')),
                            cost.CostType, cost.InvoiceNumber, cost.InvoiceDate, dbo.fnLet_FormatDateLang(cost.InvoiceDate, DEFAULT, DEFAULT) AS InvoiceDate_Formatted, cost.PayDate, 
                         dbo.fnLet_FormatDateLang(cost.PayDate, DEFAULT, DEFAULT) AS PayDate_Formatted, InvoiceAmount, FORMAT(InvoiceAmount, 'N2') as InvoiceAmount_Formatted, cost.CurrencyType, 
                         cost.ExchangeRate,cost.NetCost,cost.EuroRate,cost.EuroCost,cost.Remarks,
    ag.Agent as CostAgent, ag.AgentName as CostAgentName, 	
						 atty1.Attorney AS Attorney1, 
                         atty1.AttorneyName AS AttorneyName1, atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, 
                         atty2.PhoneNumber AS AttorneyPhone2, atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEmail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, 
                         atty3.FaxNumber AS AttorneyFax3, atty3.EMail AS AttorneyEmail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, 
                         atty4.PhoneNumber AS AttorneyPhone4, atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEmail4, 
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, 
                         atty5.PhoneNumber AS AttorneyPhone5, atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEmail5,
						 agt.Agent AS Expr1, agt.AgentName AS Expr2, dbo.fnLet_GetOwnersTmk(tmk.TmkId, - 1, 'CN', '; ') AS TmkOwners, tmk.AllowanceDate, 
                         dbo.fnLet_FormatDateLang(tmk.AllowanceDate, DEFAULT, DEFAULT) AS AllowanceDate_Formatted, tmk.PriNumber, tmk.PriDate, dbo.fnLet_FormatDateLang(tmk.PriDate, DEFAULT, DEFAULT) AS PriDate_Formatted, 
                         tmk.PriCountry, tmk.AppNumber, tmk.FilDate, dbo.fnLet_FormatDateLang(tmk.FilDate, DEFAULT, DEFAULT) AS FilDate_Formatted, tmk.PubNumber, tmk.PubDate, dbo.fnLet_FormatDateLang(tmk.PubDate, DEFAULT, DEFAULT) 
                         AS PubDate_Formatted, tmk.RegNumber, tmk.RegDate, dbo.fnLet_FormatDateLang(tmk.RegDate, DEFAULT, DEFAULT) AS RegDate_Formatted, tmk.LastRenewalDate, dbo.fnLet_FormatDateLang(tmk.LastRenewalDate, DEFAULT, 
                         DEFAULT) AS LastRenewalDate_Formatted, tmk.NextRenewalDate, dbo.fnLet_FormatDateLang(tmk.NextRenewalDate, DEFAULT, DEFAULT) AS NextRenewalDate_Formatted, 
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, 
                         recipient.ContactAddress, recipient.ContactAddress1, recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, 
                         recipient.ContactCountry, recipient.ContactCountryName, recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, 
                         recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, cost.CostTrackId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
, s.ActiveSwitch
FROM            dbo.tblTmkTrademark AS tmk WITH (NoLock) INNER JOIN
						 dbo._filter_tmk_RO f On tmk.TmkId = f.TmkId INNER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON tmk.Country = ctry.Country INNER JOIN
                         dbo.tblTmkCaseType AS caseType WITH (NoLock) ON tmk.CaseType = caseType.CaseType INNER JOIN
                         dbo.tblTmkCostTracking AS cost WITH (NOLOCK) ON tmk.TmkId = cost.TmkId LEFT JOIN
                          dbo.tblAgent ag ON cost.AgentID = ag.AgentId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON tmk.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON tmk.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON tmk.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON tmk.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty5 WITH (NOLOCK) ON tmk.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAgent AS agt WITH (NOLOCK) ON tmk.AgentID = agt.AgentID LEFT OUTER JOIN
                         dbo.tblTmkMarkType AS markType WITH (NoLock) ON tmk.MarkType = markType.MarkType LEFT OUTER JOIN
                         dbo._let_tmk_default_image AS defImg ON tmk.TmkId = defImg.ParentId LEFT OUTER JOIN
                         dbo.tblTmkOwner AS owTmk WITH (NoLock) ON tmk.TmkId = owTmk.TmkID LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk AS recipient ON owTmk.OwnerID = recipient.EntityId
						 LEFT OUTER JOIN dbo.tblTmkTrademarkStatus s with (NOLOCK) on tmk.TrademarkStatus=s.TrademarkStatus
GO

/* yi 20240326 end */

/* ronald 20240327*/

CREATE or ALTER PROCEDURE [dbo].[procPatWorkflowIndicator]
(
	@ActIds as TVP_RecId readonly
)
AS
Begin
	Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,AttorneyID,CreatedBy,DateCreated,UpdatedBy,LastUpdate)
	Select t4.ActId,t1.ActionDue,DATEADD(DAY,t1.Dy,DATEADD(MONTH,t1.Mo,DATEADD(YEAR,t1.Yr,t4.DueDate))) as DueDate,
	t3.Indicator,t4.ResponsibleID, t4.CreatedBy, t4.DateCreated, t4.CreatedBy, t4.DateCreated
	 From tblPatWorkflowActionParameter t1 Inner Join tblPatWorkflow t2 on t1.WrkId=t2.WrkId and t2.ActiveSwitch=1
	Inner Join tblPatIndicator t3 on t3.IndicatorId=t2.TriggerValueId
	cross Apply(Select ad.ActId, dd.DueDate,ad.ResponsibleId,ad.CreatedBy,ad.DateCreated From tblPatActionDue ad Inner Join tblPatDueDate dd on dd.ActId=ad.ActId 
	Inner Join @ActIds actIds on actIds.Id=ad.ActId
	Inner Join tblPatCountryApplication ca on ca.AppId=ad.AppId Inner Join tblPatInvention inv on inv.InvId=ca.InvId
	Where dd.Indicator=t3.Indicator And t1.ActionDue <> dd.ActionDue and
	(isnull(t2.ClientFilter,'')='' or t2.ClientFilter like '%|'+cast(inv.ClientId as varchar)+'|%') and
	(isnull(t2.CountryFilter,'')='' or t2.CountryFilter like '%|'+ca.Country+'|%') and
	(isnull(t2.CaseTypeFilter,'')='' or t2.CaseTypeFilter like '%|'+ca.CaseType+'|%') and
	(isnull(t2.RespOfficeFilter,'')='' or t2.RespOfficeFilter like '%|'+ca.RespOffice+'|%') and

	(isnull(t2.AttorneyFilter,'')='' or (
		t2.AttorneyFilter like '%|'+cast(inv.Attorney1Id as varchar)+'|%' or
		t2.AttorneyFilter like '%|'+cast(inv.Attorney2Id as varchar)+'|%' or
		t2.AttorneyFilter like '%|'+cast(inv.Attorney3Id as varchar)+'|%' or 
		t2.AttorneyFilter like '%|'+cast(inv.Attorney3Id as varchar)+'|%' or
		t2.AttorneyFilter like '%|'+cast(inv.Attorney5Id as varchar)+'|%'
	))
	) t4
	Where Not Exists(Select 1 From tblPatDueDate dd Where dd.ActId=t4.ActId and dd.ActionDue=t1.ActionDue and dd.DueDate=DATEADD(DAY,t1.Dy,DATEADD(MONTH,t1.Mo,DATEADD(YEAR,t1.Yr,t4.DueDate))))
End
go

CREATE OR ALTER  PROCEDURE [dbo].[procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS]
  @RelatedCasesIds as TVP_RecId readonly,
  @Source varchar(5)

As

If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSMassCopyOn' And OptionValue in ('yes','true','1')) or
   Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1')) 
Begin
	Declare @UpdatedBy varchar(20)
	Set @UpdatedBy = 'Auto-IDS'

	Declare @AddedAppIds as TVP_RecId
    Declare @AddedActIds as TVP_RecId

	Set NoCount On
	Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

	Begin Try
	   Begin Transaction

	   If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSMassCopyOn' And OptionValue in ('yes','true','1')) 
	   Begin
			Declare @RemarksRef varchar(max)
			Select @RemarksRef = 'This reference was auto-added as a result of family record creation - {CaseNumber} {Country} {Subcase}'

			-- source (family is based from related cases)
			Select CaseNumber, FamilyNumber,AppId, RelatedAppId, RelatedCountry, RelatedPatNumber, MatchTypeUsed, 
					   Remarks, CreatedBy, UpdatedBy,
					   RelatedPubNumber, RelatedPubDate, RelatedIssDate, KindCode, HasTranslation, RelatedFirstNamedInventor, DocURL, DocTitle, ForeignDate, 
					   ActiveSwitch, ReferenceSrc, ReferenceDate, ReliedUpon,RelatedCasesId, FileId, DocFilePath, DataSource,Country,SubCase,
					   ExaminerDocDate, CPCClass, USClass, RelatedCasesRelatedAppId  Into #tmpIdsCopyFamily
			From
			(Select inv.CaseNumber, inv.FamilyNumber,
					   ids.AppId, ids.RelatedAppId, ids.RelatedCountry, ids.RelatedPatNumber, ids.MatchTypeUsed, 
					   isnull(ids.Remarks,'') + ' ' as Remarks, ids.CreatedBy, ids.UpdatedBy,
					   RelatedPubNumber, ids.RelatedPubDate, ids.RelatedIssDate, ids.KindCode, ids.HasTranslation, ids.RelatedFirstNamedInventor, ids.DocURL, ids.DocTitle, ids.ForeignDate, 
					   ids.ActiveSwitch, ids.ReferenceSrc, ids.ReferenceDate, ids.ReliedUpon,ids.RelatedCasesId, ids.FileId, ids.DocFilePath, ids.DataSource,ca.Country,ca.SubCase,
					   ids.ExaminerDocDate, ids.CPCClass, ids.USClass,
					   rcases.RelatedAppId as RelatedCasesRelatedAppId 
				From tblPatIDSRelatedCases ids 
				Inner Join tblPatCountryApplication ca on ids.AppId=ca.AppId 
				Inner Join tblPatInvention inv on ca.InvId=inv.InvId
				Inner Join tblPatAppRelatedCases rcases on rcases.AppId=ca.AppId
				Where rcases.RelationshipType In('family','subject matter') And
				(
				(@Source='RC' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=rcases.RelatedCasesID)) Or 
				(@Source='IDS' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=ids.RelatedCasesID))
				)

				Union --flip
				Select inv.CaseNumber, inv.FamilyNumber,
					   ids.AppId, ids.RelatedAppId, ids.RelatedCountry, ids.RelatedPatNumber, ids.MatchTypeUsed, 
					   isnull(ids.Remarks,'') + ' ' as Remarks, ids.CreatedBy, ids.UpdatedBy,
					   RelatedPubNumber, ids.RelatedPubDate, ids.RelatedIssDate, ids.KindCode, ids.HasTranslation, ids.RelatedFirstNamedInventor, ids.DocURL, ids.DocTitle, ids.ForeignDate, 
					   ids.ActiveSwitch, ids.ReferenceSrc, ids.ReferenceDate, ids.ReliedUpon,ids.RelatedCasesId, ids.FileId, ids.DocFilePath, ids.DataSource,ca.Country,ca.SubCase,
					   ids.ExaminerDocDate, ids.CPCClass, ids.USClass,
					   rcases.AppId as RelatedCasesRelatedAppId  
				From tblPatIDSRelatedCases ids 
				Inner Join tblPatCountryApplication ca on ids.AppId=ca.AppId 
				Inner Join tblPatInvention inv on ca.InvId=inv.InvId
				Inner Join tblPatAppRelatedCases rcases on rcases.RelatedAppId=ca.AppId
				Where rcases.RelationshipType In('family','subject matter') And
				(
				(@Source='RC' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=rcases.RelatedCasesID)) Or 
				(@Source='IDS' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=ids.RelatedCasesID))
				)
			 ) t

			Select Distinct RelatedCasesRelatedAppId as DtnAppId, AppId as SrcAppID Into #tmpIdsCopyDtn From #tmpIdsCopyFamily
			Insert into tblPatIDSRelatedCases (AppID, RelatedAppId, RelatedCountry, RelatedPatNumber, MatchTypeUsed, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate,
							RelatedPubNumber, RelatedPubDate, RelatedIssDate, KindCode, HasTranslation, RelatedFirstNamedInventor, DocURL, DocTitle, ForeignDate, ActiveSwitch, ReferenceSrc, 
							ReferenceDate, ReliedUpon, FileId,DocFilePath,DataSource,ExaminerDocDate, CPCClass, USClass)				
				   Output inserted.AppId Into @AddedAppIds
				 Select dtn.DtnAppID,src.RelatedAppId,
				src.RelatedCountry, src.RelatedPatNumber, src.MatchTypeUsed, 
						   src.Remarks +  replace(replace(replace(@RemarksRef,'{CaseNumber}',src.CaseNumber),'{Country}',src.Country),'{SubCase}',src.SubCase), 
						   @UpdatedBy, @UpdatedBy,getdate(),getdate(),
							RelatedPubNumber, src.RelatedPubDate, src.RelatedIssDate, src.KindCode, src.HasTranslation, src.RelatedFirstNamedInventor, src.DocURL, src.DocTitle, src.ForeignDate, src.ActiveSwitch, src.ReferenceSrc, src.ReferenceDate, 
							src.ReliedUpon,src.FileId,src.DocFilePath,src.DataSource,src.ExaminerDocDate, src.CPCClass, src.USClass
				From #tmpIdsCopyFamily src
				Inner Join #tmpIdsCopyDtn dtn on src.AppId=dtn.SrcAppId
				Inner Join tblPatCountryApplication ca on ca.AppId=dtn.DtnAppId
				Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
				Where ca.Country='US' and ca.CaseType <> 'PRO' and 
				st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted') and
				dtn.DtnAppID <> src.RelatedAppId
				And Not Exists(Select 1 from tblPatIDSRelatedCases rc Where  
							rc.AppId = dtn.DtnAppID and
							rc.RelatedAppID=src.RelatedAppId
							and src.RelatedCountry=rc.RelatedCountry And 
							isnull(dbo.fnGetNumberfromData(trim(src.RelatedPubNumber)),'') = isnull(dbo.fnGetNumberfromData(trim(rc.RelatedPubNumber)),'') and
							isnull(dbo.fnGetNumberfromData(trim(src.RelatedPatNumber)),'') = isnull(dbo.fnGetNumberfromData(trim(rc.RelatedPatNumber)),''))
			
			--source NPL (family is based from related cases)
			Select CaseNumber, FamilyNumber,Country, SubCase, AppId,NonPatLiteratureInfo,DocFilePath,
				RelatedDateFiled,ReferenceDate,ReferenceSrc,ActiveSwitch,
				FileId,HasTranslation,MetaUpdate, DataSource, Remarks,
				RelatedCasesRelatedAppId  Into #tmpNPLCopyFamily
			From
			(Select inv.CaseNumber, inv.FamilyNumber,ca.Country, ca.SubCase, npl.AppId,npl.NonPatLiteratureInfo,npl.DocFilePath,
				npl.RelatedDateFiled,npl.ReferenceDate,npl.ReferenceSrc,npl.ActiveSwitch,
				npl.FileId,npl.HasTranslation,npl.MetaUpdate, npl.DataSource, isnull(npl.Remarks,'')+ ' ' as Remarks,
				rcases.RelatedAppId as RelatedCasesRelatedAppId 
				From tblPatAppNonPatLiterature npl
				Inner Join tblPatCountryApplication ca on npl.AppId=ca.AppId 
				Inner Join tblPatInvention inv on ca.InvId=inv.InvId
				Inner Join tblPatAppRelatedCases rcases on rcases.AppId=ca.AppId
				Where rcases.RelationshipType In('family','subject matter') And
				(
				(@Source='RC' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=rcases.RelatedCasesID)) Or 
				(@Source='NPL' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=npl.NonPatLiteratureID))
				)
          
			  Union --flip
			  Select inv.CaseNumber, inv.FamilyNumber,ca.Country, ca.SubCase, npl.AppId,npl.NonPatLiteratureInfo,npl.DocFilePath,
				npl.RelatedDateFiled,npl.ReferenceDate,npl.ReferenceSrc,npl.ActiveSwitch,
				npl.FileId,npl.HasTranslation,npl.MetaUpdate, npl.DataSource, isnull(npl.Remarks,'')+ ' ' as Remarks,
				rcases.AppId as RelatedCasesRelatedAppId 
				From tblPatAppNonPatLiterature npl
				Inner Join tblPatCountryApplication ca on npl.AppId=ca.AppId 
				Inner Join tblPatInvention inv on ca.InvId=inv.InvId
				Inner Join tblPatAppRelatedCases rcases on rcases.RelatedAppId=ca.AppId
				Where rcases.RelationshipType In('family','subject matter') And
				(
				(@Source='RC' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=rcases.RelatedCasesID)) Or 
				(@Source='NPL' and Exists(Select 1 From @RelatedCasesIds sourceIds Where sourceIds.Id=npl.NonPatLiteratureID))
				)
			) t1

			Select Distinct RelatedCasesRelatedAppId as DtnAppId, AppId as SrcAppID Into #tmpNPLCopyDtn From #tmpNPLCopyFamily
			Insert Into tblPatAppNonPatLiterature
						   (AppId,NonPatLiteratureInfo,DocFilePath,RelatedDateFiled,ReferenceDate
						   ,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,MetaUpdate
						   ,CreatedBy,UpdatedBy,DateCreated,LastUpdate,DataSource,Remarks) Output inserted.AppId Into @AddedAppIds
							Select dtn.DtnAppID,src.NonPatLiteratureInfo,
							src.DocFilePath,src.RelatedDateFiled,src.ReferenceDate,
						   src.ReferenceSrc,src.ActiveSwitch,src.FileId,src.HasTranslation,src.MetaUpdate
						   ,@UpdatedBy,@UpdatedBy,getdate(),getdate(),src.DataSource,src.Remarks + 
							 replace(replace(replace(@RemarksRef,'{CaseNumber}',src.CaseNumber),'{Country}',src.Country),'{SubCase}',src.SubCase)
					From #tmpNPLCopyFamily src
					Inner Join #tmpNPLCopyDtn dtn on src.AppId=dtn.SrcAppId
					Inner Join tblPatCountryApplication ca on ca.AppId=dtn.DtnAppId
					Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
					Where ca.Country='US' and ca.CaseType <> 'PRO' and 
					st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted') and
					Not Exists(Select 1 from tblPatAppNonPatLiterature npl Where  
								npl.AppId = dtn.DtnAppID and npl.NonPatLiteratureInfo=src.NonPatLiteratureInfo)

		End

		If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsIDSActionMassAddOn' And OptionValue in ('yes','true','1')) 
		Begin
			Declare @RemarksAction varchar(max)
			Select @RemarksAction = 'This action was auto-added as a result of family record creation - {CaseNumber} {Country} {Subcase}'

			Declare @ActionType varchar(60)
			Select @ActionType = OptionValue from tblpuboptions where OptionKey='PMS' and OptionSubkey='IDSCopyActionToGenerate'
			If @ActionType is null or @ActionType=''
			  Set @ActionType = 'File IDS'

			Declare @ActionTypeId int
			Select @ActionTypeId=ActionTypeId From tblPatActionType Where ActionType=@ActionType And (Country='US' or isnull(Country,'')='') And IsNull(CDueId,0)=0

			Declare @CurrentDate datetime,@BaseDate datetime
			Set @CurrentDate = getdate()
			Set @BaseDate = Cast(@CurrentDate AS Date) 

			If (@ActionTypeId > 0)
			Begin
				Insert Into tblPatActionDue(AppId,CaseNumber,Country,SubCase,ActionType,BaseDate,ComputerGenerated,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
				Output inserted.ActId Into @AddedActIds
				Select Distinct ca.AppId, ca.CaseNumber,ca.Country,ca.SubCase,@ActionType,@BaseDate,0, @UpdatedBy,@UpdatedBy,@CurrentDate,@CurrentDate,
					   replace(replace(replace(@RemarksAction,'{CaseNumber}',src.CaseNumber),'{Country}',src.Country),'{SubCase}',src.SubCase)
				From tblPatCountryApplication ca Inner Join 
				(Select DtnAppId,SrcAppID From #tmpIdsCopyDtn Union Select DtnAppId,SrcAppID From #tmpNPLCopyDtn) dtn on ca.AppId=dtn.DtnAppId Inner Join
				tblPatCountryApplication src on src.AppId=dtn.SrcAppId
				Inner Join tblPatApplicationStatus st on st.ApplicationStatus=ca.ApplicationStatus
				Inner Join @AddedAppIds appIds on appIds.Id=ca.AppId
				Where ca.Country='US' and ca.CaseType <> 'PRO' and 
					st.ActiveSwitch=1 and ca.ApplicationStatus not in('Issued','Granted') and
				Not Exists(Select 1 From tblPatActionDue hdr Where hdr.AppId=ca.AppId and hdr.ActionType=@ActionType and hdr.BaseDate=@BaseDate) 
			
				Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
				Select Distinct hdr.Id, p.ActionDue, DateAdd(DAY,p.Dy,DateAdd(MONTH,p.Mo,DateAdd(YEAR,p.Yr,@BaseDate))),
				 p.Indicator, @UpdatedBy,@UpdatedBy,@CurrentDate,@CurrentDate From @AddedActIds hdr
					Cross apply (Select * From tblPatActionParameter Where ActionTypeId=@ActionTypeId) p

                 --indicator workflow
                 exec procPatWorkflowIndicator @ActIds=@AddedActIds
			End
		End
		Commit Tran
		
    End Try
    Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		RaisError (@error,12,1)
    End Catch

	
	

End
go


CREATE Or ALTER TRIGGER [dbo].[tblPatAppRelatedCases_IU_Trig]
ON [dbo].[tblPatAppRelatedCases]
FOR INSERT,UPDATE AS
Begin	
    Declare @RelatedCasesIds as TVP_RecId
	Insert Into @RelatedCasesIds(Id) Select RelatedCasesID From inserted Where inserted.RelationshipType In ('family','subject matter')
    If @@ROWCOUNT > 0
       exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@RelatedCasesIds, @Source='RC'
  
End
go


CREATE Or ALTER   TRIGGER [dbo].[tblPatIDSRelatedCases_IU2_Trig]
ON [dbo].[tblPatIDSRelatedCases]
FOR INSERT,UPDATE AS
Begin	
    Declare @RelatedCasesIds as TVP_RecId
	Insert Into @RelatedCasesIds(Id) Select RelatedCasesID From inserted
    If @@ROWCOUNT > 0
       exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@RelatedCasesIds, @Source='IDS'
  
End
go

CREATE Or ALTER TRIGGER [dbo].[tblPatAppNonPatLiterature_IU2_Trig]
ON [dbo].[tblPatAppNonPatLiterature]
FOR INSERT,UPDATE AS
Begin	
    Declare @RelatedCasesIds as TVP_RecId
	Insert Into @RelatedCasesIds(Id) Select NonPatLiteratureId From inserted
    If @@ROWCOUNT > 0
       exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@RelatedCasesIds, @Source='NPL'
  
End
go

CREATE OR ALTER    PROCEDURE [dbo].[procIDS_ImportXMLV2] (
        @PLAppId int,
		@MailRoomDate datetime,
		@Refs as TVP_IDS_XML_Ref readonly,
		@NPLs as TVP_IDS_XML_NPL readonly
		
) 
As 

   Begin Tran
	   Declare @AppId int
	   Declare @CreatedBy varchar(20)
	   Declare @DateCreated datetime

	   Set @CreatedBy = 'PO'
	   Set @DateCreated = getdate()

	   Select @AppId=PMSAppId From tblPLSearch Where PLAppID=@PLAppId
	   If @AppId > 0
	   Begin
	        Declare @RelatedCasesIds as TVP_RecId
			Declare @NPLIds as TVP_RecId

			Select * Into #Refs From @Refs --Order By Case When NoType='P' then 1 when NoType='U' then 2 when NoType='F' then 3 end
			Delete From #Refs Where PubPatNumber is null or PubPatNumber='' or PubPatNumber='None'
			Update #Refs Set Country='US' Where NoType In('U','P')

			Insert Into tblPatIDSRelatedCases(AppId, RelatedAppId, ActiveSwitch,ReliedUpon,MatchTypeUsed,RelatedCountry,KindCode,
					RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,RefPages,RelatedDateFiled,DataSource,ReferenceSrc,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
            Output inserted.RelatedCasesId Into @RelatedCasesIds
			Select AppId, RelatedAppId, ActiveSwitch,ReliedUpon,MatchTypeUsed,RelatedCountry,KindCode,
					RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,RefPages,RelatedDateFiled,DataSource,ReferenceSrc, CreatedBy,UpdatedBy,DateCreated,LastUpdate From
			(Select Distinct @AppID as AppID,0 as RelatedAppId,1 as ActiveSwitch,1 as ReliedUpon,'Cited' as MatchTypeUsed,Country as RelatedCountry,KindCode, 
			Case When NoType='U' then PubPatNumber else '' end as RelatedPubNumber,Case When NoType='U' then PubIssDate else null end as RelatedPubDate,
			Case When NoType='P' or NoType='F'  then PubPatNumber else '' end as RelatedPatNumber,Case When NoType='P' or NoType='F' then PubIssDate else null end as RelatedIssDate,
			--Case When NoType='F' then PubIssDate else null end as ForeignDate,
			Applicant as RelatedFirstNamedInventor,Pages as RefPages, 
			@MailRoomDate as RelatedDateFiled,'SB08' as DataSource,'Applicant' as ReferenceSrc,
			@CreatedBy as CreatedBy,@CreatedBy as UpdatedBy, @DateCreated as DateCreated,@DateCreated as LastUpdate, 
			case when isnumeric(CitedNo)=1 then cast(CitedNo as int) else 0 end as CitedNo,NoType  
			From #Refs) t1 
			Where Not Exists(Select 1 From tblPatIDSRelatedCases t2 Where t2.AppId=@AppId and t2.RelatedCountry=t1.RelatedCountry and t2.RelatedPubNumber=t1.RelatedPubNumber and
			Isnull(t2.RelatedPubDate,'1/1/1900')=Isnull(t1.RelatedPubDate,'1/1/1900') and t2.RelatedPatNumber=t1.RelatedPatNumber and Isnull(t2.RelatedIssDate,'1/1/1900')=Isnull(t1.RelatedIssDate,'1/1/1900'))
			Order By Case When NoType='P' then 1 when NoType='U' then 2 when NoType='F' then 3 end, t1.CitedNo

			Select * Into #NPLs From @NPLs
			Delete t1 From #NPLs t1  Where 
			  Exists(Select 1 From tblPatAppNonPatLiterature t2 Where t2.AppID=@AppID and t1.Article=t2.NonPatLiteratureInfo)

			Insert Into tblPatAppNonPatLiterature(AppId, ActiveSwitch,RelatedDateFiled,NonPatLiteratureInfo,DataSource,ReferenceSrc,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
			Output inserted.NonPatLiteratureID Into @NPLIds
			Select Distinct @AppID,1,@MailRoomDate,Article,'SB08','Applicant',@CreatedBy,@CreatedBy,@DateCreated,@DateCreated
			From #NPLs t1
			
			If Exists(Select 1 From @RelatedCasesIds)
			  exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@RelatedCasesIds, @Source='IDS'

            If Exists(Select 1 From @NPLIds)
			  exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@NPLIds, @Source='NPL'
	   End
       Commit Tran
go


CREATE OR ALTER  PROC [dbo].[procFR_GenIFW_IDS] (
		@IFWId int,
		@CreatedBy varchar(20)
)
As 
Begin
	Set NoCount On
	Declare @AppId int,@PLAppId int
	Declare @MailRoomDate datetime
	Declare @RelatedCasesIds as TVP_RecId
	Declare @NPLIds as TVP_RecId

	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Select Top 1 @AppId = main.PMSAppId,@PLAppId=ifw.PLAppId,@MailRoomDate=MailRoomDate
		From tblPLSearchUSIFW AS ifw Inner Join tblPLSearch as main on ifw.PLAppID = main.PLAppID
			Where (ifw.IFWId = @ifwId) 

    --US references
	Select xtrk.* into #IDSUSDocsCited1  From tblFRIFWExtract  cross apply openjson(replace(replace(FieldData,'\"','"'),char(10),''),'$.Data') 
				With (
				DocNo varchar(50) '$.DocNo',
				DocDate varchar(10) '$.Date',
				InventorName varchar(100) '$.Name',
				CPCClass varchar(100) '$.CPCClass',
				USClass varchar(100) '$.USClass'
				)
			as xtrk Where FieldName='USDocs' and FieldData > '' and IFwId=@IFWId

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
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
           Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1 and len(t.DocNumber) < 11) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate From #IDSUSDocsCited t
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
		as xtrk Where FieldName='ForeignDocs' and FieldData > '' and IFwId=@IFWId
    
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
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate From #IDSForeignDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country=t.Country and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country=t.Country
   		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry=t.Country)
           and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate From #IDSForeignDocsCited t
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
		as xtrk Where FieldName='NPLDocs' and FieldData > '' and IFwId=@IFWId
    ) xtrk Where DocNo > ''

    Insert Into tblPatAppNonPatLiterature
       (AppId,NonPatLiteratureInfo, ActiveSwitch, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled)
    Output inserted.NonPatLiteratureID Into @NPLIds
    Select @AppId,t.NPL, 1, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate From #NPL t
       Where Not Exists(Select 1 From tblPatAppNonPatLiterature l Where l.AppId=@AppId And l.NonPatLiteratureInfo = t.NPL)

    Update tblPLSearchUSIFW Set AIActionGenDate = getdate() Where IFWId = @IFWId
	
	If Exists(Select 1 From @RelatedCasesIds)
	  exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@RelatedCasesIds, @Source='IDS'

    If Exists(Select 1 From @NPLIds)
	  exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@NPLIds, @Source='NPL'

	Select cast(0 as bit) As Error, 0 As ExistingActions, 1 as ActionsAdded
End
go

/* ronald 20240327 end*/

/* ethan 20240327 begin */
CREATE OR ALTER PROCEDURE [dbo].[procWebPatMasterList]
	(	
	@SortOrder int = 1
	, @PrintAbstract bit = 0, @PrintRemarks bit = 0, @PrintCtryApp bit = 0, @PrintShowAllCtryApp bit = 0
	, @PrintDesCtrys bit = 0, @PrintInventors bit = 0, @PrintPriority bit = 0
	, @PrintImage bit = 0, @PrintImageDetail bit = 0, @PrintKeywords bit = 0
	, @PrintRelatedCases bit = 0, @PrintLicensee bit = 0, @PrintRelatedMatter bit = 0
	, @PrintProducts bit = 0, @PrintSubjectMatters bit = 0, @PrintShowCriteria bit = 0
	, @PrintPatentScore bit = 0, @PrintValCtrys bit = 0
	, @DateType int = 0 -- 1 Disclosure, 2 Filing, 3 Issue, 4 Expiration 5 Inv Last Update 6 CA Last Update
	, @FromDate datetime = null, @ToDate datetime = null
	, @Area nvarchar(20) = null
	, @CaseNumber nvarchar(50) = null
	, @CaseNumbers nvarchar(max) = null
	, @RespOffice nvarchar(20) = null
	, @RespOffices nvarchar(max) = null
	, @DisclosureStatusesOp nvarchar(3) = null, @DisclosureStatuses nvarchar(max) = null
	, @CaseTypesOp nvarchar(3) = null, @CaseTypes nvarchar(max) = null
	, @CountriesOp nvarchar(3) = null, @Countries nvarchar(max) = null
	, @CountryName nvarchar(max) = null
	, @CountryNames nvarchar(max) = null
	, @ActiveSwitch nvarchar(1) = null -- 1 Active, 0 Inactive, 2 All
	, @ApplicationStatusesOp nvarchar(3) = null, @ApplicationStatuses nvarchar(max) = null
	, @Client nvarchar(max) = null
	, @Clients nvarchar(max) = null
	, @ClientName nvarchar(max) = null
	, @ClientNames nvarchar(max) = null
	, @Attorney nvarchar(max) = null
	, @Attorneys nvarchar(max) = null
	, @AttorneyName nvarchar(max) = null
	, @AttorneyNames nvarchar(max) = null
	, @Inventor nvarchar(max) = null
	, @Inventors nvarchar(max) = null
	, @Owner nvarchar(max) = null
	, @Owners nvarchar(max) = null
	, @OwnerName nvarchar(max) = null
	, @OwnerNames nvarchar(max) = null
	, @Agent nvarchar(max) = null
	, @Agents nvarchar(max) = null
	, @AgentName nvarchar(max) = null
	, @AgentNames nvarchar(max) = null
	, @Product nvarchar(max) = null
	, @Products nvarchar(max) = null
	, @SubjectMatter nvarchar(max) = null
	, @SubjectMatters nvarchar(max) = null
	, @Keyword nvarchar(max) = null
	, @Keywords nvarchar(max) = null
	, @UserID nvarchar(max) = null
	, @PrintEntireFamily bit = 0
	, @PrintAssignments bit = 0
	, @ReportFormat int = 0
	, @FilterAtty nvarchar(20) = null
	, @SettingLanguageCode nvarchar(max)=''
)
AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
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
	
	END

	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	declare @dateformat int
	set @dateformat = 101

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

	    -- for owner entity filter
	declare @OwnersEntityTable table (Appid int primary key, InvId int)
	if @EntityFilterType = 3
	begin
		insert into @OwnersEntityTable (AppId)
		Select distinct t1.AppId
		From tblPatOwnerApp t1 WITH (NOLOCK)
		Where t1.OwnerID in (Select EntityId From @EntityFilter)
		Union
		Select AppId
		From tblPatOwnerInv t1 WITH (NOLOCK)
		   Inner Join tblPatInvention t2 WITH (NOLOCK) On t1.InvId=t2.InvId
		   Inner Join tblPatCountryApplication t3 WITH (NOLOCK) On t3.InvId=t2.InvId

		Where t1.OwnerID in (Select EntityId From @EntityFilter)
	end

	-- to cover the whole day
    if (@DateType = 6 or @DateType=7) AND @ToDate IS NOT NULL 
       set @ToDate = dateadd(ms,-3, DATEADD (day,1,DATEADD(dd, DATEDIFF(dd,0,@ToDate), 0)))

	SET @CaseTypesOp = ISNULL(@CaseTypesOp, 'eq')
	SET @CountriesOp = ISNULL(@CountriesOp, 'eq')
	SET @ApplicationStatusesOp = ISNULL(@ApplicationStatusesOp, 'eq')
	SET @DisclosureStatusesOp = ISNULL(@DisclosureStatusesOp, 'eq')
	SET @ActiveSwitch = ISNULL(@ActiveSwitch, '2')

	DECLARE @InventorOnCtryApp AS bit
	SET @InventorOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppInventor_ON') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @OwnerOnCtryApp AS bit
	SET @OwnerOnCtryApp = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppOwner_On') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @IsPatCtryAppTitle_ON AS bit
	SET @IsPatCtryAppTitle_ON = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'IsPatCtryAppTitle_ON') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @SplitApplicationFields AS bit
	SET @SplitApplicationFields = CASE WHEN ( (SELECT UPPER(ISNULL([o].[OptionValue], '')) FROM [tblPubOptions] [o] WITH (NOLOCK) 
										WHERE ([o].[OptionKey] = 'PMS') 
											AND ([o].[OptionSubKey] = 'ReportSplitMasterListApplicationFields') ) = 'YES') THEN 1 ELSE 0 END

	DECLARE @AttorneyFilter1 bit
	DECLARE @AttorneyFilter2 bit
	DECLARE @AttorneyFilter3 bit 
	DECLARE @AttorneyFilter4 bit
	DECLARE @AttorneyFilter5 bit 

	SET @FilterAtty = ',' + @FilterAtty + ','
	SET @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%,A1,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%,A2,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%,A3,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%,A4,%' THEN 1 ELSE 0 END
	SET @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%,A5,%' THEN 1 ELSE 0 END

	DECLARE @t TABLE (
		[InvId] [int] NOT NULL 
		,[AppId] [int] NOT NULL
		,[FamilyLink] varchar(max) 
		, UNIQUE CLUSTERED ([InvId], [AppId])
	) 


	INSERT INTO @t
	SELECT DISTINCT [i].[InvId], ISNULL([ca].[AppId],0)
		, CASE	WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
    			ELSE [i].[FamilyNumber]
  			END AS [FamilyLink]			
	FROM [tblPatInvention] [i] WITH (NOLOCK)
	LEFT JOIN [tblPatCountryApplication] [ca] WITH (NOLOCK) ON [i].[Invid] = [ca].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
	LEFT JOIN [tblPatInventorInv] [invtrinv] WITH (NOLOCK) ON (@Inventors IS NOT NULL OR @Inventor IS NOT NULL) AND [invtrinv].[InvId] = [i].[InvId] AND @InventorOnCtryApp = 0
	LEFT JOIN [tblPatInventor] [invtr] WITH (NOLOCK)  ON [invtrinv].[InventorID] = [invtr].[InventorID] 
	LEFT JOIN [tblPatInventorInv] [invtrapp] WITH (NOLOCK) ON (@Inventors IS NOT NULL OR @Inventor IS NOT NULL) AND [invtrapp].[InvId] = [i].[InvId] AND @InventorOnCtryApp <> 0
	LEFT JOIN [tblPatInventor] [invtr2] WITH (NOLOCK)  ON [invtrapp].[InventorID] = [invtr2].[InventorID] 
	WHERE 
		(@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [i].[DisclosureDate] >= @FromDate AND [i].[DisclosureDate] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [i].[DisclosureDate] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [i].[DisclosureDate] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[FilDate] >= @FromDate AND [ca].[FilDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[FilDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[FilDate] <= @ToDate  )
			OR (@DateType = 3 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[IssDate] >= @FromDate AND [ca].[IssDate] <= @ToDate)
			OR (@DateType = 3 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[IssDate] >= @FromDate)
			OR (@DateType = 3 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[IssDate] <= @ToDate  )
			OR (@DateType = 4 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[ExpDate] >= @FromDate AND [ca].[ExpDate] <= @ToDate)
			OR (@DateType = 4 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[ExpDate] >= @FromDate)
			OR (@DateType = 4 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[ExpDate] <= @ToDate  )
			OR (@DateType = 5 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[ApplicationStatusDate] >= @FromDate AND [ca].[ApplicationStatusDate] <= @ToDate)
			OR (@DateType = 5 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[ApplicationStatusDate] >= @FromDate)
			OR (@DateType = 5 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[ApplicationStatusDate] <= @ToDate  )
			OR (@DateType = 6 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [i].[LastUpdate] >= @FromDate AND [i].[LastUpdate] <= @ToDate)
			OR (@DateType = 6 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [i].[LastUpdate] >= @FromDate)
			OR (@DateType = 6 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [i].[LastUpdate] <= @ToDate  )
			OR (@DateType = 7 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [ca].[LastUpdate] >= @FromDate AND [ca].[LastUpdate] <= @ToDate)
			OR (@DateType = 7 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [ca].[LastUpdate] >= @FromDate)
			OR (@DateType = 7 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [ca].[LastUpdate] <= @ToDate  )  
		)
		AND (@Area IS NULL
				OR EXISTS(SELECT [a].[AreaID] 
							FROM [tblPatArea] [a] WITH (NOLOCK)
							INNER JOIN [tblPatAreaCountry] [ac] WITH (NOLOCK) ON [a].[AreaID] = [ac].[AreaID]
							WHERE [a].[Area] LIKE @Area AND [ac].[Country] = [ca].[Country])
			) 
		AND (@CaseNumber IS NULL OR [i].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [i].[CaseNumber] + '|%')	
		AND (@RespOffice IS NULL OR i.RespOffice LIKE @RespOffice) 
		AND (@RespOffices IS NULL OR @RespOffices LIKE '%|' + [i].[RespOffice] + '|%') 
		AND (@DisclosureStatuses IS NULL 
				OR ( @DisclosureStatusesOp = 'eq'  AND @DisclosureStatuses LIKE '%|' + [i].[DisclosureStatus] + '|%')
				OR ( @DisclosureStatusesOp = 'neq' AND @DisclosureStatuses NOT LIKE '%|' + [i].[DisclosureStatus] + '|%') )
		AND (@Countries IS NULL 
			OR ( @CountriesOp = 'eq'  AND @Countries LIKE '%|' + [ca].[Country] + '|%')
			OR ( @CountriesOp = 'neq' AND @Countries NOT LIKE '%|' + [ca].[Country] + '|%'))
		AND (@CountryNames IS NULL 
			OR ( @CountriesOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames LIKE '%|' + [ctry].CountryName + '|%'))
			OR ( @CountriesOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND @CountryNames NOT LIKE '%|' + [ctry].CountryName + '|%')))
		AND (@CaseTypes IS NULL 
				OR ( @CaseTypesOp = 'eq'  AND @CaseTypes LIKE '%|' + [ca].[CaseType] + '|%')
				OR ( @CaseTypesOp = 'neq' AND @CaseTypes NOT LIKE '%|' + [ca].[CaseType] + '|%') )
		AND (@ActiveSwitch = '2'
				OR (EXISTS(SELECT [as].[ActiveSwitch] 
							FROM [tblPatApplicationStatus] [as] WITH (NOLOCK) 
							WHERE [as].[ApplicationStatus] = [ca].[ApplicationStatus] 
								AND ((@ActiveSwitch = '0' AND [as].[ActiveSwitch] = 0) OR (@ActiveSwitch = '1' AND [as].[ActiveSwitch] <> 0) ) )
					)
			)
		AND (@ApplicationStatuses IS NULL 
				OR ( @ApplicationStatusesOp = 'eq'  AND @ApplicationStatuses LIKE '%' + [ca].[ApplicationStatus] + '|%')
				OR ( @ApplicationStatusesOp = 'neq' AND @ApplicationStatuses NOT LIKE '%|' + [ca].[ApplicationStatus] + '|%') )
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [i].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		AND (@Inventors IS NULL 
				OR (@InventorOnCtryApp =  0 AND @Inventors LIKE '%|' + [invtr].[Inventor] + '|%')
				OR (@InventorOnCtryApp <> 0 AND @Inventors LIKE '%|' + [invtr2].[Inventor] + '|%') 
			)
		AND (@Keywords IS NULL OR EXISTS(SELECT [k].[InvId] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK) 
										WHERE [k].[InvId] = [i].[InvId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') 
			)
		AND (@Products IS NULL OR EXISTS(SELECT 1 FROM [tblPatProduct] [p] WITH (NOLOCK) LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId WHERE [p].AppId = [ca].AppId AND @Products LIKE '%|' + [pd].ProductName + '|%'))
		AND (@SubjectMatters IS NULL OR EXISTS(SELECT 1 FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK) WHERE [sub].AppId = [ca].AppId AND @SubjectMatters LIKE '%|' + [sub].SubjectMatter + '|%'))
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
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')))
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
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')))
		AND (@Agents IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @Agents LIKE '%|' + [a].Agent + '|%'))
		AND (@AgentNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND @AgentNames LIKE '%|' + [a].AgentName + '|%'))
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
		AND (@Agent IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].Agent LIKE @Agent))
		AND (@AgentName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblAgent] [a] WITH (NOLOCK) WHERE [a].AgentID = [ca].AgentID
										AND [a].AgentName LIKE @AgentName))
		AND (@CountryName IS NULL 
			OR ( @CountriesOp = 'eq'  AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
										AND [ctry].CountryName LIKE @CountryName))
			OR ( @CountriesOp = 'neq' AND EXISTS(SELECT 1 FROM [dbo].[tblPatCountry] [ctry] WITH (NOLOCK) WHERE [ctry].Country = [ca].Country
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
										AND [atty].Attorney LIKE @Attorney)))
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
		AND (@Inventor IS NULL 
				OR (@InventorOnCtryApp =  0 AND [invtr].[Inventor] LIKE @Inventor)
				OR (@InventorOnCtryApp <> 0 AND [invtr2].[Inventor] LIKE @Inventor) 
			)
		AND (@Product IS NULL OR EXISTS(SELECT 1 FROM [tblPatProduct] [p] WITH (NOLOCK) LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId WHERE [p].AppId = [ca].AppId AND [pd].ProductName LIKE @Product))
		AND (@SubjectMatter IS NULL OR EXISTS(SELECT 1 FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK) WHERE [sub].AppId = [ca].AppId AND [sub].SubjectMatter LIKE @SubjectMatter))
		AND (@Keyword IS NULL OR EXISTS(SELECT [k].[InvId] 
										FROM [tblPatKeyword] [k] WITH (NOLOCK) 
										WHERE [k].[InvId] = [i].[InvId] AND [k].[Keyword] LIKE @Keyword) 
			)
		And (@RespOfficeP_IsOn = 0 Or [i].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP)) 
		And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([i].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 2 And ([ca].AgentID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 3 And exists (select 1 from @OwnersEntityTable [t1] where [t1].[Appid] = [ca].[AppId])) Or
			(@EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId From @EntityFilter)) Or([i].Attorney2ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney3ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney4ID In (Select EntityId From @EntityFilter)) Or ([i].Attorney5ID In (Select EntityId From @EntityFilter)))) Or
            (@EntityFilterType = 5 And exists (select 1 from @InventorsEntityTable [t1] where [t1].[Appid] = [ca].[AppId]))))

	IF (@PrintCtryApp <> 0) AND (@PrintShowAllCtryApp <> 0)
		INSERT INTO @t
		SELECT [ca].[InvId], [ca].[AppId]
			, CASE	WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
    				ELSE [i].[FamilyNumber]
  				END AS [FamilyLink]			
		FROM [tblPatCountryApplication] [ca] WITH (NOLOCK) 
		INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		WHERE (EXISTS(SELECT [t].[InvId] FROM @t [t] WHERE [t].[InvId] = [ca].[InvId] AND [t].[AppId] <> [ca].[AppId]))
			AND (NOT EXISTS(SELECT [t].[AppId] FROM @t [t] WHERE [t].[AppId] = [ca].[AppId]))
			and (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP))
			
	IF (@PrintCtryApp <> 0) AND (@PrintEntireFamily <> 0)
		INSERT INTO @t
		SELECT temp.InvId, [ca].[AppId]
			, [f].[FamilyLink]			
		FROM [tblPatCountryApplication] [ca] WITH (NOLOCK) 
		INNER JOIN [tblPatInvention] [i] WITH (NOLOCK) ON [ca].[InvId] = [i].[InvId] AND (@ExportControl=0 OR ISNULL(ca.ExportControl,0)=0)
		CROSS APPLY
			(VALUES
			(
			CASE WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
    		ELSE [i].[FamilyNumber]
  			END
			)
			) AS f([FamilyLink])
		INNER JOIN (select distinct InvId, FamilyLink from @t ) as [temp] ON f.FamilyLink = [temp].FamilyLink AND temp.InvId <> i.InvId
		WHERE (ISNULL([i].[FamilyNumber],'') <> '')
			AND (EXISTS(SELECT [t].[InvId] FROM @t [t] WHERE [t].[FamilyLink] = [f].[FamilyLink] ))
			AND (NOT EXISTS(SELECT [t].[AppId] FROM @t [t] WHERE [t].[AppId] = [ca].[AppId]))
			and (@RespOfficeP_IsOn = 0 Or [ca].[RespOffice] IN (Select RespOffice From @RespOfficeFilterP))

SELECT [i].[InvId] AS Inv_InvID, [i].[CaseNumber] AS Inv_CaseNumber, [i].[FamilyNumber] AS Inv_FamilyNumber
		, [i].[DisclosureDate] AS Inv_DisclosureDate, [i].[DisclosureStatus] AS Inv_DisclosureStatus
		, [cl].[Client] AS Inv_Client, [cl].[ClientName] AS Inv_ClientName, [i].[ClientRef] AS Inv_ClientRef
		, [Inv_OwnerNames] = 
						   LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerInv] [oi] WITH (NOLOCK) ON [o].[OwnerID] = [oi].[OwnerID] 
                           WHERE [oi].[InvId] = [i].[InvId]
                           ORDER BY [oi].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, inv.SortOrder AS Inv_SortOrder
		, [a1].[Attorney] AS Inv_Attorney1, [a1].[AttorneyName] AS [Inv_AttorneyName1]
		, [a2].[Attorney] AS Inv_Attorney2, [a2].[AttorneyName] AS [Inv_AttorneyName2]
		, [a3].[Attorney] AS Inv_Attorney3, [a3].[AttorneyName] AS [Inv_AttorneyName3]
		, [a4].[Attorney] AS Inv_Attorney4, [a4].[AttorneyName] AS [Inv_AttorneyName4]
		, [a5].[Attorney] AS Inv_Attorney5, [a5].[AttorneyName] AS [Inv_AttorneyName5]
		, [Inv_Attorneys] = case when isnull([a1].[Attorney], '') = '' then '' else [a1].[Attorney] end  
					+ case when isnull([a2].[Attorney], '') = '' then '' else ', ' + [a2].[Attorney] end 
					+ case when isnull([a3].[Attorney], '') = '' then '' else ', ' + [a3].[Attorney] end 
					+ case when isnull([a4].[Attorney], '') = '' then '' else ', ' + [a4].[Attorney] end 
					+ case when isnull([a5].[Attorney], '') = '' then '' else ', ' + [a5].[Attorney] end 
		, [i].[InvTitle] AS Inv_InvTitle
		, [Inv_Abstract]=''	
		, [Inv_Inventors] = CASE WHEN @PrintInventors <> 0 THEN
						   LEFT(STUFF((SELECT ( '; ' + [ir].[Inventor] )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblPatInventorInv] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[InvId] = [i].[InvId]
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
                          ELSE '' END
		, [Inv_Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [k].[Keyword] )
							FROM [tblPatKeyword] [k] WITH (NOLOCK)
							WHERE [k].[InvId] = [i].[InvId]
        					ORDER BY [k].[Keyword]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
		, CASE	WHEN [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintRemarks = 0  THEN '' 
				ELSE IIF(@ElementOutput = 1, left(ISNULL([i].[Remarks],''), 32767),ISNULL([i].[Remarks] ,'')) 
		  END AS [Inv_Remarks]
		, [i].[LastUpdate] AS [Inv_LastUpdate]
		, CASE WHEN @SortOrder = 3 THEN [invtrsinv].[Inventor] ELSE '' END AS [Inv_Inventor] 
		, CASE WHEN @SortOrder = 4 THEN [owinv].[OwnerName] ELSE '' END AS [Inv_Owner] 
		, [i].[RespOffice] AS Inv_RespOffice
		, [f].[FamilyLink] AS Inv_FamilyLink
		, [cl].ClientID as Inv_ClientId
		, [Inv_CountryApplications] = CASE WHEN @PrintCtryApp<>0 AND @ElementOutput = 1 AND @SplitApplicationFields=0 THEN
								LEFT(STUFF((SELECT ( 
								Case When @PrintPatentScore <> 0 
								Then @RecordDelimiter+ char(10) +ISNULL(cast(ca.Ca_PatentScore AS VARCHAR),'') + @FieldDelimiter +' ' + ISNULL(ca.Ca_CaseNumberCountry,'') 
								Else @RecordDelimiter+ char(10) + ISNULL(ca.Ca_CaseNumberCountry,'') End
								+@FieldDelimiter+' '+ISNULL(ca.Ca_Subcase,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_CaseType,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_ApplicationStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_ApplicationStatusDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_OtherReferenceNumber,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_AppNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_PatNumber,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_IssDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(ca.Ca_ExpDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_AppTitle,'')
								+@FieldDelimiter+' '+ISNULL(ca.Ca_OwnerNames,'')
								+CASE WHEN @PrintDesCtrys <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_DesCountries,'') ELSE '' END
								+CASE WHEN @PrintValCtrys <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_ValCountries,'') ELSE '' END
								+CASE WHEN @PrintInventors <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_Inventors,'') ELSE '' END
								+CASE WHEN @PrintProducts <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_Products,'') ELSE '' END
								+CASE WHEN @PrintSubjectMatters <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_SubjectMatters,'') ELSE '' END
								+CASE WHEN @PrintAssignments <>0 THEN @FieldDelimiter+' '+ISNULL(ca.Ca_AppAssignments,'') ELSE '' END
								+CASE WHEN @PrintRelatedCases <>0 THEN @FieldDelimiter+' '+ISNULL(ca.[Ca_RelatedCases],'') ELSE '' END
								+CASE WHEN @PrintLicensee <>0 THEN @FieldDelimiter+' '+ISNULL(ca.[Ca_Licenses],'') ELSE '' END
								)
								FROM ( 
								SELECT [t].[InvId] AS Ca_InvID
								, [Ca_CaseNumberCountry] = case when @PrintEntireFamily <> 0 then [ca].[CaseNumber] + ', ' else '' end + [ca].[Country]
								, [ca].[CaseNumber] AS Ca_CaseNumber
								, [ca].[AppId] AS Ca_AppID, [ca].[Country] AS Ca_Country, [c].[CountryName] AS Ca_CountryName, [ca].[Subcase] AS Ca_Subcase
								, [ca].[ApplicationStatus] AS Ca_ApplicationStatus, [as].[ActiveSwitch] AS Ca_ActiveSwitch
								, [Ca_OwnerNames] = 
												LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
												FROM [tblOwner] [o] WITH (NOLOCK)
												INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
												WHERE [oa].[AppID] = [ca].[AppID]
												ORDER BY [oa].[OrderOfEntry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767) 
								, [ca].[CaseType] AS Ca_CaseType, [ca].[Fildate] AS Ca_FilDate, [ca].[Issdate] AS Ca_IssDate, [ca].[Expdate] AS Ca_ExpDate
								, [ca].[AppNumber] AS Ca_AppNumber, [ca].[PatNumber] AS Ca_PatNumber
								, case when @IsPatCtryAppTitle_ON = 0 or isnull([i].[InvTitle],'') = isnull([ca].[AppTitle],'') then '' else isnull([ca].[AppTitle],'') end as [Ca_AppTitle]
								, [Ca_AppAbstract]=''	
								, [a].[Agent] AS Ca_Agent, [a].[AgentName] AS Ca_AgentName, [ca].BillingNumber AS Ca_BillingNumber
								, Ca_PatentScore = ca.PatentScore
								, ca.TrackOne AS Ca_TrackOne
								, ca.OtherReferenceNumber AS Ca_OtherReferenceNumber 
								, [Ca_Products] = CASE WHEN @PrintProducts <> 0 THEN
												LEFT(STUFF((SELECT ( '; ' + [pd].[ProductName] )
												FROM [tblPatProduct] [p] WITH (NOLOCK)
												LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId
												WHERE [p].[AppId] = [ca].[AppId]
        										ORDER BY [p].[OrderOfEntry]
        										FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								, [Ca_SubjectMatters] = CASE WHEN @PrintSubjectMatters <> 0 THEN
												LEFT(STUFF((SELECT ( '; ' + [sub].[SubjectMatter] )
												FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK)
												WHERE [sub].[AppId] = [ca].[AppId]
        										ORDER BY [sub].[OrderOfEntry]
        										FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								, [Ca_Inventors] = CASE WHEN @PrintInventors <> 0 Then--and @InventorOnCtryApp <> 0 THEN
												isnull(LEFT(STUFF((SELECT ( '; ' + isnull([ir].[Inventor],'') )
												FROM [tblPatInventor] [ir] WITH (NOLOCK)
												INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
												WHERE [il].[AppId] = [ca].[AppId]
												and not exists(select [iinv].[InventorId] 
												from [tblPatInventorInv] [iinv] with (nolock)
												where [iinv].[InvId] = [ca].[InvId] and [iinv].[InventorId] = [il].[InventorId])
												 ORDER BY [il].[OrderOfEntry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') 
												ELSE '' END
								, [ca].[LastUpdate] AS [Ca_LastUpdate]
								, [Ca_DesCountries] = CASE WHEN @PrintDesCtrys <> 0 THEN 
												LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
												FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
												WHERE [d].[AppId] = [ca].[AppId]
												ORDER BY [d].[DesCountry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								
								, [Ca_ValCountries] = CASE WHEN @PrintValCtrys <> 0 THEN 
												LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
												FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
												WHERE [d].[AppId] = [ca].[AppId] AND GenDate IS NOT NULL AND GenAppId <> 0
												ORDER BY [d].[DesCountry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END

								, [ca].[ApplicationStatusDate] AS Ca_ApplicationStatusDate
								, [t].[FamilyLink] AS Ca_FamilyLink
								, [Ca_AppAssignments] = CASE WHEN @PrintAssignments <> 0 THEN
												LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + [ia].[AssignmentFrom] 
												+@FieldDelimiter+' ' + [ia].[AssignmentTo]
												+@FieldDelimiter+' ' + replace(left(convert(varchar, [ia].[AssignmentDate], @dateformat), 11),' ', '-')
												+@FieldDelimiter+' ' + isnull([ia].[Reel],'')
												+@FieldDelimiter+' ' + isnull([ia].[Frame],'')
												+@FieldDelimiter+' ' + isnull([ia].[AssignmentStatus],'')
												)
												FROM [tblPatAssignmentHistory] [ia] WITH (NOLOCK)
												WHERE [ia].[AppId] = [ca].[AppId]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
								, [Ca_RelatedCases] = CASE WHEN @PrintRelatedCases <> 0 THEN
												LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([rc].[Rel_CaseNumber],'')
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
												SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [r].[AppId] AS [Rel_AppID]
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
								, [Ca_Licenses] = CASE WHEN @PrintLicensee <> 0 THEN
												LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL(lic.Lic_Licensor,'')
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
								FROM @t [t]
								INNER JOIN [vwPatCountryApplicationWithScore] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
								inner join [tblPatInvention] [i] with (nolock) on [ca].[InvId] = [i].[InvId] 
								INNER JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
								LEFT JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
								LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ca].AgentID = [a].[AgentID]
								) AS ca
								WHERE ca.Ca_InvID = i.InvId
        						FOR XML PATH( '' )), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Abstracts] = CASE WHEN @PrintAbstract<>0 AND @ElementOutput = 1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(abst.Abs_Language,'')
								+@FieldDelimiter+' '+ISNULL(abst.Abs_Abstract,'') 
								)
								FROM ( 
								Select distinct [a].[InvId] AS Abs_InvID, [a].[Language] AS Abs_Language, [a].[Abstract] AS Abs_Abstract
								From @t [t] 
								inner Join [tblPatAbstract] [a] WITH (NOLOCK) ON [a].[InvId] = [t].[InvId]	
								) AS abst
								WHERE abst.Abs_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[InvId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_Priorities] = CASE WHEN @PrintPriority <> 0 AND @ElementOutput = 1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(pri.Pri_Country,'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_CountryName,'')
								+@FieldDelimiter+' '+ISNULL(pri.Pri_CaseType,'')
								+@FieldDelimiter+' '+ ISNULL(pri.Pri_AppNumber,'') 
								+@FieldDelimiter+' '+ISNULL(FORMAT(pri.Pri_FilDate,@SettingDateFormat,@SettingLanguageCode),'')
								)
								FROM ( 
								SELECT DISTINCT [p].[InvId] AS Pri_InvID, [p].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, [p].[CaseType] AS Pri_CaseType, [p].[AppNumber] AS Pri_AppNumber, [p].[FilDate] AS Pri_FilDate
								FROM @t [t] 
								INNER JOIN [tblPatPriority] [p] WITH (NOLOCK) ON [p].[InvId] = [t].[InvId]
								LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [p].[Country] = [c].[Country]
								) AS pri
								WHERE pri.Pri_InvID = i.[InvId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Inv_RelatedMatters] = CASE WHEN @PrintRelatedMatter <> 0 AND @ElementOutput = 1 THEN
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
								FROM [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK)
								INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
								ORDER BY [m].[CaseNumber], [m].[SubCase]
								) AS rm 
								WHERE rm.RelMat_CaseNumber = [i].[CaseNumber] and rm.RelMat_AppID is null
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	INTO #MainTable
	FROM [tblPatInvention] [i] WITH (NOLOCK) 
	INNER JOIN (SELECT DISTINCT InvId FROM @t) [t] ON [t].[InvId] = [i].[InvId]
	LEFT JOIN [tblClient] [cl] WITH (NOLOCK) ON [i].[ClientID] = [cl].[ClientID]
	LEFT JOIN [tblAttorney] [a1] WITH (NOLOCK) ON [i].[Attorney1ID] = [a1].[AttorneyID]
	LEFT JOIN [tblAttorney] [a2] WITH (NOLOCK) ON [i].[Attorney2ID] = [a2].[AttorneyID]
	LEFT JOIN [tblAttorney] [a3] WITH (NOLOCK) ON [i].[Attorney3ID] = [a3].[AttorneyID]
	LEFT JOIN [tblAttorney] [a4] WITH (NOLOCK) ON [i].[Attorney4ID] = [a4].[AttorneyID]
	LEFT JOIN [tblAttorney] [a5] WITH (NOLOCK) ON [i].[Attorney5ID] = [a5].[AttorneyID]
	LEFT JOIN (SELECT [InvId], [Inventor] FROM [tblPatInventorInv] [invtrinv] WITH (NOLOCK) 
				INNER JOIN [tblPatInventor] [invtr] WITH (NOLOCK) ON [invtrinv].[InventorID] = [invtr].[InventorID]
				WHERE @SortOrder = 3) AS [invtrsinv] ON [i].[invid] = [invtrsinv].[invid]
	LEFT JOIN (SELECT [InvId], [OwnerName] FROM [tblPatOwnerInv] [owinv] WITH (NOLOCK) 
				INNER JOIN [tblOwner] [o] WITH (NOLOCK) ON [owinv].[OwnerID] = [o].[OwnerID]
				WHERE @SortOrder = 4) AS [owinv] ON [i].[invid] = [owinv].[invid]
	CROSS APPLY ( 
		VALUES(
			CASE 
				WHEN @SortOrder = 1 THEN null
				WHEN @SortOrder = 2 THEN ISNULL([cl].[ClientName], '')
				WHEN @SortOrder = 3 THEN ISNULL([invtrsinv].[Inventor], '')
				WHEN @SortOrder = 4 THEN ISNULL([owinv].[OwnerName],'')
			END	
			)
				) AS inv(SortOrder)
	CROSS APPLY
		(VALUES
		(
		CASE WHEN ISNULL([i].[FamilyNumber],'') = '' THEN '|' + cast([i].[InvId] AS VARCHAR) + '|'
		ELSE [i].[FamilyNumber]
		END
		)
		) AS f([FamilyLink])
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [i].[RespOffice] In (Select RespOffice From @RespOfficeFilterP where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)

select DATA_InvID = CASE WHEN Ca_InvID IS NOT null THEN Ca_InvID
					 WHEN Pri_InvID IS NOT null THEN Pri_InvID 
					 WHEN Abs_InvID IS NOT null THEN Abs_InvID
					 WHEN RelMat_InvId IS NOT null THEN RelMat_InvId
					 WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * 
	INTO #SubTable
	from

	(SELECT [t].[InvId] AS Ca_InvID
		, [Ca_CaseNumberCountry] = case when @PrintEntireFamily <> 0 then [ca].[CaseNumber] + ', ' else '' end + [ca].[Country]
		, [ca].[CaseNumber] AS Ca_CaseNumber
	    , [ca].[AppId] AS Ca_AppID, [ca].[Country] AS Ca_Country, [c].[CountryName] AS Ca_CountryName, [ca].[Subcase] AS Ca_Subcase
		, [ca].[ApplicationStatus] AS Ca_ApplicationStatus, [as].[ActiveSwitch] AS Ca_ActiveSwitch
		, [Ca_OwnerNames] = 
						   LEFT(STUFF((SELECT ( '; ' + [o].[OwnerName] )
                           FROM [tblOwner] [o] WITH (NOLOCK)
                           INNER JOIN [tblPatOwnerApp] [oa] WITH (NOLOCK) ON [o].[OwnerID] = [oa].[OwnerID] 
                           WHERE [oa].[AppID] = [ca].[AppID]
                           ORDER BY [oa].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
		, [ca].[CaseType] AS Ca_CaseType, [ca].[Fildate] AS Ca_FilDate, [ca].[Issdate] AS Ca_IssDate, [ca].[Expdate] AS Ca_ExpDate
        , [ca].[AppNumber] AS Ca_AppNumber, [ca].[PatNumber] AS Ca_PatNumber
        , case when @IsPatCtryAppTitle_ON = 0 or isnull([i].[InvTitle],'') = isnull([ca].[AppTitle],'') then '' else isnull([ca].[AppTitle],'') end as [Ca_AppTitle]
        , [Ca_AppAbstract]=''	
		, [a].[Agent] AS Ca_Agent, [a].[AgentName] AS Ca_AgentName, [ca].BillingNumber AS Ca_BillingNumber
		, Ca_PatentScore = ca.PatentScore
		, ca.TrackOne AS Ca_TrackOne
		, ca.OtherReferenceNumber AS Ca_OtherReferenceNumber 
		, [Ca_Products] = CASE WHEN @PrintProducts <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [pd].[ProductName] )
							FROM [tblPatProduct] [p] WITH (NOLOCK)
							LEFT JOIN [tblPrdProduct] [pd] WITH (NOLOCK) ON [p].ProductId = [pd].ProductId
							WHERE [p].[AppId] = [ca].[AppId]
        					ORDER BY [p].[OrderOfEntry]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
		, [Ca_SubjectMatters] = CASE WHEN @PrintSubjectMatters <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [sub].[SubjectMatter] )
							FROM [tblPatSubjectMatter] [sub] WITH (NOLOCK)
							WHERE [sub].[AppId] = [ca].[AppId]
        					ORDER BY [sub].[OrderOfEntry]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
		, [Ca_Inventors] = CASE WHEN @PrintInventors <> 0 Then--and @InventorOnCtryApp <> 0 THEN
						   isnull(LEFT(STUFF((SELECT ( '; ' + isnull([ir].[Inventor],'') )
                           FROM [tblPatInventor] [ir] WITH (NOLOCK)
                           INNER JOIN [tblPatInventorApp] [il] WITH (NOLOCK) ON [ir].[InventorId] = [il].[InventorId] 
                           WHERE [il].[AppId] = [ca].[AppId]
								and not exists(select [iinv].[InventorId] 
												from [tblPatInventorInv] [iinv] with (nolock)
												where [iinv].[InvId] = [ca].[InvId] and [iinv].[InventorId] = [il].[InventorId])
                           ORDER BY [il].[OrderOfEntry]
                           FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767), '') 
                          ELSE '' END
		, [ca].[LastUpdate] AS [Ca_LastUpdate]
		, [Ca_DesCountries] = CASE WHEN @PrintDesCtrys <> 0 THEN 
							LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
									FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
									WHERE [d].[AppId] = [ca].[AppId]
									ORDER BY [d].[DesCountry]
									FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Ca_ValCountries] = CASE WHEN @PrintValCtrys <> 0 THEN 
												LEFT(STUFF( (SELECT ('; ' + [d].[DesCountry])
												FROM [tblPatDesignatedCountry] [d] WITH (NOLOCK)
												WHERE [d].[AppId] = [ca].[AppId] AND GenDate IS NOT NULL AND GenAppId <> 0
												ORDER BY [d].[DesCountry]
												FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
												ELSE '' END
		, [ca].[ApplicationStatusDate] AS Ca_ApplicationStatusDate
		, [t].[FamilyLink] AS Ca_FamilyLink
		, [Ca_AppAssignments] = CASE WHEN @PrintAssignments <> 0 THEN
			   LEFT(STUFF((SELECT ( @RecordDelimiter + char(10) + [ia].[AssignmentFrom] 
							+@FieldDelimiter+' ' + [ia].[AssignmentTo]
							+@FieldDelimiter+' ' + replace(left(convert(varchar, [ia].[AssignmentDate], @dateformat), 11),' ', '-')
							+@FieldDelimiter+' ' + isnull([ia].[Reel],'')
							+@FieldDelimiter+' ' + isnull([ia].[Frame],'')
							+@FieldDelimiter+' ' + isnull([ia].[AssignmentStatus],'')
							)
			   FROM [tblPatAssignmentHistory] [ia] WITH (NOLOCK)
			   WHERE [ia].[AppId] = [ca].[AppId]
			   FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
			  ELSE '' END
		, [Ca_RelatedCases] = CASE WHEN @PrintRelatedCases <> 0 THEN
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
								SELECT [r].[RelatedCasesID] AS Rel_RelatedCasesID, [r].[AppId] AS [Rel_AppID]
								, [r].[RelatedCaseNumber] AS [Rel_CaseNumber]
								, [RelatedCountry] AS [Rel_Country]
								, [r].[RelatedSubCase] AS [Rel_SubCase]
								, [r].[RelatedCaseType] AS [Rel_CaseType]
								, [r].[RelatedStatus] AS [Rel_ApplicationStatus]
								, [r].[RelatedPatNumber] AS [Rel_PatNumber]
								, [r].[RelatedIssDate] AS [Rel_IssDate]
								, [r].[RelationshipType] AS [Rel_RelationshipType]
								, [r].[Remarks] AS [Rel_Remarks]
								FROM vwPatRelatedCasesUnion r WITH (NOLOCK)
								) AS rc 
								WHERE [rc].[Rel_AppID] = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Ca_Licenses] = CASE WHEN @PrintLicensee <> 0 THEN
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
								from [dbo].[tblPatLicensee] [l] WITH (NOLOCK)
								) AS lic 
								WHERE lic.Lic_AppID = [ca].[AppId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, ROW_NUMBER() OVER(PARTITION BY [t].[InvId] ORDER BY [ca].[CaseNumber],[ca].[Country],[ca].[Subcase]) AS Ca_OrderOfEntry 
	FROM @t [t]
	INNER JOIN [vwPatCountryApplicationWithScore] [ca] WITH (NOLOCK) ON [ca].[AppId] = [t].[AppId]
	inner join [tblPatInvention] [i] with (nolock) on [ca].[InvId] = [i].[InvId] 
	INNER JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [ca].[Country] = [c].[Country]
	LEFT JOIN [tblPatApplicationStatus] [as] WITH (NOLOCK) ON [ca].[ApplicationStatus] = [as].[ApplicationStatus]
	LEFT JOIN [tblAgent] [a] WITH (NOLOCK) ON [ca].AgentID = [a].[AgentID]
	WHERE (@PrintCtryApp <>0) AND (@ElementOutput <> 1 OR @SplitApplicationFields=1)	
	) AS CountryApplication

	full outer join
	
	-- 1 tblPatPriorityInv
	(SELECT DISTINCT [p].[InvId] AS Pri_InvID, [p].[Country] AS Pri_Country, [c].[CountryName] AS Pri_CountryName, 
	[p].[CaseType] AS Pri_CaseType, [p].[AppNumber] AS Pri_AppNumber, [p].[FilDate] AS Pri_FilDate
	, ROW_NUMBER() OVER(PARTITION BY [p].[InvId] ORDER BY [p].[FilDate] ASC) AS Pri_OrderOfEntry 
	FROM (SELECT DISTINCT InvId FROM @t) [t]
	INNER JOIN [tblPatPriority] [p] WITH (NOLOCK) ON [p].[InvId] = [t].[InvId]
	LEFT JOIN [tblPatCountry] [c] WITH (NOLOCK) ON [p].[Country] = [c].[Country]
	WHERE (@PrintPriority <> 0)  AND @ElementOutput <> 1
	) AS PatPriority

	ON 1=0
	full outer join

	-- Abstract
	(Select DISTINCT [a].[InvId] AS Abs_InvID, [a].[Language] AS Abs_Language, [a].[Abstract] AS Abs_Abstract
	, ROW_NUMBER() OVER(PARTITION BY [a].[InvId] ORDER BY OrderOfEntry ASC) AS Abs_OrderOfEntry
	From (SELECT DISTINCT InvId FROM @t) [t] 
	inner Join [tblPatAbstract] [a] WITH (NOLOCK) ON [a].[InvId] = [t].[InvId]	
	WHERE (@PrintAbstract <> 0) AND @ElementOutput <> 1
	) as Abstract

	ON 1=0
	full outer join

	-- RelatedMatters
	(SELECT TOP 100 PERCENT 
								CASE [m].[SubCase] 
								WHEN '' THEN [m].[CaseNumber] 
								ELSE [m].[CaseNumber] + '/' + [m].[SubCase] 
								END AS [RelMat_CaseNumberSubCase]
								, [m].[MatterType] AS RelMat_MatterType, [m].[MatterTitle] AS RelMat_MatterTitle, [mp].[MatId] AS RelMat_MatID, [mp].[AppID] AS RelMat_AppID, i.InvId AS RelMat_InvId
								, [mp].[CaseNumber] AS RelMat_CaseNumber, [mp].[Country] AS RelMat_Country, [mp].[SubCase] AS RelMat_SubCase
								, ROW_NUMBER() OVER(PARTITION BY [i].[InvId] ORDER BY m.CaseNumber, m.SubCase ASC) AS RelMat_OrderOfEntry
								FROM (select distinct InvId from @t ) [t]
								INNER JOIN tblPatInvention [i] ON t.InvId = i.InvId
								INNER JOIN [dbo].[tblGMMatterPatent] [mp] WITH (NOLOCK) ON [mp].[CaseNumber] = [i].[CaseNumber] and mp.AppID is null
								INNER JOIN [dbo].[tblGMMatter] [m] WITH (NOLOCK) ON [m].[MatId] = [mp].[MatId]
	WHERE (@PrintRelatedMatter <> 0) AND @ElementOutput <> 1
	) as RelatedMatters

	ON 1=0
	full outer join

	-- 2 Images
	(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as Img_OrderOfEntry, t.InvId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM (select distinct InvId from @t) [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND (@SplitApplicationFields = 0 OR @ElementOutput <> 1)
		) AS Images
			ON 1=0
	ORDER BY DATA_InvID, Ca_InvID desc, Abs_InvID desc, Pri_InvID desc, RelMat_InvId desc, Img_LinkId desc
				, Ca_OrderOfEntry, Abs_OrderOfEntry, Pri_OrderOfEntry, RelMat_OrderOfEntry, Img_OrderOfEntry option(force order)


	select COUNT([Inv_InvID]) OVER (PARTITION BY [Inv_SortOrder], [Inv_InvID]) AS DATA_MaxOrderOfEntry, 
	ROW_NUMBER() OVER(PARTITION BY [Inv_SortOrder], [Inv_InvID] ORDER BY MainTable.Inv_SortOrder
				, MainTable.Inv_CaseNumber
				) AS DATA_OrderOfEntry, 
	* 
	FROM
	#MainTable AS MainTable
	LEFT JOIN
	(select top 100 PERCENT * from #SubTable 
	ORDER BY DATA_InvID, Ca_InvID desc, Abs_InvID desc, Pri_InvID desc, RelMat_InvId desc, Img_LinkId desc
				, Ca_OrderOfEntry, Abs_OrderOfEntry, Pri_OrderOfEntry, RelMat_OrderOfEntry, Img_OrderOfEntry)
	AS SubTable
	ON MainTable.Inv_InvID = SubTable.Data_InvID
	
	LEFT JOIN
		(SELECT distinct Img_ImageFile_CA = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle_CA = doc.DocName
			, ROW_NUMBER() over (partition by t.InvId order by fl.FileId) as Img_OrderOfEntry_CA, t.InvId AS Img_LinkId_CA
			,fl.DriveItemId AS Img_DriveItemId_CA, fl.UserFileName AS Img_UserFileName_CA
			FROM (select distinct InvId from @t) [t]
			INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='InvId' AND fd.DataKeyValue=t.InvId
			INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
			INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
			WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0 AND @SplitApplicationFields = 1 AND @ElementOutput = 1
			) AS Images
		ON Inv_InvID = Images.[Img_LinkId_CA]
		order by MainTable.Inv_SortOrder
				, MainTable.Inv_CaseNumber, DATA_OrderOfEntry
	GO
/* ethan 20240327 end */


/* yi 20240327 */
/****** Object:  View [dbo].[_let_sys_AgentTmk_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  agentTmk

CREATE OR ALTER VIEW [dbo].[_let_sys_AgentTmk_ContactInfo]
As
SELECT        agtContact.AgentID, agtContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, contact.ContactTitle,
                          contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, contact.PhoneNumber, 
                         contact.FaxNumber, contact.MobileNumber, contact.EMail, agtContact.GenAllLetters, agtContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, '') + IsNull(City, '') 
                         + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblAgentContact AS agtContact WITH (NoLock) ON contact.ContactID = agtContact.ContactID LEFT OUTER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (agtContact.GenAllLetters = 1) OR
                         (agtContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_AgentTmk_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-----
CREATE OR ALTER VIEW [dbo].[_let_sys_AgentTmk_Contact] 
As
SELECT        'G' AS EntityType, agt.AgentID AS EntityId, agt.Agent AS EntityCode, agt.AgentName AS EntityName, agt.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, CASE ISNULL(contactInfo.ContactGreeting, '') WHEN '' THEN agt.Greeting ELSE contactInfo.ContactGreeting END AS ContactGreeting, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN agt.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.City ELSE contactInfo.City END AS ContactCity, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.State ELSE contactInfo.State END AS ContactState, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN agt.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, 
                         CASE IsNull(ContactHasFax, 0) WHEN 0 THEN agt.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) 
                         WHEN 0 THEN agt.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN agt.Email ELSE contactInfo.Email END AS ContactEmail, 
                         ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblAgent AS agt WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON agt.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_AgentTmk_ContactInfo AS contactInfo ON agt.AgentID = contactInfo.AgentID
GO
/****** Object:  View [dbo].[_let_sys_AgentTmk]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-----
CREATE OR ALTER VIEW [dbo].[_let_sys_AgentTmk]
As
SELECT        agentContact.EntityType, agentContact.EntityId, agentContact.EntityCode, agentContact.EntityName, agentContact.EntityIsActive, agentContact.ContactId, agentContact.Contact, agentContact.ContactName, agentContact.ContactLastName, 
                         agentContact.ContactFirstName, agentContact.ContactMiddleInitial, agentContact.ContactTitle, agentContact.ContactGreeting, dbo.fnLet_ConcatAddress(agentContact.ContactAddress1, agentContact.ContactAddress2, 
                         agentContact.ContactAddress3, agentContact.ContactAddress4, DEFAULT) AS ContactAddress, agentContact.ContactAddress1, agentContact.ContactAddress2, agentContact.ContactAddress3, agentContact.ContactAddress4, 
                         agentContact.ContactCity, agentContact.ContactZipCode, agentContact.ContactState, agentContact.ContactCountry, agentContact.ContactCountryName, agentContact.ContactPhoneNumber, agentContact.ContactFaxNumber, 
                         agentContact.ContactMobileNumber, agentContact.ContactEmail, agentContact.GenAllLetters, agentContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_AgentTmk_Contact AS agentContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON agentContact.EntityType = entitySetting.EntityType AND agentContact.EntityId = entitySetting.EntityId AND agentContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainTmk AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN agentContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (agentContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN agentContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (agentContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_ClientTmk_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  clientTmk
CREATE OR ALTER VIEW [dbo].[_let_sys_ClientTmk_ContactInfo]
As
SELECT        cltContact.ClientID, cltContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, contact.ContactTitle, 
                         contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, contact.PhoneNumber, 
                         contact.FaxNumber, contact.MobileNumber, contact.EMail, cltContact.GenAllLetters, cltContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, '') + IsNull(City, '') 
                         + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblClientContact AS cltContact WITH (NoLock) ON contact.ContactID = cltContact.ContactID LEFT OUTER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (cltContact.GenAllLetters = 1) OR
                         (cltContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_ClientTmk_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-----
CREATE OR ALTER VIEW [dbo].[_let_sys_ClientTmk_Contact] 
As
SELECT        'C' AS EntityType, clt.ClientID AS EntityId, clt.Client AS EntityCode, clt.ClientName AS EntityName, clt.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, contactInfo.ContactGreeting, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.City ELSE contactInfo.City END AS ContactCity, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.State ELSE contactInfo.State END AS ContactState, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, 
                         CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN clt.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, CASE IsNull(ContactHasFax, 0) 
                         WHEN 0 THEN clt.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) WHEN 0 THEN clt.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, 
                         CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN clt.Email ELSE contactInfo.Email END AS ContactEmail, ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblClient AS clt WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON clt.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_ClientTmk_ContactInfo AS contactInfo ON clt.ClientID = contactInfo.ClientID
GO
/****** Object:  View [dbo].[_let_sys_ClientTmk]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-----
CREATE OR ALTER VIEW [dbo].[_let_sys_ClientTmk]
As
SELECT        clientContact.EntityType, clientContact.EntityId, clientContact.EntityCode, clientContact.EntityName, clientContact.EntityIsActive, clientContact.ContactId, clientContact.Contact, clientContact.ContactName, clientContact.ContactLastName, 
                         clientContact.ContactFirstName, clientContact.ContactMiddleInitial, clientContact.ContactTitle, clientContact.ContactGreeting, dbo.fnLet_ConcatAddress(clientContact.ContactAddress1, clientContact.ContactAddress2, 
                         clientContact.ContactAddress3, clientContact.ContactAddress4, DEFAULT) AS ContactAddress, clientContact.ContactAddress1, clientContact.ContactAddress2, clientContact.ContactAddress3, clientContact.ContactAddress4, 
                         clientContact.ContactCity, clientContact.ContactZipCode, clientContact.ContactState, clientContact.ContactCountry, clientContact.ContactCountryName, clientContact.ContactPhoneNumber, clientContact.ContactFaxNumber, 
                         clientContact.ContactMobileNumber, clientContact.ContactEmail, clientContact.GenAllLetters, clientContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_ClientTmk_Contact AS clientContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON clientContact.EntityType = entitySetting.EntityType AND clientContact.EntityId = entitySetting.EntityId AND clientContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainTmk AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN clientContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (clientContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN clientContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (clientContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_OwnerTmk_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  ownerTmk
CREATE OR ALTER VIEW [dbo].[_let_sys_OwnerTmk_ContactInfo]
As
SELECT        owContact.OwnerID, owContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, 
                         contact.ContactTitle, contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, 
                         contact.PhoneNumber, contact.FaxNumber, contact.MobileNumber, contact.EMail, owContact.GenAllLetters, owContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, 
                         '') + IsNull(City, '') + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblOwnerContact AS owContact WITH (NoLock) ON contact.ContactID = owContact.ContactID LEFT OUTER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (owContact.GenAllLetters = 1) OR
                         (owContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_OwnerTmk_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-----
CREATE OR ALTER VIEW [dbo].[_let_sys_OwnerTmk_Contact]
As
SELECT        'O' AS EntityType, ow.OwnerID AS EntityId, ow.Owner AS EntityCode, ow.OwnerName AS EntityName, ow.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, CASE ISNULL(contactInfo.ContactGreeting, '') WHEN '' THEN ow.Greeting ELSE contactInfo.ContactGreeting END AS ContactGreeting, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ow.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.City ELSE contactInfo.City END AS ContactCity, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.State ELSE contactInfo.State END AS ContactState, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN ow.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, 
                         CASE IsNull(ContactHasFax, 0) WHEN 0 THEN ow.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) 
                         WHEN 0 THEN ow.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN ow.Email ELSE contactInfo.Email END AS ContactEmail, 
                         ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblOwner AS ow WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblTmkCountry AS ctry WITH (NoLock) ON ow.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_OwnerTmk_ContactInfo AS contactInfo ON ow.OwnerID = contactInfo.OwnerID
GO
/****** Object:  View [dbo].[_let_sys_OwnerTmk]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-----
CREATE OR ALTER VIEW [dbo].[_let_sys_OwnerTmk]
As
SELECT        ownerContact.EntityType, ownerContact.EntityId, ownerContact.EntityCode, ownerContact.EntityName, ownerContact.EntityIsActive, ownerContact.ContactId, ownerContact.Contact, ownerContact.ContactName, ownerContact.ContactLastName, 
                         ownerContact.ContactFirstName, ownerContact.ContactMiddleInitial, ownerContact.ContactTitle, ownerContact.ContactGreeting, dbo.fnLet_ConcatAddress(ownerContact.ContactAddress1, ownerContact.ContactAddress2, 
                         ownerContact.ContactAddress3, ownerContact.ContactAddress4, DEFAULT) AS ContactAddress, ownerContact.ContactAddress1, ownerContact.ContactAddress2, ownerContact.ContactAddress3, ownerContact.ContactAddress4, 
                         ownerContact.ContactCity, ownerContact.ContactZipCode, ownerContact.ContactState, ownerContact.ContactCountry, ownerContact.ContactCountryName, ownerContact.ContactPhoneNumber, ownerContact.ContactFaxNumber, 
                         ownerContact.ContactMobileNumber, ownerContact.ContactEmail, ownerContact.GenAllLetters, ownerContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_OwnerTmk_Contact AS ownerContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON ownerContact.EntityType = entitySetting.EntityType AND ownerContact.EntityId = entitySetting.EntityId AND ownerContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainTmk AS sysMain
WHERE        (ownerContact.GenAllLetters = 1) AND (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN ownerContact.contactSendAs ELSE entitySetting.SendAs END = 'T') OR
                         (ownerContact.GenAllLetters = 2) AND (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN ownerContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_ClientPat_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_ClientPat_ContactInfo]
AS
SELECT        cltContact.ClientID, cltContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, contact.ContactTitle, 
                         contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, contact.PhoneNumber, 
                         contact.FaxNumber, contact.MobileNumber, contact.EMail, cltContact.GenAllLetters, cltContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, '') + IsNull(City, '') 
                         + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblClientContact AS cltContact WITH (NoLock) ON contact.ContactID = cltContact.ContactID LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (cltContact.GenAllLetters = 1) OR
                         (cltContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_ClientPat_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_ClientPat_Contact]
As
SELECT        'C' AS EntityType, clt.ClientID AS EntityId, clt.Client AS EntityCode, clt.ClientName AS EntityName, clt.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, contactInfo.ContactGreeting, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, CASE IsNull(ContactHasAddress, 
                         0) WHEN 0 THEN clt.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.City ELSE contactInfo.City END AS ContactCity, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.State ELSE contactInfo.State END AS ContactState, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Country ELSE contactInfo.Country END AS ContactCountry, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, CASE IsNull(ContactHasPhone, 0) 
                         WHEN 0 THEN clt.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, CASE IsNull(ContactHasFax, 0) WHEN 0 THEN clt.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, 
                         CASE IsNull(ContactHasMobile, 0) WHEN 0 THEN clt.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, CASE IsNull(ContactHasEmail, 0) 
                         WHEN 0 THEN clt.Email ELSE contactInfo.Email END AS ContactEmail, ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblClient AS clt WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON clt.Country = ctry.Country LEFT OUTER JOIN
                         dbo.[_let_sys_ClientPat_ContactInfo] AS contactInfo ON clt.ClientID = contactInfo.ClientID
GO
/****** Object:  View [dbo].[_let_sys_ClientPat]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_ClientPat]
As
SELECT        clientContact.EntityType, clientContact.EntityId, clientContact.EntityCode, clientContact.EntityName, clientContact.EntityIsActive, clientContact.ContactId, clientContact.Contact, clientContact.ContactName, clientContact.ContactLastName, clientContact.ContactFirstName, 
                         clientContact.ContactMiddleInitial, clientContact.ContactTitle, clientContact.ContactGreeting, dbo.fnLet_ConcatAddress(clientContact.ContactAddress1, clientContact.ContactAddress2, clientContact.ContactAddress3, 
                         clientContact.ContactAddress4, DEFAULT) AS ContactAddress, clientContact.ContactAddress1, clientContact.ContactAddress2, clientContact.ContactAddress3, clientContact.ContactAddress4, clientContact.ContactCity, 
                         clientContact.ContactZipCode, clientContact.ContactState, clientContact.ContactCountry, clientContact.ContactCountryName, clientContact.ContactPhoneNumber, clientContact.ContactFaxNumber, 
                         clientContact.ContactMobileNumber, clientContact.ContactEmail, clientContact.GenAllLetters, clientContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId 
FROM            dbo._let_sys_ClientPat_Contact AS clientContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON clientContact.EntityType = entitySetting.EntityType AND clientContact.EntityId = entitySetting.EntityId AND clientContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainPat AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN clientContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (clientContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN clientContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (clientContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_AgentGM_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  agentGM
CREATE OR ALTER VIEW [dbo].[_let_sys_AgentGM_ContactInfo]
As
SELECT        agtContact.AgentID, agtContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, contact.ContactTitle,
                          contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, contact.PhoneNumber, 
                         contact.FaxNumber, contact.MobileNumber, contact.EMail, agtContact.GenAllLetters, agtContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, '') + IsNull(City, '') 
                         + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblAgentContact AS agtContact WITH (NoLock) ON contact.ContactID = agtContact.ContactID LEFT OUTER JOIN
                         dbo.tblGMCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (agtContact.GenAllLetters = 1) OR
                         (agtContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_AgentGM_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO

-----
CREATE OR ALTER VIEW [dbo].[_let_sys_AgentGM_Contact] 
As
SELECT        'G' AS EntityType, agt.AgentID AS EntityId, agt.Agent AS EntityCode, agt.AgentName AS EntityName, agt.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, CASE ISNULL(contactInfo.ContactGreeting, '') WHEN '' THEN agt.Greeting ELSE contactInfo.ContactGreeting END AS ContactGreeting, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN agt.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.City ELSE contactInfo.City END AS ContactCity, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.State ELSE contactInfo.State END AS ContactState, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN agt.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, 
                         CASE IsNull(ContactHasFax, 0) WHEN 0 THEN agt.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) 
                         WHEN 0 THEN agt.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN agt.Email ELSE contactInfo.Email END AS ContactEmail, 
                         ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblAgent AS agt WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblGMCountry AS ctry WITH (NoLock) ON agt.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_AgentGM_ContactInfo AS contactInfo ON agt.AgentID = contactInfo.AgentID
GO
/****** Object:  View [dbo].[_let_sys_AgentGM]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO

-----
CREATE OR ALTER VIEW [dbo].[_let_sys_AgentGM]
As
SELECT        agentContact.EntityType, agentContact.EntityId, agentContact.EntityCode, agentContact.EntityName, agentContact.EntityIsActive, agentContact.ContactId, agentContact.Contact, agentContact.ContactName, agentContact.ContactLastName, 
                         agentContact.ContactFirstName, agentContact.ContactMiddleInitial, agentContact.ContactTitle, agentContact.ContactGreeting, dbo.fnLet_ConcatAddress(agentContact.ContactAddress1, agentContact.ContactAddress2, 
                         agentContact.ContactAddress3, agentContact.ContactAddress4, DEFAULT) AS ContactAddress, agentContact.ContactAddress1, agentContact.ContactAddress2, agentContact.ContactAddress3, agentContact.ContactAddress4, 
                         agentContact.ContactCity, agentContact.ContactZipCode, agentContact.ContactState, agentContact.ContactCountry, agentContact.ContactCountryName, agentContact.ContactPhoneNumber, agentContact.ContactFaxNumber, 
                         agentContact.ContactMobileNumber, agentContact.ContactEmail, agentContact.GenAllLetters, agentContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_AgentGM_Contact AS agentContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON agentContact.EntityType = entitySetting.EntityType AND agentContact.EntityId = entitySetting.EntityId AND agentContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainGM AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN agentContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (agentContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN agentContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (agentContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_AgentPat_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_AgentPat_ContactInfo]
AS
SELECT        agtContact.AgentID, agtContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, contact.ContactTitle,
                          contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, contact.PhoneNumber, 
                         contact.FaxNumber, contact.MobileNumber, contact.EMail, agtContact.GenAllLetters, agtContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, '') + IsNull(City, '') 
                         + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblAgentContact AS agtContact WITH (NoLock) ON contact.ContactID = agtContact.ContactID LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (agtContact.GenAllLetters = 1) OR
                         (agtContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_AgentPat_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_AgentPat_Contact]
As
SELECT        'G' AS EntityType, agt.AgentID AS EntityId, agt.Agent AS EntityCode, agt.AgentName AS EntityName, agt.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, CASE ISNULL(contactInfo.ContactGreeting, '') WHEN '' THEN agt.Greeting ELSE contactInfo.ContactGreeting END AS ContactGreeting, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN agt.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.City ELSE contactInfo.City END AS ContactCity, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.State ELSE contactInfo.State END AS ContactState, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN agt.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN agt.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, 
                         CASE IsNull(ContactHasFax, 0) WHEN 0 THEN agt.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) 
                         WHEN 0 THEN agt.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN agt.Email ELSE contactInfo.Email END AS ContactEmail, 
                         ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblAgent AS agt WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON agt.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_AgentPat_ContactInfo AS contactInfo ON agt.AgentID = contactInfo.AgentID
GO
/****** Object:  View [dbo].[_let_sys_AgentPat]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_AgentPat]
As
SELECT        agentContact.EntityType, agentContact.EntityId, agentContact.EntityCode, agentContact.EntityName, agentContact.EntityIsActive, agentContact.ContactId, agentContact.Contact, agentContact.ContactName, agentContact.ContactLastName, agentContact.ContactFirstName, 
                         agentContact.ContactMiddleInitial, agentContact.ContactTitle, agentContact.ContactGreeting, dbo.fnLet_ConcatAddress(agentContact.ContactAddress1, agentContact.ContactAddress2, agentContact.ContactAddress3, 
                         agentContact.ContactAddress4, DEFAULT) AS ContactAddress, agentContact.ContactAddress1, agentContact.ContactAddress2, agentContact.ContactAddress3, agentContact.ContactAddress4, agentContact.ContactCity, 
                         agentContact.ContactZipCode, agentContact.ContactState, agentContact.ContactCountry, agentContact.ContactCountryName, agentContact.ContactPhoneNumber, agentContact.ContactFaxNumber, 
                         agentContact.ContactMobileNumber, agentContact.ContactEmail, agentContact.GenAllLetters, agentContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId 
FROM            dbo._let_sys_AgentPat_Contact AS agentContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON agentContact.EntityType = entitySetting.EntityType AND agentContact.EntityId = entitySetting.EntityId AND agentContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainPat AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN agentContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (agentContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN agentContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (agentContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_ClientGM_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  clientGM
CREATE OR ALTER VIEW [dbo].[_let_sys_ClientGM_ContactInfo]
As
SELECT        cltContact.ClientID, cltContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, contact.ContactTitle, 
                         contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, contact.PhoneNumber, 
                         contact.FaxNumber, contact.MobileNumber, contact.EMail, cltContact.GenAllLetters, cltContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, '') + IsNull(City, '') 
                         + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblClientContact AS cltContact WITH (NoLock) ON contact.ContactID = cltContact.ContactID LEFT OUTER JOIN
                         dbo.tblGMCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (cltContact.GenAllLetters = 1) OR
                         (cltContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_ClientGM_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO
-----
CREATE OR ALTER VIEW [dbo].[_let_sys_ClientGM_Contact] 
As
SELECT        'C' AS EntityType, clt.ClientID AS EntityId, clt.Client AS EntityCode, clt.ClientName AS EntityName, clt.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, contactInfo.ContactGreeting, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.City ELSE contactInfo.City END AS ContactCity, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN clt.State ELSE contactInfo.State END AS ContactState, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN clt.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, 
                         CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN clt.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, CASE IsNull(ContactHasFax, 0) 
                         WHEN 0 THEN clt.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) WHEN 0 THEN clt.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, 
                         CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN clt.Email ELSE contactInfo.Email END AS ContactEmail, ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblClient AS clt WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblGMCountry AS ctry WITH (NoLock) ON clt.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_ClientGM_ContactInfo AS contactInfo ON clt.ClientID = contactInfo.ClientID
GO
/****** Object:  View [dbo].[_let_sys_ClientGM]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO
-----
CREATE OR ALTER VIEW [dbo].[_let_sys_ClientGM]
As
SELECT        clientContact.EntityType, clientContact.EntityId, clientContact.EntityCode, clientContact.EntityName, clientContact.EntityIsActive, clientContact.ContactId, clientContact.Contact, clientContact.ContactName, clientContact.ContactLastName, 
                         clientContact.ContactFirstName, clientContact.ContactMiddleInitial, clientContact.ContactTitle, clientContact.ContactGreeting, dbo.fnLet_ConcatAddress(clientContact.ContactAddress1, clientContact.ContactAddress2, 
                         clientContact.ContactAddress3, clientContact.ContactAddress4, DEFAULT) AS ContactAddress, clientContact.ContactAddress1, clientContact.ContactAddress2, clientContact.ContactAddress3, clientContact.ContactAddress4, 
                         clientContact.ContactCity, clientContact.ContactZipCode, clientContact.ContactState, clientContact.ContactCountry, clientContact.ContactCountryName, clientContact.ContactPhoneNumber, clientContact.ContactFaxNumber, 
                         clientContact.ContactMobileNumber, clientContact.ContactEmail, clientContact.GenAllLetters, clientContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_ClientGM_Contact AS clientContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON clientContact.EntityType = entitySetting.EntityType AND clientContact.EntityId = entitySetting.EntityId AND clientContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainGM AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN clientContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (clientContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN clientContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (clientContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_OwnerPat_ContactInfo]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_OwnerPat_ContactInfo]
AS
SELECT        owContact.OwnerID, owContact.ContactID, contact.Contact, contact.ContactName, contact.LastName AS ContactLastName, contact.FirstName AS ContactFirstName, contact.MiddleInitial AS ContactMiddleInitial, 
                         contact.ContactTitle, contact.Greeting AS ContactGreeting, contact.Address1, contact.Address2, contact.Address3, contact.Address4, contact.City, contact.ZipCode, contact.State, contact.Country, ctry.CountryName, 
                         contact.PhoneNumber, contact.FaxNumber, contact.MobileNumber, contact.EMail, owContact.GenAllLetters, owContact.LetterSendAs, CASE WHEN IsNull(Address1, '') + IsNull(Address2, '') + IsNull(Address3, '') + IsNull(Address4, 
                         '') + IsNull(City, '') + IsNull(ZipCode, '') + IsNull(State, '') + IsNull(contact.Country, '') = '' THEN 0 ELSE 1 END AS ContactHasAddress, CASE WHEN IsNull(PhoneNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasPhone, 
                         CASE WHEN IsNull(FaxNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasFax, CASE WHEN IsNull(MobileNumber, '') = '' THEN 0 ELSE 1 END AS ContactHasMobile, CASE WHEN IsNull(Email, '') 
                         = '' THEN 0 ELSE 1 END AS ContactHasEmail, contact.IsActive
FROM            dbo.tblContactPerson AS contact WITH (NoLock) INNER JOIN
                         dbo.tblOwnerContact AS owContact WITH (NoLock) ON contact.ContactID = owContact.ContactID LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON contact.Country = ctry.Country
WHERE        (owContact.GenAllLetters = 1) OR
                         (owContact.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_OwnerPat_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_OwnerPat_Contact]
As
SELECT        'O' AS EntityType, ow.OwnerID AS EntityId, ow.Owner AS EntityCode, ow.OwnerName AS EntityName, ow.IsActive AS EntityIsActive, ISNULL(contactInfo.ContactID, 0) AS ContactId, contactInfo.Contact, contactInfo.ContactName, contactInfo.ContactLastName, 
                         contactInfo.ContactFirstName, contactInfo.ContactMiddleInitial, contactInfo.ContactTitle, CASE ISNULL(contactInfo.ContactGreeting, '') WHEN '' THEN ow.Greeting ELSE contactInfo.ContactGreeting END AS ContactGreeting, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Address1 ELSE contactInfo.Address1 END AS ContactAddress1, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ow.Address2 ELSE contactInfo.Address2 END AS ContactAddress2, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Address3 ELSE contactInfo.Address3 END AS ContactAddress3, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Address4 ELSE contactInfo.Address4 END AS ContactAddress4, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.City ELSE contactInfo.City END AS ContactCity, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.ZipCode ELSE contactInfo.ZipCode END AS ContactZipCode, CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.State ELSE contactInfo.State END AS ContactState, 
                         CASE IsNull(ContactHasAddress, 0) WHEN 0 THEN ow.Country ELSE contactInfo.Country END AS ContactCountry, CASE IsNull(ContactHasAddress, 0) 
                         WHEN 0 THEN ctry.CountryName ELSE contactInfo.CountryName END AS ContactCountryName, CASE IsNull(ContactHasPhone, 0) WHEN 0 THEN ow.PhoneNumber ELSE contactInfo.PhoneNumber END AS ContactPhoneNumber, 
                         CASE IsNull(ContactHasFax, 0) WHEN 0 THEN ow.FaxNumber ELSE contactInfo.FaxNumber END AS ContactFaxNumber, CASE IsNull(ContactHasMobile, 0) 
                         WHEN 0 THEN ow.MobileNumber ELSE contactInfo.MobileNumber END AS ContactMobileNumber, CASE IsNull(ContactHasEmail, 0) WHEN 0 THEN ow.Email ELSE contactInfo.Email END AS ContactEmail, 
                         ISNULL(contactInfo.GenAllLetters, 1) AS GenAllLetters, ISNULL(contactInfo.LetterSendAs, N'T') AS contactSendAs, contactInfo.IsActive AS ContactIsActive
FROM            dbo.tblOwner AS ow WITH (NoLock) LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON ow.Country = ctry.Country LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat_ContactInfo AS contactInfo ON ow.OwnerID = contactInfo.OwnerID
GO
/****** Object:  View [dbo].[_let_sys_OwnerPat]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_OwnerPat]
As
SELECT        ownerContact.EntityType, ownerContact.EntityId, ownerContact.EntityCode, ownerContact.EntityName, ownerContact.EntityIsActive, ownerContact.ContactId, ownerContact.Contact, ownerContact.ContactName, ownerContact.ContactLastName, ownerContact.ContactFirstName, 
                         ownerContact.ContactMiddleInitial, ownerContact.ContactTitle, ownerContact.ContactGreeting, dbo.fnLet_ConcatAddress(ownerContact.ContactAddress1, ownerContact.ContactAddress2, ownerContact.ContactAddress3, 
                         ownerContact.ContactAddress4, DEFAULT) AS ContactAddress, ownerContact.ContactAddress1, ownerContact.ContactAddress2, ownerContact.ContactAddress3, ownerContact.ContactAddress4, ownerContact.ContactCity, 
                         ownerContact.ContactZipCode, ownerContact.ContactState, ownerContact.ContactCountry, ownerContact.ContactCountryName, ownerContact.ContactPhoneNumber, ownerContact.ContactFaxNumber, 
                         ownerContact.ContactMobileNumber, ownerContact.ContactEmail, ownerContact.GenAllLetters, ownerContact.ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_OwnerPat_Contact AS ownerContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON ownerContact.EntityType = entitySetting.EntityType AND ownerContact.EntityId = entitySetting.EntityId AND ownerContact.ContactId = entitySetting.ContactId CROSS JOIN
                         dbo._let_sys_mainPat AS sysMain
WHERE        (ownerContact.GenAllLetters = 1) AND (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN ownerContact.contactSendAs ELSE entitySetting.SendAs END = 'T') OR
                         (ownerContact.GenAllLetters = 2) AND (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN ownerContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO
/****** Object:  View [dbo].[_let_sys_InventorPat_Contact]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_InventorPat_Contact]
As
SELECT        'I' AS EntityType, invtr.InventorID AS EntityId, invtr.Inventor, invtr.LastName, invtr.FirstName, invtr.MiddleInitial, invtr.NativeInventorName, invtr.Greeting, invtr.Address1, invtr.Address2, invtr.Address3, invtr.Address4, invtr.City, 
                         invtr.ZipCode, invtr.State, invtr.Country, ctry.CountryName, invtr.PhoneNumber, invtr.FaxNumber, invtr.MobileNumber, invtr.Email, invtr.GenAllLetters, invtr.LetterSendAs AS contactSendAs, invtr.IsActive
FROM            dbo.tblPatInventor AS invtr LEFT OUTER JOIN
                         dbo.tblPatCountry AS ctry WITH (NoLock) ON invtr.Country = ctry.Country
WHERE        (invtr.GenAllLetters = 1) OR
                         (invtr.GenAllLetters = 2)
GO
/****** Object:  View [dbo].[_let_sys_InventorPat]    Script Date: 3/27/2024 11:46:09 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_let_sys_InventorPat]
As
SELECT        inventorContact.EntityType, inventorContact.EntityId, inventorContact.Inventor AS EntityCode, inventorContact.Inventor AS EntityName, inventorContact.IsActive AS EntityIsActive, inventorContact.EntityId AS ContactId, inventorContact.Inventor AS ContactName, 
                         inventorContact.LastName AS ContactLastName, inventorContact.FirstName AS ContactFirstName, inventorContact.MiddleInitial AS ContactMiddleInitial, inventorContact.NativeInventorName, 
                         inventorContact.Inventor AS ContactTitle, inventorContact.Greeting AS ContactGreeting, dbo.fnLet_ConcatAddress(inventorContact.Address1, inventorContact.Address2, inventorContact.Address3, inventorContact.Address4, 
                         DEFAULT) AS ContactAddress, inventorContact.Address1 AS ContactAddress1, inventorContact.Address2 AS ContactAddress2, inventorContact.Address3 AS ContactAddress3, inventorContact.Address4 AS ContactAddress4, 
                         inventorContact.City AS ContactCity, inventorContact.ZipCode AS ContactZipCode, inventorContact.State AS ContactState, inventorContact.Country AS ContactCountry, inventorContact.CountryName AS ContactCountryName, 
                         inventorContact.PhoneNumber AS ContactPhoneNumber, inventorContact.FaxNumber AS ContactFaxNumber, inventorContact.MobileNumber AS ContactMobileNumber, inventorContact.Email AS ContactEmail, 
                         inventorContact.GenAllLetters, inventorContact.IsActive AS ContactIsActive, sysMain.LetId AS [@LetId], sysMain.LetCatId
FROM            dbo._let_sys_InventorPat_Contact AS inventorContact LEFT OUTER JOIN
                         dbo.tblLetEntitySetting AS entitySetting WITH (NoLock) ON inventorContact.EntityType = entitySetting.EntityType AND inventorContact.EntityId = entitySetting.EntityId CROSS JOIN
                         dbo._let_sys_mainPat AS sysMain
WHERE        (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN inventorContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (inventorContact.GenAllLetters = 1) OR
                         (CASE WHEN IsNull(entitySetting.SendAs, '') = '' THEN inventorContact.contactSendAs ELSE entitySetting.SendAs END = 'T') AND (inventorContact.GenAllLetters = 2) AND (sysMain.LetCatId = entitySetting.LetCatId) AND 
                         (NOT (sysMain.LetCatId IS NULL))
GO


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION [dbo].[fnLet_GetDesignatedCountries] (
	@ID int,										-- AppId OR TmkId
	@Sys varchar(1) = 'P',							-- P OR T
	@Delim varchar(5) = ','							-- delimiter used in concatenating countries
	)
RETURNS nvarchar (max) 
BEGIN

	DECLARE @Countries nvarchar(max) = ''

	IF @Delim='' Set @Delim=','

	IF @Sys = 'P' Begin	-- Application-level Inventors
		SELECT @Countries = @Countries + @delim + ' ' + DesCountry
		FROM tblPatDesignatedCountry
		WHERE AppId = @ID AND GenAppId > 0
	End

	IF @Sys = 'T' Begin	-- Application-level Inventors
		SELECT @Countries = @Countries + @delim + ' ' + DesCountry
		FROM tblTmkDesignatedCountry
		WHERE TmkId = @ID AND GenTmkId > 0
	End
		  
	If @Countries > '' Set @Countries = SUBSTRING (@Countries, len(@Delim)+2, len(@Countries)-len(@Delim))
	IF @Countries = '' SET @Countries = NULL

	Return @Countries
END

GO


--------------------------------------------------------------------Add Designated Countries to Letters--------------------------------------------------------------------
DECLARE @ViewName NVARCHAR(MAX);
DECLARE @sql NVARCHAR(MAX);

-- Declare a cursor to iterate through views containing "letter" in their name
DECLARE cursorViews CURSOR FOR
SELECT QUOTENAME(schema_name(schema_id)) + '.' + QUOTENAME(name) AS ViewName
FROM sys.views
WHERE name LIKE '%_let_pat_CtryApp_To%'
OR name LIKE '%_let_tmk_Trademark_To%';

-- Open the cursor
OPEN cursorViews;

-- Fetch the first row from the cursor
FETCH NEXT FROM cursorViews INTO @ViewName;

-- Loop through each view
WHILE @@FETCH_STATUS = 0
BEGIN
    -- Construct SQL statement for each view
    

	SET @sql = N''

	SELECT @sql = @sql + (
				SELECT DEFINITION
				FROM sys.sql_modules m
				WHERE m.object_id = object_id(@ViewName)
				FOR XML PATH(''),
					TYPE
				).value('.', 'nvarchar(MAX)')
	
	IF (CHARINDEX('DesignatedCountries', @sql) = 0 AND CHARINDEX('ca.Storage', @sql) > 0) 			SET @sql = REPLACE(@sql, 'ca.Storage', 'ca.Storage, dbo.fnLet_GetDesignatedCountries(ca.AppId, ''P'', '','') AS DesignatedCountries')
	IF (CHARINDEX('DesignatedCountries', @sql) = 0 AND CHARINDEX('tmk.RespOffice', @sql) > 0) 			SET @sql = REPLACE(@sql, 'tmk.RespOffice', 'tmk.RespOffice, dbo.fnLet_GetDesignatedCountries(tmk.TmkId, ''P'', '','') AS DesignatedCountries')

	SET @sql = REPLACE(@sql, '&lt;', '<')
	SET @sql = REPLACE(@sql, '&gt;', '>')


	DECLARE @DROP nvarchar(max)

    IF (CHARINDEX('DesignatedCountries', @sql) > 0)
    BEGIN
	    BEGIN TRANSACTION 

		SELECT @DROP = 'DROP VIEW IF EXISTS ' + @ViewName

		EXEC (@DROP)

		EXEC (@sql)

		IF @@ERROR <> 0
		BEGIN
			ROLLBACK TRANSACTION 
				SET @sql = 'PRINT ''Processing view: ' + @ViewName + ''';'  
				EXEC sp_executesql @sql;
				PRINT 'Error(s) found (Transaction rolled back).'
		END
		ELSE
		BEGIN
			COMMIT TRANSACTION  -- Success!  Commit the transaction             
			--SET @sql = 'PRINT ''Processing view: ' + @ViewName + ''';'  
			--EXEC sp_executesql @sql;

		END
    END
    ELSE
    BEGIN
        SET @sql = 'PRINT ''NOT processing view: ' + @ViewName + ''';'  
		EXEC sp_executesql @sql;
    END

    -- Fetch the next row from the cursor
    FETCH NEXT FROM cursorViews INTO @ViewName;
END;

-- Close the cursor
CLOSE cursorViews;

-- Deallocate the cursor
DEALLOCATE cursorViews;
GO

--------------------------------------------------------------------Add IsActive and CurrentDateTime (for Merged Fields) to Letters--------------------------------------------------------------------
DECLARE @ViewName NVARCHAR(MAX);
DECLARE @sql NVARCHAR(MAX);

-- Declare a cursor to iterate through views containing "letter" in their name
DECLARE cursorViews CURSOR FOR
SELECT QUOTENAME(schema_name(schema_id)) + '.' + QUOTENAME(name) AS ViewName
FROM sys.views
WHERE (name LIKE '%_let_%_To%' AND name NOT LIKE '%_let_%inventor%')
OR name LIKE '%_let_%_ToInventor%';

-- Open the cursor
OPEN cursorViews;

-- Fetch the first row from the cursor
FETCH NEXT FROM cursorViews INTO @ViewName;

-- Loop through each view
WHILE @@FETCH_STATUS = 0
BEGIN
    -- Construct SQL statement for each view
    

	SET @sql = N''

	SELECT @sql = @sql + (
				SELECT DEFINITION
				FROM sys.sql_modules m
				WHERE m.object_id = object_id(@ViewName)
				FOR XML PATH(''),
					TYPE
				).value('.', 'nvarchar(MAX)')
	
	IF (CHARINDEX('CurrentDateTime', @sql) = 0 AND CHARINDEX('CurrentDate', @sql) > 0) 			SET @sql = REPLACE(@sql, 'DEFAULT) AS CurrentDate', 'DEFAULT) AS CurrentDate, CAST(GETDATE() AS datetime2) AS CurrentDateTime')
	IF (CHARINDEX('ContactIsActive', @sql) = 0 AND CHARINDEX('recipient.[@LetId]', @sql) > 0) 	SET @sql = REPLACE(@sql, 'recipient.[@LetId]', 'recipient.[@LetId], recipient.ContactIsActive, recipient.EntityIsActive')
	SET @sql = REPLACE(@sql, '&lt;', '<')
	SET @sql = REPLACE(@sql, '&gt;', '>')


	DECLARE @DROP nvarchar(max)

    IF (CHARINDEX('CurrentDateTime', @sql) > 0 AND CHARINDEX('ContactIsActive', @sql) > 0)
    BEGIN
	    BEGIN TRANSACTION 

		SELECT @DROP = 'DROP VIEW IF EXISTS ' + @ViewName

		EXEC (@DROP)

		EXEC (@sql)

		IF @@ERROR <> 0
		BEGIN
			ROLLBACK TRANSACTION 
				SET @sql = 'PRINT ''Processing view: ' + @ViewName + ''';'  
				EXEC sp_executesql @sql;
				PRINT 'Error(s) found (Transaction rolled back).'
		END
		ELSE
		BEGIN
			COMMIT TRANSACTION  -- Success!  Commit the transaction             
			--SET @sql = 'PRINT ''Processing view: ' + @ViewName + ''';'  
			--EXEC sp_executesql @sql;

		END
    END
    ELSE
    BEGIN
        SET @sql = 'PRINT ''NOT processing view: ' + @ViewName + ''';'  
		EXEC sp_executesql @sql;
    END

    -- Fetch the next row from the cursor
    FETCH NEXT FROM cursorViews INTO @ViewName;
END;

-- Close the cursor
CLOSE cursorViews;

-- Deallocate the cursor
DEALLOCATE cursorViews;
GO

--------------------------------------------------------------------Add and DateTimeToday (for Merged Fields) to QEs--------------------------------------------------------------------

DECLARE @ViewName NVARCHAR(MAX);
DECLARE @sql NVARCHAR(MAX);

-- Declare a cursor to iterate through views containing "letter" in their name
DECLARE cursorViews CURSOR FOR
SELECT QUOTENAME(schema_name(schema_id)) + '.' + QUOTENAME(name) AS ViewName
FROM sys.views
WHERE name LIKE '%vwQE%';

-- Open the cursor
OPEN cursorViews;

-- Fetch the first row from the cursor
FETCH NEXT FROM cursorViews INTO @ViewName;

-- Loop through each view
WHILE @@FETCH_STATUS = 0
BEGIN
    -- Construct SQL statement for each view
    

	SET @sql = N''

	SELECT @sql = @sql + (
				SELECT DEFINITION
				FROM sys.sql_modules m
				WHERE m.object_id = object_id(@ViewName)
				FOR XML PATH(''),
					TYPE
				).value('.', 'nvarchar(MAX)')

	IF CHARINDEX('AS DateTimeToday', @sql) = 0
	BEGIN	
		IF (CHARINDEX('AS DateTimeToday', @sql) = 0 AND CHARINDEX('AS DateToday', @sql) > 0) 			
			SET @sql = REPLACE(@sql, 'AS DateToday', 'AS DateToday, CAST(GETDATE() AS datetime2) AS DateTimeToday')
		SET @sql = REPLACE(@sql, '&lt;', '<')
		SET @sql = REPLACE(@sql, '&gt;', '>')


		DECLARE @DROP nvarchar(max)

		IF CHARINDEX('AS DateTimeToday', @sql) > 0
		BEGIN
			BEGIN TRANSACTION 

			SELECT @DROP = 'DROP VIEW IF EXISTS ' + @ViewName

			EXEC (@DROP)

			EXEC (@sql)

			IF @@ERROR <> 0
			BEGIN
				ROLLBACK TRANSACTION 
					SET @sql = 'PRINT ''Processing view: ' + @ViewName + ''';'  
					EXEC sp_executesql @sql;
					PRINT 'Error(s) found (Transaction rolled back).'
			END
			ELSE
			BEGIN
				COMMIT TRANSACTION  -- Success!  Commit the transaction             
				--SET @sql = 'PRINT ''Processing view: ' + @ViewName + ''';'  
				--EXEC sp_executesql @sql;

			END
		END
		ELSE
		BEGIN
			SET @sql = 'PRINT ''NOT processing view: ' + @ViewName + ''';'  
			EXEC sp_executesql @sql;
		END
	END

    -- Fetch the next row from the cursor
    FETCH NEXT FROM cursorViews INTO @ViewName;
END;

-- Close the cursor
CLOSE cursorViews;

-- Deallocate the cursor
DEALLOCATE cursorViews;
GO

/****** Object:  View [dbo].[vwQE_Pat_IRFRRemunerationAward]    Script Date: 3/27/2024 4:54:47 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER      VIEW [dbo].[vwQE_Pat_IRFRRemunerationAward]
AS
SELECT        invti.InventorInvID, invti.InvId, invti.InventorId, 
			inv.CaseNumber, cl.Client, cl.ClientName, Title = inv.InvTitle,
						 invt.Inventor, [PercentageofInvention]=invti.[Percentage],
						 [InventionReportAward] = invti.FRFirstPayment,
						 [InventionReportAwardDate] = dbo.fnLet_FormatDateLang(invti.FRFirstPaymentDate, DEFAULT, DEFAULT),
						 [FirstFilingAward] = invti.FRSecondPayment,
						 [FirstFilingAwardDate] = dbo.fnLet_FormatDateLang(invti.FRSecondPaymentDate, DEFAULT, DEFAULT),
						 [InUseAward] = invti.FRThirdPayment,
						 [InUseAwardDate] = dbo.fnLet_FormatDateLang(invti.FRThirdPaymentDate, DEFAULT, DEFAULT),
                         Remarks = invti.RemunerationRemarks, 
                         invt.LastName, invt.FirstName, 
                         invt.MiddleInitial, invt.Language, invt.Email, CAST(GETDATE() AS datetime2) AS DateTimeToday 
FROM            dbo.tblPatInventorInv invti WITH(NOLOCK) INNER JOIN
                         dbo.tblPatInventor invt WITH(NOLOCK) ON invti.InventorID = invt.InventorID INNER JOIN
                         dbo.tblPatInvention inv WITH(NOLOCK) ON invti.InvId = inv.InvId LEFT JOIN
						 --dbo.tblPatIREmployeePosition ep WITH(NOLOCK) ON invti.PositionId = ep.PositionId LEFT JOIN
						 --dbo.tblPatIRValorizationRule vr WITH(NOLOCK) ON vr.Point = (ep.PositionA+ep.PositionB+ep.PositionC) LEFT JOIN
						 dbo.tblClient cl WITH(NOLOCK) ON inv.ClientID=cl.ClientID

GO

/****** Object:  View [dbo].[vwQE_Pat_InventorDMSAward]    Script Date: 3/27/2024 4:55:55 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE OR ALTER    VIEW [dbo].[vwQE_Pat_InventorDMSAward]
AS
SELECT        dbo.tblPatInventorDMSAward.AwardId, dbo.tblPatInventorDMSAward.DMSId, dbo.tblPatInventorDMSAward.InventorId, dbo.tblPatInventorDMSAward.Amount, dbo.tblPatInventorDMSAward.AwardDate, 
                         dbo.tblPatInventorDMSAward.Remarks, dbo.tblPatInventorDMSAward.CreatedBy, dbo.tblPatInventorDMSAward.UpdatedBy, dbo.tblPatInventorDMSAward.DateCreated, dbo.tblPatInventorDMSAward.LastUpdate, 
                         dbo.tblPatInventorDMSAward.AwardType, dbo.tblDMSDisclosure.DisclosureNumber, dbo.tblPatInventor.LastName, dbo.tblPatInventor.FirstName, 
                         dbo.tblPatInventor.MiddleInitial, dbo.tblPatInventor.Language, dbo.tblPatInventor.Email, dbo.tblPatInventorDMSAward.PaymentDate, CAST(GETDATE() AS datetime2) AS DateTimeToday
FROM            dbo.tblDMSInventor INNER JOIN
                         dbo.tblPatInventor ON dbo.tblDMSInventor.InventorID = dbo.tblPatInventor.InventorID INNER JOIN
                         dbo.tblDMSDisclosure ON dbo.tblDMSInventor.DMSId = dbo.tblDMSDisclosure.DMSId INNER JOIN
                         dbo.tblPatInventorDMSAward ON dbo.tblDMSInventor.DMSId = dbo.tblPatInventorDMSAward.DMSId AND dbo.tblDMSInventor.InventorID = dbo.tblPatInventorDMSAward.InventorId
GO

/****** Object:  View [dbo].[vwQE_Pat_PatSearch]    Script Date: 3/27/2024 4:56:51 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE OR ALTER    View [dbo].[vwQE_Pat_PatSearch]
AS
Select c.CriteriaName, l.SearchId, l.SearchDate, CAST(GETDATE() AS datetime2) AS DateTimeToday From tblPatSearchNotifyLog l
Inner Join tblPubCriteria_Dtl c on c.CritDtlId=l.CritDtlId Where NewEntries is not null and NewEntries <> ''

GO

/****** Object:  View [dbo].[vwQE_Pat_RemunerationLumpSum]    Script Date: 3/27/2024 4:57:22 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER    VIEW [dbo].[vwQE_Pat_RemunerationLumpSum]
AS
SELECT        invti.InventorInvID, invti.InvId, invti.InventorId, 
			inv.CaseNumber, cl.Client, cl.ClientName, Title = inv.InvTitle,
						invt.Inventor, ep.Position, [PercentageofInvention]=invti.[Percentage], ep.PositionA, ep.PositionB,ep.PositionC,
						[PercentageofOwnership] = vr.Ratio, invti.InitialPayment, Amount=invti.LumpSumAmount, PaidDate=invti.LumpSumPaidDate,
                         Remarks = invti.RemunerationRemarks, 
                         invt.LastName, invt.FirstName, 
                         invt.MiddleInitial, invt.Language, invt.Email, CAST(GETDATE() AS datetime2) AS DateTimeToday
FROM            dbo.tblPatInventorInv invti WITH(NOLOCK) INNER JOIN
                         dbo.tblPatInventor invt WITH(NOLOCK) ON invti.InventorID = invt.InventorID INNER JOIN
                         dbo.tblPatInvention inv WITH(NOLOCK) ON invti.InvId = inv.InvId LEFT JOIN
						 dbo.tblPatIREmployeePosition ep WITH(NOLOCK) ON invti.PositionId = ep.PositionId LEFT JOIN
						 dbo.tblPatIRValorizationRule vr WITH(NOLOCK) ON vr.Point = (ep.PositionA+ep.PositionB+ep.PositionC) LEFT JOIN
						 dbo.tblClient cl WITH(NOLOCK) ON inv.ClientID=cl.ClientID

GO

/****** Object:  View [dbo].[vwQE_Pat_RemunerationYearly]    Script Date: 3/27/2024 4:59:27 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER    VIEW [dbo].[vwQE_Pat_RemunerationYearly]
AS
SELECT        invti.InventorInvID, invti.InvId, invti.InventorId, 
			inv.CaseNumber, cl.Client, cl.ClientName, Title = inv.InvTitle,
						invt.Inventor, ep.Position, [PercentageofInvention]=invti.[Percentage], ep.PositionA, ep.PositionB,ep.PositionC,
						[PercentageofOwnership] = vr.Ratio, invti.InitialPayment, 
                         InventorRemarks = invti.RemunerationRemarks, 
						 dbo.fnQEGetDetails('RemunerationYearly', invti.InventorInvID, '') AS YearlyAwards,
                         invt.LastName, invt.FirstName, 
                         invt.MiddleInitial, invt.Language, invt.Email, CAST(GETDATE() AS datetime2) AS DateTimeToday
FROM            dbo.tblPatInventorInv invti WITH(NOLOCK) INNER JOIN
                         dbo.tblPatInventor invt WITH(NOLOCK) ON invti.InventorID = invt.InventorID INNER JOIN
                         dbo.tblPatInvention inv WITH(NOLOCK) ON invti.InvId = inv.InvId INNER JOIN
						 dbo.tblPatIREmployeePosition ep WITH(NOLOCK) ON invti.PositionId = ep.PositionId LEFT JOIN
						 dbo.tblPatIRValorizationRule vr WITH(NOLOCK) ON vr.Point = (ep.PositionA+ep.PositionB+ep.PositionC) LEFT JOIN
						 dbo.tblClient cl WITH(NOLOCK) ON inv.ClientID=cl.ClientID
						 

GO

/****** Object:  View [dbo].[vwQE_Pat_RemunerationDistribution]    Script Date: 3/27/2024 4:59:50 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER    VIEW [dbo].[vwQE_Pat_RemunerationDistribution]
AS
SELECT        invti.InventorInvID, invti.InvId, invti.InventorId, db.DistributionId, 
			inv.CaseNumber, cl.Client, cl.ClientName, Title = inv.InvTitle,
						invt.Inventor, ep.Position, [PercentageofInvention]=invti.[Percentage], ep.PositionA, ep.PositionB,ep.PositionC,
						[PercentageofOwnership] = vr.Ratio, invti.InitialPayment, 
                         InventorRemarks = invti.RemunerationRemarks, 
						 db.[Year], db.Amount, db.PaidDate, DistributionRemarks = db.Remarks,
                         invt.LastName, invt.FirstName, 
                         invt.MiddleInitial, invt.Language, invt.Email, CAST(GETDATE() AS datetime2) AS DateTimeToday
FROM            dbo.tblPatInventorInv invti WITH(NOLOCK) INNER JOIN
                         dbo.tblPatInventor invt WITH(NOLOCK) ON invti.InventorID = invt.InventorID INNER JOIN
                         dbo.tblPatInvention inv WITH(NOLOCK) ON invti.InvId = inv.InvId INNER JOIN
						 dbo.tblPatIRDistribution db WITH(NOLOCK) ON invti.InventorInvID = db.InventorInvID LEFT JOIN
						 dbo.tblPatIREmployeePosition ep WITH(NOLOCK) ON invti.PositionId = ep.PositionId LEFT JOIN
						 dbo.tblPatIRValorizationRule vr WITH(NOLOCK) ON vr.Point = (ep.PositionA+ep.PositionB+ep.PositionC) LEFT JOIN
						 dbo.tblClient cl WITH(NOLOCK) ON inv.ClientID=cl.ClientID
						 

GO

/****** Object:  View [dbo].[vwQERemunerationTeamSource]    Script Date: 3/27/2024 5:00:13 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER        View [dbo].[vwQERemunerationTeamSource]
AS

SELECT TOP (100) PERCENT 2 AS TableLevel, 'PC' AS ParentTable, 'IN' AS RoleType, ca.AppId AS ParentID, 1 AS RoleClass
, 'RemunerationTeam' AS EntityTitle, SUBSTRING(cpiuser.Email, 1, CHARINDEX('@', cpiuser.Email)-1) AS EntityCode, ISNULL(cpiuser.FirstName,'') + ' ' + ISNULL(cpiuser.LastName, '') AS EntityFullName, cpiuser.Email AS EntityEmail, CAST(GETDATE() AS datetime2) AS DateTimeToday 
FROM dbo.tblPatCountryApplication AS ca 
INNER JOIN dbo.tblPatInvention AS i on ca.InvId = i.InvId
LEFT OUTER JOIN dbo.tblCPiUsers AS cpiuser ON Exists(SELECT 1 FROM dbo.[tblCPiUserClaims] uc WHERE cpiuser.Id=uc.UserId AND uc.ClaimValue='PatentRemunerationModify')
			AND (dbo.fnIsAdmin(cpiuser.Id) = 1 Or Exists(Select 1 From  [tblCPiSystems] WITH (NOLOCK) where Id='Patent' AND IsRespOfficeOn = 0) Or [i].[RespOffice] IN (Select RespOffice From [tblCPiUserSystemRoles] WITH (NOLOCK) where UserId=cpiuser.Id And SystemId='Patent'))
cross apply ( values(
			(SELECT CONVERT(bit, COALESCE(JSON_VALUE([t0].[Settings], '$.RestrictExportControl'), 'True'))
			FROM [tblCPiUsers] AS [t] 
			LEFT JOIN ( 
			SELECT [UserId], [Settings] 
			FROM [tblCPiUserSettings] [t1] 
			LEFT JOIN [tblCPiSettings] AS [t2] ON [t1].[SettingId] = [t2].[Id] 
			WHERE ([t2].[Name] = N'UserAccountSettings')
			) AS [t0] ON [t].[Id] = [t0].[UserId]
			Where [t].[Id] = cpiuser.Id)
			)) as xa(ExportControl) 
	WHERE (xa.ExportControl=0 OR ca.ExportControl=0)
		And
		    (cpiuser.EntityFilterType = 0 Or (
			(cpiuser.EntityFilterType = 1 And ([i].ClientID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id))) Or
			(cpiuser.EntityFilterType = 2 And ([ca].AgentID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id))) Or
			(cpiuser.EntityFilterType = 3 And ((exists (Select EntityId from [tblCPiUserEntityFilter] f WITH (NOLOCK) Inner join tblPatOwnerApp oa WITH (NOLOCK) ON UserId=cpiuser.Id AND f.EntityId=oa.OwnerID AND oa.AppID = ca.AppId)) or (exists (Select EntityId from [tblCPiUserEntityFilter] f Inner join tblPatOwnerInv oi WITH (NOLOCK) ON UserId=cpiuser.Id AND f.EntityId=oi.OwnerID AND oi.InvId = ca.InvId)))) Or
			(cpiuser.EntityFilterType = 4 And (([i].Attorney1ID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id)) Or([i].Attorney2ID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id)) Or ([i].Attorney3ID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id)) Or ([i].Attorney4ID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id)) Or ([i].Attorney5ID In (Select EntityId from [tblCPiUserEntityFilter] WITH (NOLOCK) where UserId=cpiuser.Id)))) Or
            (cpiuser.EntityFilterType = 5 And (exists (Select EntityId from [tblCPiUserEntityFilter] f WITH (NOLOCK) Inner join tblPatInventorApp ia WITH (NOLOCK) ON UserId=cpiuser.Id AND f.EntityId=ia.InventorID AND ia.AppID = ca.AppId)) or (exists (Select EntityId from [tblCPiUserEntityFilter] f WITH (NOLOCK) Inner join tblPatInventorInv ia WITH (NOLOCK) ON UserId=cpiuser.Id AND f.EntityId=ia.InventorID AND ia.InvId = ca.InvId)))))
GO

/****** Object:  View [dbo].[vwQE_Pat_InventorAppAward]    Script Date: 3/27/2024 5:01:37 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER   VIEW [dbo].[vwQE_Pat_InventorAppAward]
AS
SELECT        dbo.tblPatInventorAppAward.AwardId, dbo.tblPatInventorAppAward.AppId, dbo.tblPatInventorAppAward.InventorId, dbo.tblPatInventorAppAward.Amount, dbo.tblPatInventorAppAward.AwardDate, 
                         dbo.tblPatInventorAppAward.Remarks, dbo.tblPatInventorAppAward.CreatedBy, dbo.tblPatInventorAppAward.UpdatedBy, dbo.tblPatInventorAppAward.DateCreated, dbo.tblPatInventorAppAward.LastUpdate, 
                         dbo.tblPatInventorAppAward.AwardType, dbo.tblPatCountryApplication.CaseNumber, dbo.tblPatCountryApplication.Country, dbo.tblPatCountryApplication.SubCase, dbo.tblPatInventor.LastName, dbo.tblPatInventor.FirstName, 
                         dbo.tblPatInventor.MiddleInitial, dbo.tblPatInventor.Language, dbo.tblPatInventor.Email, dbo.tblPatCountry.CountryName, dbo.tblPatInventorAppAward.PaymentDate, CAST(GETDATE() AS datetime2) AS DateTimeToday
FROM            dbo.tblPatInventorApp INNER JOIN
                         dbo.tblPatInventor ON dbo.tblPatInventorApp.InventorID = dbo.tblPatInventor.InventorID INNER JOIN
                         dbo.tblPatCountryApplication ON dbo.tblPatInventorApp.AppId = dbo.tblPatCountryApplication.AppId INNER JOIN
                         dbo.tblPatCountry ON dbo.tblPatCountryApplication.Country = dbo.tblPatCountry.Country INNER JOIN
                         dbo.tblPatInventorAppAward ON dbo.tblPatInventorApp.AppId = dbo.tblPatInventorAppAward.AppId AND dbo.tblPatInventorApp.InventorID = dbo.tblPatInventorAppAward.InventorId
GO


/* yi 20240327 end */

/* ronald 20240328*/
IF NOT EXISTS(SELECT *
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'tblPatTerminalDisclaimer'
AND COLUMN_NAME = 'Country')
BEGIN
   ALTER TABLE tblPatTerminalDisclaimer
     ADD Country varchar(5),
	 PatNumber nvarchar(20),
	 ExpDate datetime2(7),
	 ApplicationStatus nvarchar(15)
END
go


IF EXISTS (
    SELECT 1
    FROM sys.indexes 
    WHERE object_id = OBJECT_ID('tblPatTerminalDisclaimer')
    AND name='IX_tblPatTerminalDisclaimer')
Begin
  Drop Index IX_tblPatTerminalDisclaimer On tblPatTerminalDisclaimer
  CREATE UNIQUE NONCLUSTERED INDEX [IX_tblPatTerminalDisclaimer] ON [dbo].[tblPatTerminalDisclaimer]
  (
	[AppId] ASC,
	[TerminalDisclaimerAppId] ASC,
	[Country] ASC,
	[PatNumber] ASC
  )
End
go

/* ronald 20240328 end*/
/* ethan 20240309 begin */
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER                                PROCEDURE [dbo].[procWebTmcClearanceList]
	(	@SortOrder int = 1 --1 CaseNumber, 2--Requestor, 3--Client, 4 Attorney
		, @PrintQuestionnaire varchar(max) = null
		, @PrintCountryInformaiton bit = 0
		, @PrintRequestedTerms bit = 0
		, @PrintKeywords bit = 0
		, @PrintImage bit = 0
		, @PrintImageDetail bit = 0
		, @PrintRelatedTrademarks bit = 0
		, @PrintList bit = 0
		, @PrintRemarks bit = 0
		, @PrintStatusHistory bit = 0
		, @PrintShowCriteria bit = 0
		, @DateType int = 0 -- 1 RequestDate, 2 Status
		, @FromDate datetime = null, @ToDate datetime = null
		, @CaseNumber nvarchar(50) = null
		, @CaseNumbers nvarchar(max) = null
		, @RequestorName nvarchar(50) = null
		, @RequestorNames nvarchar(max) = null
		, @ClearanceStatusesOp nvarchar(3) = null, @ClearanceStatuses nvarchar(max) = null
		, @Client nvarchar(max) = null
		, @Clients nvarchar(max) = null
		, @ClientName nvarchar(max) = null
		, @ClientNames nvarchar(max) = null
		, @Attorney nvarchar(max) = null
		, @Attorneys nvarchar(max) = null
		, @AttorneyName nvarchar(max) = null
		, @AttorneyNames nvarchar(max) = null
		, @MarkName nvarchar(max) = null
		, @MarkNames nvarchar(max) = null
		, @Keyword nvarchar(max) = null
		, @Keywords nvarchar(max) = null
		, @UserID varchar(max)=null
		, @ReportFormat int = 0
		, @SettingLanguageCode varchar(max)=''
		)

AS

Set NoCount ON
	Declare @SettingDateFormat varchar(max) 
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
	SET @FieldDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelFieldDelimiter')
	END

	SET @RecordDelimiter = (SELECT TOP 1 OptionValue FROM [tblPubOptions] WITH (NOLOCK) where OptionKey='General' And OptionSubKey='ReportExcelRecordDelimiter')

	Declare @EntityFilterType smallint
    Declare @EntityFilter table (EntityId int)

	--check entity filter type (1=client, 2=agent, 3=owner, 4=atty, 5=invtr)
	Select @EntityFilterType=EntityFilterType From [tblCPiUsers] WITH (NoLock) where Id=@UserID
	Insert Into @EntityFilter
	Select EntityId from [tblCPiUserEntityFilter] WITH (NoLock) where UserId=@UserID

	SET @ClearanceStatusesOp = ISNULL(@ClearanceStatusesOp, 'eq')

	DECLARE @t TABLE( [TmcID] [int] NOT NULL PRIMARY KEY)

	INSERT INTO @t([TmcID])
	SELECT [c].[TmcID]
	FROM [tblTmcClearance] [c] WITH (NOLOCK)
	WHERE 
		(@DateType = 0 
			OR (@FromDate IS NULL AND @ToDate IS NULL)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [c].[DateRequested] >= @FromDate AND [c].[DateRequested] <= @ToDate)
			OR (@DateType = 1 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [c].[DateRequested] >= @FromDate)
			OR (@DateType = 1 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [c].[DateRequested] <= @ToDate  )
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND [c].[ClearanceStatusDate] >= @FromDate AND [c].[ClearanceStatusDate] <= @ToDate)
			OR (@DateType = 2 AND @FromDate IS NOT NULL AND @ToDate IS NULL     AND [c].[ClearanceStatusDate] >= @FromDate)
			OR (@DateType = 2 AND @FromDate IS NULL     AND @ToDate IS NOT NULL AND [c].[ClearanceStatusDate] <= @ToDate  )
			)
		AND (@CaseNumber IS NULL OR [c].[CaseNumber] LIKE @CaseNumber)
		AND (@CaseNumbers IS NULL OR @CaseNumbers LIKE '%|' + [c].[CaseNumber] + '|%')
		AND (@RequestorName IS NULL OR [c].[Requestor] LIKE @RequestorName)
		AND (@RequestorNames IS NULL OR @RequestorNames LIKE '%|' + [c].[Requestor] + '|%')
		AND (@ClearanceStatuses IS NULL 
				OR ( @ClearanceStatusesOp = 'eq'  AND @ClearanceStatuses LIKE '%|' + [c].[ClearanceStatus] + '|%')
				OR ( @ClearanceStatusesOp = 'neq' AND @ClearanceStatuses NOT LIKE '%|' + [c].[ClearanceStatus] + '|%') )
		AND (@Clients IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [c].ClientID
										AND @Clients LIKE '%|' + [cl].Client + '|%'))
		AND (@ClientNames IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [c].ClientID
										AND @ClientNames LIKE '%|' + [cl].ClientName + '|%'))
		AND (@Attorneys IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [c].AttorneyID
										AND @Attorneys LIKE '%|' + [atty].Attorney + '|%')) )
		AND (@AttorneyNames IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [c].AttorneyID
										AND @AttorneyNames LIKE '%|' + [atty].AttorneyName + '|%')) )
		AND (@Client IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [c].ClientID
										AND [cl].Client LIKE @Client))
		AND (@ClientName IS NULL OR EXISTS(SELECT 1 FROM [dbo].[tblClient] [cl] WITH (NOLOCK) WHERE [cl].ClientID = [c].ClientID
										AND [cl].ClientName LIKE @ClientName))
		AND (@Attorney IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [c].AttorneyID
										AND [atty].Attorney LIKE @Attorney)) )
		AND (@AttorneyName IS NULL
			OR (EXISTS(SELECT 1 FROM [dbo].[tblAttorney] [atty] WITH (NOLOCK) WHERE [atty].AttorneyID = [c].AttorneyID
										AND [atty].AttorneyName LIKE @AttorneyName)) )
		AND (@MarkName IS NULL OR [c].[MarkName] LIKE @MarkName)
		AND (@MarkNames IS NULL OR @MarkNames LIKE '%|' + [c].[MarkName] + '|%')
		AND (@Keyword IS NULL OR EXISTS(SELECT [k].[TmcId] 
										FROM [tblTmcKeyword] [k] WITH (NOLOCK) 
										WHERE [k].[TmcId] = [c].[TmcId] AND [k].[Keyword] LIKE @Keyword) 
			)
		AND (@Keywords IS NULL OR EXISTS(SELECT [k].[TmcId] 
										FROM [tblTmcKeyword] [k] WITH (NOLOCK) 
										WHERE [k].[TmcId] = [c].[TmcId] AND @Keywords LIKE '%|' + [k].[Keyword] + '|%') 
			)
			 And
		    (@EntityFilterType = 0 Or (
			(@EntityFilterType = 1 And ([c].ClientID In (Select EntityId From @EntityFilter))) Or
			(@EntityFilterType = 4 And (([c].AttorneyID In (Select EntityId From @EntityFilter)) ))))

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY Case When [Tmc_SortOrder]<>'' Then [Tmc_SortOrder] Else Tmc_CaseNumber END) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY Tmc_TmcId ORDER BY 
				MainTable.[Tmc_SortOrder], MainTable.Tmc_CaseNumber
				, Qst_TmcId desc, Rt_TmcId desc, List_TmcId desc, [Sh_TmcId] desc, [Img_LinkId] desc
				, Qst_GroupId, Qst_OrderOfEntry, Rt_OrderOfEntry, List_OrderOfEntry, Sh_OrderOfEntry, [Img_OrderOfEntry]) AS DATA_OrderOfEntry, *
	FROM
	(
	SELECT t.[TmcId] AS Tmc_TmcId
      ,c.[CaseNumber] AS Tmc_CaseNumber
      ,c.[ClearanceStatus] AS Tmc_ClearanceStatus
      ,c.[ClearanceStatusDate] AS Tmc_ClearanceStatusDate
      ,c.[DateRequested] AS Tmc_DateRequested
      ,c.[Requestor] AS Tmc_Requestor
      ,cl.[Client] AS Tmc_Client
	  ,cl.[ClientName] AS Tmc_ClientName
      ,a.[Attorney] AS Tmc_Attorney
	  ,a.[AttorneyName] AS Tmc_AttorneyName
      ,c.[MarkName] AS Tmc_MarkName
      ,IIF(@ElementOutput=1, left(ISNULL([c].[ProposedUse],''), 32767),c.[ProposedUse]) AS Tmc_ProposedUse
      ,IIF(@ElementOutput=1, left(ISNULL([c].[NAmerica],''), 32767),c.[NAmerica]) AS Tmc_NAmerica
      ,IIF(@ElementOutput=1, left(ISNULL([c].[CSAmerica],''), 32767),c.[CSAmerica]) AS Tmc_CSAmerica
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Europe],''), 32767),c.[Europe]) AS Tmc_Europe
      ,IIF(@ElementOutput=1, left(ISNULL([c].[MiddleEast],''), 32767),c.[MiddleEast]) AS Tmc_MiddleEast
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Africa],''), 32767),c.[Africa]) AS Tmc_Africa
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Asia],''), 32767),c.[Asia]) AS Tmc_Asia
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Oceana],''), 32767),c.[Oceana]) AS Tmc_Oceana
      ,IIF(@ElementOutput=1, left(ISNULL([c].[Remarks],''), 32767),c.[Remarks]) AS Tmc_Remarks
      ,c.[CreatedBy] AS Tmc_CreatedBy
      ,c.[UpdatedBy] AS Tmc_UpdatedBy
      ,c.[DateCreated] AS Tmc_DateCreated
      ,c.[LastUpdate] AS Tmc_LastUpdate
	  ,[Tmc_SortOrder] = Case When @SortOrder=2 Then [c].Requestor
								When @SortOrder=3 Then [cl].Client
								When @SortOrder=4 Then [a].Attorney
								Else ''
								End

	  , [Tmc_Keywords] = CASE WHEN @PrintKeywords <> 0 THEN
							LEFT(STUFF((SELECT ( '; ' + [k].[Keyword] )
							FROM [tblTmcKeyword] [k] WITH (NOLOCK)
							WHERE [k].[TmcId] = [c].[TmcId]
        					ORDER BY [k].[Keyword]
        					FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
						ELSE '' END
	, [Tmc_Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[TmcID] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='C' AND fd.DataKey='TmcID' AND fd.DataKeyValue=t.TmcID
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = c.[TmcID]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_Questionnaire] = CASE WHEN @PrintQuestionnaire <> '|' AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + IIF(Qst_OrderOfEntry = 1, Qst_GroupName + ':', '')
								+ char(10) + ISNULL(qst.Qst_Question,'')
								+@FieldDelimiter+' '+IIf(qst.Qst_AnswerType <> 'DateTime', ISNULL(qst.Qst_Answer,''),
										ISNULL(FORMAT(PARSE(qst.Qst_Answer AS datetime(7)),@SettingDateFormat,@SettingLanguageCode),'')))
								FROM ( 
								SELECT [t].TmcId AS Qst_TmcId
								, [qg].GroupId AS Qst_GroupId
								, qgp.GroupName AS Qst_GroupName
								, qg.Question AS Qst_Question
								, qg.AnswerType AS Qst_AnswerType
								, q.Answer AS Qst_Answer
								, ROW_NUMBER() OVER(PARTITION BY [t].TmcId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
								FROM @t [t]
								INNER JOIN [tblTmcQuestion] q WITH (NOLOCK) ON [q].TmcId = [t].TmcId AND Q.Answer IS NOT NULL
								INNER JOIN [tblTmcQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
								INNER JOIN [tblTmcQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
								) AS qst
								WHERE qst.Qst_TmcId = c.TmcId
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_RelatedTrademarks] = CASE WHEN @PrintRelatedTrademarks <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(rt.Rt_CaseNumber,'')
								+@FieldDelimiter+' '+ISNULL(rt.Rt_TrademarkStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(rt.Rt_TrademarkStatusDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_Client,'') 
								+@FieldDelimiter+' '+ ISNULL(rt.Rt_TrademarkName,'') 
								)
								FROM ( 
								SELECT DISTINCT TOP 100 PERCENT [rt].TmcId AS Rt_TmcId
								, [tmk].[CaseNumber] AS Rt_CaseNumber
								, [tmk].[TrademarkStatus] AS Rt_TrademarkStatus
								, [tmk].[TrademarkStatusDate] AS Rt_TrademarkStatusDate
								, [c].[Client] AS Rt_Client
								, [tmk].[TrademarkName] AS Rt_TrademarkName
								, ROW_NUMBER() OVER(PARTITION BY [rt].TmcId ORDER BY [rt].OrderOfEntry) AS Rt_OrderOfEntry
								FROM @t [t] 
								INNER JOIN [dbo].[tblTmcRelatedTrademark] [rt] WITH (NOLOCK) ON [rt].[TmcId] = [t].[TmcId]
								INNER JOIN [dbo].[tblTmkTrademark] [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
								LEFT JOIN [dbo].[tblClient] [C] WITH (NOLOCK) ON [tmk].[ClientID] = [C].[ClientID]
								) AS rt
								WHERE rt.Rt_TmcId = c.[TmcId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_List] = CASE WHEN @PrintList <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(list.List_Item,'')
								+@FieldDelimiter+' '+ISNULL(list.List_ItemStatus,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(list.List_StartDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(list.List_EndDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(list.List_Initial,'') 
								)
								FROM ( 
								SELECT [l].TmcId  AS List_TmcId
								, [l].ListItem AS List_Item
								, [l].ItemStatus AS List_ItemStatus
								, [l].StartDate AS List_StartDate
								, [l].EndDate AS List_EndDate
								, [l].Initial AS List_Initial
								, ROW_NUMBER() OVER(PARTITION BY [l].[TmcId] ORDER BY [l].[OrderOfEntry]) AS List_OrderOfEntry
								FROM @t [t]
								INNER JOIN [dbo].[tblTmcList] [l] WITH (NOLOCK) ON [l].[TmcId] = [t].[TmcId]
								) AS list
								WHERE list.List_TmcId = c.[TmcId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	 , [Tmc_StatusHistory] = CASE WHEN @PrintStatusHistory <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL(sh.[Sh_OldStatus],'')
								+@FieldDelimiter+' '+ISNULL(sh.[Sh_NewStatus],'')
								+@FieldDelimiter+' '+ISNULL(sh.[Sh_Remarks],'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(sh.[Sh_DateChanged],@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(sh.[Sh_CreatedBy],'') 
								)
								FROM ( 
								SELECT TOP 100 PERCENT 
								[csh].[TmcId] AS [Sh_TmcId]
								, [csh].OldStatus AS [Sh_OldStatus]
								, [csh].NewStatus AS [Sh_NewStatus]
								, [csh].Remarks AS [Sh_Remarks]
								, [csh].DateChanged AS [Sh_DateChanged]
								, [csh].CreatedBy AS [Sh_CreatedBy]
								, ROW_NUMBER() OVER(PARTITION BY [csh].[TmcId] ORDER BY [csh].[LogID]) AS Sh_OrderOfEntry
								FROM @t [t] 
								INNER JOIN [dbo].[tblTmcClearanceStatusHistory] [csh] WITH (NOLOCK) ON [csh].[TmcId] = [t].[TmcId] And OldStatus <> '' And OldStatus is not null
								) AS sh
								WHERE sh.[Sh_TmcId] = c.[TmcId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t t
	INNER JOIN [tblTmcClearance] c WITH (NOLOCK) ON t.[TmcID] = c.[TmcID]
	LEFT JOIN tblClient cl WITH (NOLOCK) ON cl.[ClientID] = c.[ClientID]
	LEFT JOIN tblAttorney a WITH (NOLOCK) ON c.[AttorneyID] = a.[AttorneyID]
		) AS MainTable

	LEFT JOIN
	(select DATA_TmcID = CASE WHEN Qst_TmcId IS NOT null THEN Qst_TmcId
								WHEN [Img_LinkId] IS NOT null THEN [Img_LinkId]
								WHEN Rt_TmcId IS NOT null THEN Rt_TmcId
								WHEN List_TmcId IS NOT null THEN List_TmcId
								WHEN [Sh_TmcId] IS NOT null THEN [Sh_TmcId]
					 END
	, * from
	(-- Questionnaire
	SELECT [t].TmcId AS Qst_TmcId
		, [qg].GroupId AS Qst_GroupId
		, qgp.GroupName AS Qst_GroupName
		, qg.Question AS Qst_Question
		, qg.AnswerType AS Qst_AnswerType
		, q.Answer AS Qst_Answer
		, ROW_NUMBER() OVER(PARTITION BY [t].TmcId, [qg].GroupId ORDER BY [qg].OrderOfEntry) AS Qst_OrderOfEntry
	FROM @t [t]
	INNER JOIN [tblTmcQuestion] q WITH (NOLOCK) ON [q].TmcId = [t].TmcId AND Q.Answer IS NOT NULL
	INNER JOIN [tblTmcQuestionGuide] qg WITH (NOLOCK) ON [q].QuestionId = [qg].QuestionId AND @PrintQuestionnaire like '%|' +Cast(qg.GroupId as varchar(10)) + '|%'
	INNER JOIN [tblTmcQuestionGroup] qgp WITH (NOLOCK) ON qg.GroupId = qgp.GroupId
	WHERE @PrintQuestionnaire <> '|'  AND @ElementOutput<>1
	) AS Questionnaire
		FULL OUTER JOIN


	-- Images    
		(SELECT Img_ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END, Img_ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.TmcId order by fl.FileId)  as Img_OrderOfEntry, t.TmcId AS Img_LinkId
		,fl.DriveItemId AS Img_DriveItemId, fl.UserFileName AS Img_UserFileName
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='C' AND fd.DataKey='TmcId' AND fd.DataKeyValue=t.TmcId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS Images
		ON 1=0
		FULL OUTER JOIN

	(-- Related Trademarks  
	SELECT DISTINCT TOP 100 PERCENT [rt].TmcId AS Rt_TmcId
	, [tmk].[CaseNumber] AS Rt_CaseNumber
	, [tmk].[TrademarkStatus] AS Rt_TrademarkStatus
	, [tmk].[TrademarkStatusDate] AS Rt_TrademarkStatusDate
	, [c].[Client] AS Rt_Client
	, [tmk].[TrademarkName] AS Rt_TrademarkName
	, ROW_NUMBER() OVER(PARTITION BY [rt].TmcId ORDER BY [rt].OrderOfEntry) AS Rt_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblTmcRelatedTrademark] [rt] WITH (NOLOCK) ON [rt].[TmcId] = [t].[TmcId]
	INNER JOIN [dbo].[tblTmkTrademark] [tmk] WITH (NOLOCK) ON [tmk].[TmkId] = [rt].[TmkId]
	LEFT JOIN [dbo].[tblClient] [C] WITH (NOLOCK) ON [tmk].[ClientID] = [C].[ClientID]
	WHERE (@PrintRelatedTrademarks <> 0) AND @ElementOutput<>1
	) AS RelatedTrademarks
	ON 1=0
		FULL OUTER JOIN

		(-- List    
	SELECT [l].TmcId  AS List_TmcId
		, [l].ListItem AS List_Item
		, [l].ItemStatus AS List_ItemStatus
		, [l].StartDate AS List_StartDate
		, [l].EndDate AS List_EndDate
		, [l].Initial AS List_Initial
		, ROW_NUMBER() OVER(PARTITION BY [l].[TmcId] ORDER BY [l].[OrderOfEntry]) AS List_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblTmcList] [l] WITH (NOLOCK) ON [l].[TmcId] = [t].[TmcId]
	WHERE (@PrintList <> 0) AND @ElementOutput<>1
	) AS List
	ON 1=0
		FULL OUTER JOIN
	
	(-- Statue History  
	SELECT TOP 100 PERCENT 
		[csh].[TmcId] AS [Sh_TmcId]
		, [csh].OldStatus AS [Sh_OldStatus]
		, [csh].NewStatus AS [Sh_NewStatus]
		, [csh].Remarks AS [Sh_Remarks]
		, [csh].DateChanged AS [Sh_DateChanged]
		, [csh].CreatedBy AS [Sh_CreatedBy]
		, ROW_NUMBER() OVER(PARTITION BY [csh].[TmcId] ORDER BY [csh].[LogID]) AS Sh_OrderOfEntry
	FROM @t [t] 
	INNER JOIN [dbo].[tblTmcClearanceStatusHistory] [csh] WITH (NOLOCK) ON [csh].[TmcId] = [t].[TmcId] And OldStatus <> '' And OldStatus is not null
	WHERE (@PrintStatusHistory <> 0) AND @ElementOutput<>1 
	) AS StatusHistory

	ON 1=0
	) AS SubTable
	ON MainTable.Tmc_TmcId = SubTable.DATA_TmcID
	) AS DataTable
GO
/* ethan 20240309 end */
/* ty 20240329 */
IF NOT EXISTS (SELECT 1 FROM tblCPiWidgets WHERE ViewName = '_TmkCount' AND RepositoryMethodName = 'AverageLifeInYears' AND RepositoryClassName = 'ITrademarkWidgetDataService')
BEGIN
	INSERT INTO tblCPiWidgets ([Title], [ViewName], [RepositoryMethodName], SeriesColors, IsEnabled, Icon, CanExpand, Template, RepositoryClassName, RepositoryReturnType, [Policy], [Settings], LabelTemplate, TooltipTemplate, ExportViewModel, SystemType, CanExport, SystemCategory, CanDrillDown, CanExportPpt, CanEmail, CanEditTitle)
	VALUES ('Average Life of Trademarks in Years', '_TmkCount', 'AverageLifeInYears', '#8383BF', 1, 'far fa-chart-line', 1, null, 'ITrademarkWidgetDataService', null, 'CanAccessTrademarkDashboard', '{"ShowTrademarkName":true,"ShowClient":true,"ShowCountry":true,"ShowArea":true}', null, null, null, 'CORPORATION;LAWFIRM', 0, 'Trademark', 0, 0, 0, 1)
END
GO

IF NOT EXISTS (SELECT 1 FROM tblCPiWidgets WHERE ViewName = '_TmkCount' AND RepositoryMethodName = 'AverageLifeInMonths' AND RepositoryClassName = 'ITrademarkWidgetDataService')
BEGIN
	INSERT INTO tblCPiWidgets ([Title], [ViewName], [RepositoryMethodName], SeriesColors, IsEnabled, Icon, CanExpand, Template, RepositoryClassName, RepositoryReturnType, [Policy], [Settings], LabelTemplate, TooltipTemplate, ExportViewModel, SystemType, CanExport, SystemCategory, CanDrillDown, CanExportPpt, CanEmail, CanEditTitle)
	VALUES ('Average Life of Trademarks in Months', '_TmkCount', 'AverageLifeInMonths', '#8383BF', 1, 'far fa-chart-line', 1, null, 'ITrademarkWidgetDataService', null, 'CanAccessTrademarkDashboard', '{"ShowTrademarkName":true,"ShowClient":true,"ShowCountry":true,"ShowArea":true}', null, null, null, 'CORPORATION;LAWFIRM', 0, 'Trademark', 0, 0, 0, 1)
END
GO


IF NOT EXISTS (SELECT 1 FROM tblCPiWidgets WHERE ViewName = '_PatTerminalDisclaimer' AND RepositoryMethodName = 'ActiveCasesWithInactiveTerminalDisclaimer' AND RepositoryClassName = 'IPatentWidgetDataService')
BEGIN
	INSERT INTO tblCPiWidgets ([Title], [ViewName], [RepositoryMethodName], SeriesColors, IsEnabled, Icon, CanExpand, Template, RepositoryClassName, RepositoryReturnType, [Policy], [Settings], LabelTemplate, TooltipTemplate, ExportViewModel, SystemType, CanExport, SystemCategory, CanDrillDown, CanExportPpt, CanEmail, CanEditTitle)
	VALUES ('Active Cases with an Inactive Terminal Disclaimer', '_PatTerminalDisclaimer', 'ActiveCasesWithInactiveTerminalDisclaimer', null, 1, 'fas fa-edit', 1, null, 'IPatentWidgetDataService', null, 'CanAccessPatentDashboard', null, null, null, 'PatPortfolioByStatusExportViewModel', 'CORPORATION;LAWFIRM', 0, 'Patent', 0, 0, 0, 1)
END
GO


/****** Object:  Table [dbo].[tblPatTerminalDisclaimerChecked]    Script Date: 3/29/2024 5:29:16 PM ******/
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[tblPatTerminalDisclaimerChecked]') AND type in (N'U'))
DROP TABLE [dbo].[tblPatTerminalDisclaimerChecked]
GO

/****** Object:  Table [dbo].[tblPatTerminalDisclaimerChecked]    Script Date: 3/29/2024 5:29:16 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[tblPatTerminalDisclaimerChecked](
	[EntityId] [int] IDENTITY(1,1) NOT NULL,
	[AppId] [int] NOT NULL,
	[CreatedBy] [nvarchar](20) NULL,
	[DateCreated] [datetime2](7) NULL,
	[UpdatedBy] [nvarchar](20) NULL,
	[LastUpdate] [datetime2](7) NULL,
	[tStamp] [timestamp] NULL
 CONSTRAINT [PK_tblPatTerminalDisclaimerChecked] PRIMARY KEY CLUSTERED 
(
	[EntityId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[tblPatTerminalDisclaimerChecked] ADD  CONSTRAINT [DF_tblPatTerminalDisclaimerChecked_DateCreated]  DEFAULT (getdate()) FOR [DateCreated]
GO

ALTER TABLE [dbo].[tblPatTerminalDisclaimerChecked] ADD  CONSTRAINT [DF_tblPatTerminalDisclaimerChecked_LastUpdate]  DEFAULT (getdate()) FOR [LastUpdate]
GO

ALTER TABLE [dbo].[tblPatTerminalDisclaimerChecked]  WITH CHECK ADD  CONSTRAINT [FK_tblPatTerminalDisclaimerChecked_tblPatCountryApplication] FOREIGN KEY([AppId])
REFERENCES [dbo].[tblPatCountryApplication] ([AppId])
ON DELETE CASCADE
GO

ALTER TABLE [dbo].[tblPatTerminalDisclaimerChecked] CHECK CONSTRAINT [FK_tblPatTerminalDisclaimerChecked_tblPatCountryApplication]
GO
/* ty 20240329 TGIF */

/* jay 03/29/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-03-29'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 03/29/2024 end */
