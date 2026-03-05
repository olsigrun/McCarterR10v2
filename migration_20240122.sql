/* Yi 20240120 */
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_agent]
AS
SELECT   ad.ActId
FROM         dbo.tblPatCountryApplication AS ca INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON ca.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ca.AgentID AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_agent_RO]
AS
SELECT   ad.ActId
FROM         dbo.tblPatCountryApplication AS ca INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON ca.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ca.AgentID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(ca.RespOffice AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_attorney]
AS
SELECT   ad.ActId
FROM         dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON inv.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney1ID AS varchar) + '|%') AND (inv.Attorney1ID IS NOT NULL) OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney2ID AS varchar) + '|%') AND (inv.Attorney2ID IS NOT NULL) OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney3ID AS varchar) + '|%') AND (inv.Attorney3ID IS NOT NULL) OR
						 (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney4ID AS varchar) + '|%') AND (inv.Attorney4ID IS NOT NULL) OR
						 (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney5ID AS varchar) + '|%') AND (inv.Attorney5ID IS NOT NULL)
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_attorney_RO]
AS
SELECT   ad.ActId
FROM         dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON inv.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney1ID AS varchar) + '|%') AND (inv.Attorney1ID IS NOT NULL) AND 
                         (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney2ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND (inv.Attorney2ID IS NOT NULL) OR
                         (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney3ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND (inv.Attorney3ID IS NOT NULL) or
						 (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney4ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND (inv.Attorney4ID IS NOT NULL) or
						 (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.Attorney5ID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%') AND (inv.Attorney5ID IS NOT NULL) 
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_client]
AS
SELECT   ad.ActId
FROM         dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON inv.InvId = ad.InvId
WHERE     (inv.ClientID IS NOT NULL) AND (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.ClientID AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_client_RO]
AS
SELECT   ad.ActId
FROM         dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON inv.InvId = ad.InvId
WHERE     (inv.ClientID IS NOT NULL) AND (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(inv.ClientID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') 
                         AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_inventor]
AS
SELECT   ad.ActId
FROM          tblPatInvention inv INNER JOIN dbo.tblPatInventorInv invtr 
                        ON inv.InvId = invtr.InvId Inner Join tblPatActionDueInv ad On inv.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(invtr.InventorID AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_inventor_RO]
AS
SELECT   ad.ActId
FROM          tblPatInvention inv INNER JOIN dbo.tblPatInventorInv invtr 
                        ON inv.InvId = invtr.InvId Inner Join tblPatActionDueInv ad On inv.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(invtr.InventorID AS varchar) + '|%') And  (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(RespOffice AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_owner]
AS
SELECT   ActId
FROM         dbo.tblPatOwnerInv ow INNER JOIN
                         tblPatActionDueInv ad ON ow.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ow.OwnerID AS varchar) + '|%') 
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_owner_RO]
AS
SELECT   ActId
FROM         dbo.tblPatOwnerInv ow INNER JOIN
                         tblPatInvention inv ON ow.InvId = inv.InvId INNER JOIN
                         tblPatActionDueInv ad ON inv.InvId = ad.InvId
WHERE     (CAST(SESSION_CONTEXT(N'EntityFilter') AS varchar(max)) LIKE '%|' + CAST(ow.OwnerID AS varchar) + '|%') AND (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) 
                         LIKE '%|' + CAST(RespOffice AS varchar) + '|%')
GO

CREATE OR ALTER VIEW [dbo].[_filter_pat_actdueinv_RO]
AS
SELECT        ad.ActId
FROM            dbo.tblPatInvention AS inv INNER JOIN
                         dbo.tblPatActionDueInv AS ad ON inv.InvId = ad.InvId
WHERE        (CAST(SESSION_CONTEXT(N'RespOfficePat') AS varchar(max)) LIKE '%|' + CAST(inv.RespOffice AS varchar) + '|%')
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROC [dbo].[proctmp_CreateDOCXViewWithEntityROFilterSuffix] (
		@ViewName NVARCHAR(MAX),
		@MainTableNameStr NVARCHAR(MAX),
		@MainTableAlias NVARCHAR(MAX),
		@Key NVARCHAR(MAX)
) 
AS 
BEGIN
SET NOCOUNT ON
DECLARE @temp NVARCHAR(MAX)
DECLARE @AddStr NVARCHAR(MAX)
DECLARE @SQLStr NVARCHAR(MAX)
DECLARE @Suffix NVARCHAR(MAX)
DECLARE @DROP NVARCHAR(MAX)
DECLARE @NewVIEW NVARCHAR(MAX)
DECLARE @c int = 0

SELECT @temp = (SELECT definition FROM sys.sql_modules m WHERE m.object_id = object_id(@ViewName) FOR XML PATH (''),TYPE).value('.','nvarchar(MAX)')

DECLARE @SuffixTable TABLE (Suffix varchar(111))
INSERT INTO @SuffixTable VALUES ('_client')
INSERT INTO @SuffixTable VALUES ('_agent')
INSERT INTO @SuffixTable VALUES ('_owner')
INSERT INTO @SuffixTable VALUES ('_inventor')
INSERT INTO @SuffixTable VALUES ('_client_RO')
INSERT INTO @SuffixTable VALUES ('_agent_RO')
INSERT INTO @SuffixTable VALUES ('_owner_RO')
INSERT INTO @SuffixTable VALUES ('_inventor_RO')
INSERT INTO @SuffixTable VALUES ('_RO')

DECLARE db_cursor CURSOR FOR   
SELECT Suffix FROM @SuffixTable 

OPEN db_cursor  
  
FETCH NEXT FROM db_cursor   
INTO @Suffix  
  
WHILE @@FETCH_STATUS = 0  
BEGIN
	
	SET @SQLStr = N''
	SELECT @SQLStr = @SQLStr + (SELECT definition
		FROM sys.sql_modules m WHERE m.object_id = object_id(@ViewName)
		FOR XML PATH (''),TYPE).value('.','nvarchar(MAX)')

	SET @AddStr = N' INNER JOIN 
						 dbo._filter_pat_actdueinv' + @Suffix + ' f ON ' + @MainTableAlias + '.' + @Key + ' = f.' + @Key + ''

	SET @SQLStr = REPLACE(@SQLStr, @MainTableNameStr, @MainTableNameStr + @AddStr)

	SET @NewVIEW = @ViewName + @Suffix
	SET @SQLStr = REPLACE(@SQLStr, @ViewName, @NewView)

	SET @SQLStr = REPLACE(@SQLStr, '&lt;', '<')
	SET @SQLStr = REPLACE(@SQLStr, '&gt;', '>')

	----PRINT @SQLStr
	
	BEGIN TRANSACTION @NewView
	SELECT @DROP = 'DROP VIEW IF EXISTS [dbo].' + @NewView
	EXEC(@DROP)
	EXEC(@SQLStr)
	IF @@ERROR <> 0
		BEGIN   
			ROLLBACK TRAN @NewView
			--PRINT ''
			--PRINT 'Error(s) found (Transaction rolled back).'
		END
	ELSE
		BEGIN
			COMMIT TRAN @NewVIEW  -- Success!  Commit the transaction             
			SELECT @c = @c + 1
			----PRINT ''
			----PRINT CAST(@c AS varchar) + ' ' + @NewView
		END

	FETCH NEXT FROM db_cursor INTO @Suffix 
END

CLOSE db_cursor  
DEALLOCATE db_cursor
END
SET NOCOUNT OFF
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action - DETAIL

----- no filter
CREATE OR ALTER   View [dbo].[_let_pat_Invention_Action_detail]
As
SELECT        ad.ActId AS ActInvId, dd.DDId AS DDInvId, ad.InvId, ad.CaseNumber, ad.ActionType, ad.BaseDate, dbo.fnLet_FormatDateLang(ad.BaseDate, DEFAULT, DEFAULT) AS BaseDate_Formatted, ad.ResponseDate, 
                         dbo.fnLet_FormatDateLang(ad.ResponseDate, DEFAULT, DEFAULT) AS ResponseDate_Formatted, dd.ActionDue, dd.DueDate, dbo.fnLet_FormatDateLang(dd.DueDate, DEFAULT, DEFAULT) AS DueDate_Formatted, dd.Indicator, 
                         dd.DateTaken, dbo.fnLet_FormatDateLang(dd.DateTaken, DEFAULT, DEFAULT) AS DateTaken_Formatted, atty.Attorney AS Responsible, atty.AttorneyName AS ResponsibleName, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT,
                          DEFAULT) AS CurrentDate, dd.DDId AS [@ID]
FROM            dbo.tblPatActionDueInv AS ad WITH (NOLOCK) INNER JOIN
                         dbo.tblPatDueDateInv AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId LEFT OUTER JOIN
                         dbo.tblAttorney AS atty WITH (NoLock) ON ad.ResponsibleID = atty.AttorneyID
GO

EXEC	[dbo].[proctmp_CreateDOCXViewWithEntityROFilterSuffix]
		@ViewName = N'_let_pat_Invention_Action_detail',
		@MainTableNameStr = N' dbo.tblPatActionDueInv AS ad WITH (NOLOCK)',
		@MainTableAlias = N'ad',
		@Key = N'ActId'
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action - to CLIENT

CREATE OR ALTER       View [dbo].[_let_pat_Invention_Action_ToClient]
As
SELECT        ad.ActId AS ActInvId, dd.DDId AS DDInvId, ad.InvId, recipient.EntityCode As Client, recipient.EntityName As ClientName, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
						 ad.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS DisclosureStatusDate_Formatted, 
						 ad.ActionType, ad.BaseDate, dbo.fnLet_FormatDateLang(ad.BaseDate, DEFAULT, DEFAULT) AS BaseDate_Formatted, ad.ResponseDate, dbo.fnLet_FormatDateLang(ad.ResponseDate, DEFAULT, DEFAULT) AS ResponseDate_Formatted, 
                         dd.ActionDue, dd.DueDate, dbo.fnLet_FormatDateLang(dd.DueDate, DEFAULT, DEFAULT) AS DueDate_Formatted, dd.Indicator, dd.DateTaken, dbo.fnLet_FormatDateLang(dd.DateTaken, DEFAULT, DEFAULT) 
                         AS DateTaken_Formatted, atty.Attorney AS Responsible, atty.AttorneyName AS ResponsibleName, inv.InvTitle, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 
                         'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, 
                         atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, 
                         atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, 
                         atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
						 atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, recipient.ContactAddress, recipient.ContactAddress1, 
                         recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, recipient.ContactCountry, recipient.ContactCountryName, 
                         recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('T', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientSentTo,
                          dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') AS RecipientCopiedTo, dd.CreatedBy, dd.DateCreated, dd.UpdatedBy, dd.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, 
                         DEFAULT) AS CurrentDate, dd.DDId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatActionDueInv AS ad WITH (NOLOCK) ON inv.InvId = ad.InvId INNER JOIN
                         dbo.tblPatDueDateInv AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                         dbo.tblPatDisclosureStatus AS stat WITH (NOLOCK) ON inv.DisclosureStatus = stat.DisclosureStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty WITH (NoLock) ON ad.ResponsibleID = atty.AttorneyID LEFT OUTER JOIN
                         dbo._let_sys_ClientPat AS recipient ON inv.ClientID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_inv AS defImg ON inv.InvId = defImg.ParentId
GO



EXEC	[dbo].[proctmp_CreateDOCXViewWithEntityROFilterSuffix]
		@ViewName = N'_let_pat_Invention_Action_ToClient',
		@MainTableNameStr = N' dbo.tblPatActionDueInv AS ad WITH (NOLOCK) ON inv.InvId = ad.InvId',
		@MainTableAlias = N'ad',
		@Key = N'ActId'
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>----->>>>>-----  pat action -  to INVENTOR

CREATE OR ALTER       View [dbo].[_let_pat_Invention_Action_ToInventor]
As
SELECT        ad.ActId AS ActInvId, dd.DDId AS DDInvId, ad.InvId, recipient.EntityName As Inventor, recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
						 ad.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS DisclosureStatusDate_Formatted, ad.ActionType, 
                         ad.BaseDate, dbo.fnLet_FormatDateLang(ad.BaseDate, DEFAULT, DEFAULT) AS BaseDate_Formatted, ad.ResponseDate, dbo.fnLet_FormatDateLang(ad.ResponseDate, DEFAULT, DEFAULT) AS ResponseDate_Formatted, 
                         dd.ActionDue, dd.DueDate, dbo.fnLet_FormatDateLang(dd.DueDate, DEFAULT, DEFAULT) AS DueDate_Formatted, dd.Indicator, dd.DateTaken, dbo.fnLet_FormatDateLang(dd.DateTaken, DEFAULT, DEFAULT) 
                         AS DateTaken_Formatted, atty.Attorney AS Responsible, atty.AttorneyName AS ResponsibleName, inv.InvTitle, clt.Client, clt.ClientName, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 
                         'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, 
                         atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, 
                         atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, 
                         atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
						 atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, recipient.ContactAddress, recipient.ContactAddress1, 
                         recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, recipient.ContactCountry, recipient.ContactCountryName, 
                         recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') 
                         AS RecipientCopiedTo, dd.CreatedBy, dd.DateCreated, dd.UpdatedBy, dd.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, dd.DDId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatActionDueInv AS ad WITH (NOLOCK) ON inv.InvId = ad.InvId INNER JOIN
                         dbo.tblPatDueDateInv AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                         dbo.tblPatDisclosureStatus AS stat WITH (NOLOCK) ON inv.DisclosureStatus = stat.DisclosureStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty WITH (NoLock) ON ad.ResponsibleID = atty.AttorneyID LEFT OUTER JOIN
                         dbo.tblPatInventorInv AS invtr ON inv.InvId = invtr.InvId LEFT OUTER JOIN
                         dbo._let_sys_InventorPat AS recipient ON invtr.InventorID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_inv AS defImg ON inv.InvId = defImg.ParentId
GO



EXEC	[dbo].[proctmp_CreateDOCXViewWithEntityROFilterSuffix]
		@ViewName = N'_let_pat_Invention_Action_ToInventor',
		@MainTableNameStr = N' dbo.tblPatActionDueInv AS ad WITH (NOLOCK) ON inv.InvId = ad.InvId',
		@MainTableAlias = N'ad',
		@Key = N'ActId'
GO

CREATE OR ALTER     View [dbo].[_let_pat_Invention_Action_ToOwner]
As
SELECT        ad.ActId AS ActInvId, dd.DDId AS DDInvId, ad.InvId, recipient.EntityCode As [Owner], recipient.EntityName As OwnerName,  recipient.EntityType, recipient.EntityId, recipient.ContactId, recipient.EntityCode, recipient.EntityName, recipient.ContactName, 
						 ad.CaseNumber, inv.DisclosureStatus, inv.DisclosureDate, dbo.fnLet_FormatDateLang(inv.DisclosureDate, DEFAULT, DEFAULT) AS DisclosureStatusDate_Formatted, ad.ActionType, 
                         ad.BaseDate, dbo.fnLet_FormatDateLang(ad.BaseDate, DEFAULT, DEFAULT) AS BaseDate_Formatted, ad.ResponseDate, dbo.fnLet_FormatDateLang(ad.ResponseDate, DEFAULT, DEFAULT) AS ResponseDate_Formatted, 
                         dd.ActionDue, dd.DueDate, dbo.fnLet_FormatDateLang(dd.DueDate, DEFAULT, DEFAULT) AS DueDate_Formatted, dd.Indicator, dd.DateTaken, dbo.fnLet_FormatDateLang(dd.DateTaken, DEFAULT, DEFAULT) 
                         AS DateTaken_Formatted, atty.Attorney AS Responsible, atty.AttorneyName AS ResponsibleName, inv.InvTitle, clt.Client, clt.ClientName, inv.ClientRef, dbo.fnLet_GetOwnersPat(inv.InvId, 'Inv', 0, 
                         'CN', ';') AS InvOwners, atty1.Attorney AS Attorney1, atty1.AttorneyName AS AttorneyName1, 
                         atty1.PhoneNumber AS AttorneyPhone1, atty1.FaxNumber AS AttorneyFax1, atty1.EMail AS AttorneyEmail1, atty2.Attorney AS Attorney2, atty2.AttorneyName AS AttorneyName2, atty2.PhoneNumber AS AttorneyPhone2, 
                         atty2.FaxNumber AS AttorneyFax2, atty2.EMail AS AttorneyEMail2, atty3.Attorney AS Attorney3, atty3.AttorneyName AS AttorneyName3, atty3.PhoneNumber AS AttorneyPhone3, atty3.FaxNumber AS AttorneyFax3, 
                         atty3.EMail AS AttorneyEMail3, 
						 atty4.Attorney AS Attorney4, atty4.AttorneyName AS AttorneyName4, atty4.PhoneNumber AS AttorneyPhone4, 
						 atty4.FaxNumber AS AttorneyFax4, atty4.EMail AS AttorneyEMail4,
						 atty5.Attorney AS Attorney5, atty5.AttorneyName AS AttorneyName5, atty5.PhoneNumber AS AttorneyPhone5, 
                         atty5.FaxNumber AS AttorneyFax5, atty5.EMail AS AttorneyEMail5,
						 recipient.ContactLastName, recipient.ContactFirstName, recipient.ContactMiddleInitial, recipient.ContactTitle, recipient.ContactGreeting, recipient.ContactAddress, recipient.ContactAddress1, 
                         recipient.ContactAddress2, recipient.ContactAddress3, recipient.ContactAddress4, recipient.ContactCity, recipient.ContactZipCode, recipient.ContactState, recipient.ContactCountry, recipient.ContactCountryName, 
                         recipient.ContactPhoneNumber, recipient.ContactFaxNumber, recipient.ContactMobileNumber, recipient.ContactEmail, dbo.fnLet_GetCopyInfo('C', 'C', recipient.EntityId, recipient.ContactId, recipient.LetCatId, '; ') 
                         AS RecipientCopiedTo, dd.CreatedBy, dd.DateCreated, dd.UpdatedBy, dd.LastUpdate, dbo.fnLet_FormatDateLang(GETDATE(), DEFAULT, DEFAULT) AS CurrentDate, dd.DDId AS [@ID], recipient.[@LetId], defImg.ImageTitle, defImg.ImageFile
FROM            dbo.tblPatInvention AS inv WITH (NoLock) INNER JOIN
                         dbo.tblPatActionDueInv AS ad WITH (NOLOCK) ON inv.InvId = ad.InvId INNER JOIN
                         dbo.tblPatDueDateInv AS dd WITH (NOLOCK) ON ad.ActId = dd.ActId INNER JOIN
                         dbo.tblPatDisclosureStatus AS stat WITH (NOLOCK) ON inv.DisclosureStatus = stat.DisclosureStatus LEFT OUTER JOIN
                         dbo.tblAttorney AS atty1 WITH (NOLOCK) ON inv.Attorney1ID = atty1.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty2 WITH (NOLOCK) ON inv.Attorney2ID = atty2.AttorneyID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty3 WITH (NOLOCK) ON inv.Attorney3ID = atty3.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty4 WITH (NOLOCK) ON inv.Attorney4ID = atty4.AttorneyID LEFT OUTER JOIN
						 dbo.tblAttorney AS atty5 WITH (NOLOCK) ON inv.Attorney5ID = atty5.AttorneyID LEFT OUTER JOIN
                         dbo.tblClient AS clt WITH (NOLOCK) ON inv.ClientID = clt.ClientID LEFT OUTER JOIN
                         dbo.tblAttorney AS atty WITH (NoLock) ON ad.ResponsibleID = atty.AttorneyID LEFT OUTER JOIN
                         dbo.tblPatOwnerInv AS ow ON inv.InvId = ow.InvID LEFT OUTER JOIN
                         dbo._let_sys_OwnerPat AS recipient ON ow.OwnerID = recipient.EntityId LEFT OUTER JOIN
                         dbo._let_pat_default_image_inv AS defImg ON inv.InvId = defImg.ParentId
GO



EXEC	[dbo].[proctmp_CreateDOCXViewWithEntityROFilterSuffix]
		@ViewName = N'_let_pat_Invention_Action_ToOwner',
		@MainTableNameStr = N' dbo.tblPatActionDueInv AS ad WITH (NOLOCK) ON inv.InvId = ad.InvId',
		@MainTableAlias = N'ad',
		@Key = N'ActId'
GO

DROP PROCEDURE IF EXISTS proctmp_CreateDOCXViewWithEntityROFilterSuffix
GO
 
DELETE FROM [tblLetDataSource] WHERE SourceAlias = 'patactinv'
GO

IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Actions - To Client')
INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
VALUES('P', 'Patent Invention Actions - To Client', 'Patent Invention Actions', '_let_pat_Invention_Action_ToClient', '_let_pat_Invention_Action_detail', '_let_sys_ClientPat', 'ActInvId', 'patactinv', 'CaseNumber,DueDate', 'ActInvId,DDInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
GO

IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Actions - To Owner')
INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
VALUES('P', 'Patent Invention Actions - To Owner', 'Patent Invention Actions', '_let_pat_Invention_Action_ToOwner', '_let_pat_Invention_Action_detail', '_let_sys_OwnerPat', 'ActInvId', 'patactinv', 'CaseNumber,DueDate', 'ActInvId,DDInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
GO

IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Actions - To Inventor')
INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
VALUES('P', 'Patent Invention Actions - To Inventor', 'Patent Invention Actions', '_let_pat_Invention_Action_ToInventor', '_let_pat_Invention_Action_detail', '_let_sys_InventorPat', 'ActInvId', 'patactinv', 'CaseNumber,DueDate', 'ActInvId,DDInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
GO

--IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Actions - To Agent')
--INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
--VALUES('P', 'Patent Invention Actions - To Agent', 'Patent Invention Actions', '_let_pat_Invention_Action_ToAgent', '_let_pat_Invention_Action_detail', '_let_sys_AgentPat', 'ActInvId', 'patactinv', 'CaseNumber,Country,SubCase,DueDate', 'ActInvId,DDInvId,EntityCode,EntityName,ContactName,CaseNumber,Country,SubCase,CaseType,ApplicationStatus As Status,AppNumber,FilDate_Formatted As FilDate,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
--GO

----

IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Due Date - To Client')
INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
VALUES('P', 'Patent Invention Due Date - To Client', 'Patent Invention Actions', '_let_pat_Invention_Action_ToClient', '_let_pat_Invention_Action_detail', '_let_sys_ClientPat', 'DDInvId', 'patactinv', 'CaseNumber,DueDate', 'DDInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
GO

IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Due Date - To Owner')
INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
VALUES('P', 'Patent Invention Due Date - To Owner', 'Patent Invention Actions', '_let_pat_Invention_Action_ToOwner', '_let_pat_Invention_Action_detail', '_let_sys_OwnerPat', 'DDInvId', 'patactinv', 'CaseNumber,DueDate', 'DDInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
GO

IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Due Date - To Inventor')
INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
VALUES('P', 'Patent Invention Due Date - To Inventor', 'Patent Invention Actions', '_let_pat_Invention_Action_ToInventor', '_let_pat_Invention_Action_detail', '_let_sys_InventorPat', 'DDInvId', 'patactinv', 'CaseNumber,DueDate', 'DDInvId,EntityCode,EntityName,ContactName,CaseNumber,DisclosureStatus As Status,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
GO

--IF NOT EXISTS ( SELECT 1 FROM [tblLetDataSource] WHERE [DataSourceDescMain] = 'Patent Invention Due Date - To Agent')
--INSERT INTO [tblLetDataSource] ([SystemType], [DataSourceDescMain], [DataSourceDescDtl], [DataSourceMain], [DataSourceDtl], [DataSourceEntity], [DataKey], [SourceAlias], [DefaultOrderBy], [ScreenPreviewFields], [ContactFields], [EntityTrigger], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate])
--VALUES('P', 'Patent Invention Due Date - To Agent', 'Patent Invention Actions', '_let_pat_Invention_Action_ToAgent', '_let_pat_Invention_Action_detail', '_let_sys_AgentPat', 'DDInvId', 'patactinv', 'CaseNumber,Country,SubCase,DueDate', 'DDInvId,EntityCode,EntityName,ContactName,CaseNumber,Country,SubCase,CaseType,ApplicationStatus As Status,AppNumber,FilDate_Formatted As FilDate,ActionType,ActionDue,DueDate_Formatted As DueDate,DateTaken_Formatted As DateTaken', 'EntityId,ContactId,EntityCode,EntityName,ContactName,ContactAddress','1|2|3|4|5|RO', 'yxia','yxia','9/15/2022','9/15/2022')
--GO

UPDATE tblDocControlMatterTree
SET SystemType = 'P', DataKey = 'ActInvId'
WHERE ScreenCode = 'ActInv'
GO

CREATE OR ALTER     VIEW [dbo].[_doc_root_pat_act_inv]
AS
SELECT        'ActInvId' AS DataKey, ad.ActId AS DataKeyValue, ad.CaseNumber + ' - ' + ad.ActionType + ' (' + REPLACE(CONVERT(varchar, ad.BaseDate, 106), ' ', '-') + ')' AS Text
FROM            dbo.tblPatActionDueInv AS ad WITH (NoLock) INNER JOIN
                         dbo.tblPatInvention AS inv WITH (NoLock) ON ad.InvId = inv.InvId
GO

ALTER PROCEDURE [dbo].[procSysDocsOut] (
	  @SystemType varchar(100) = null, 
      @DocumentCode varchar(5) = null, 
      @DataKey varchar(20) = null, 
      @DataKeyValue int = null,
      @LogId int = null 
	  )

AS Begin
	Set NoCount On

	Declare @sql varchar(Max)
	Declare @ScreenCode varchar(5)

	Set @DocumentCode = IsNull(@DocumentCode, 'All')
		
	If (object_id('tempdb..#LogTmp') Is Not Null) Drop Table #LogTmp;
	Create Table #LogTmp (DocumentCode varchar(20), DocumentType varchar(50), DocLogId int, Document nvarchar(2000), GeneratedOn datetime, GeneratedBy varchar(20),
	                      ScreenCode varchar(10),RecKey int,ItemId nvarchar(250),LogFile varchar(255),ForSignature bit,SentToDocuSign bit,  SignatureQESetupId int,
						  SystemType varchar(1),SignatureCompleted bit,EnvelopeId nvarchar(255),SignerName nvarchar(100),SignerEmail nvarchar(500),SignerAnchorCode nvarchar(20),
						  SignatureReviewed bit);

	
	Select @ScreenCode = case @DataKey when 'InvId' then 'Inv' when 'AppId' then 'CA' when 'TmkId' then 'Tmk' when 'MatId' then 'GM' when 'ActId' then 'Act' when 'ActInvId' then 'ActInv' when 'CostTrackId' then 'Cost' when 'CostTrackInvId' then 'CostInv' end;

	If @DocumentCode = 'All' Or @DocumentCode = 'QE'
	Begin
		Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId) 
		Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,@ScreenCode,@DataKeyValue,ItemId
		From tblQELog 
		Where SystemType = @systemtype AND DataKey = @DataKey AND DataKeyValue = @DataKeyValue

		If (@DataKey='ActId')
		Begin
		       If @SystemType='P' 
			   Begin
			     Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblPatDueDate dd Inner Join tblPatActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
				 
				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationId' and DataKeyValue In(Select DelegationId From tblPatDueDateDelegation ddd Inner Join tblPatDueDate dd on dd.DdID=ddd.DdId Inner Join tblPatActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
                End
                Else If @SystemType='T'
				Begin
			     Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblTmkDueDate dd Inner Join tblTmkActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)

 				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationId' and DataKeyValue In(Select DelegationId From tblTmkDueDateDelegation ddd Inner Join tblTmkDueDate dd on dd.DdID=ddd.DdId Inner Join tblTmkActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
			    End
				Else If @SystemType='G'
				Begin
			      Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			      Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			      Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblGMDueDate dd Inner Join tblGMActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)

   				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationId' and DataKeyValue In(Select DelegationId From tblGMDueDateDelegation ddd Inner Join tblGMDueDate dd on dd.DdID=ddd.DdId Inner Join tblGMActionDue ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)

                End
		End

		If (@DataKey='ActInvId')
		Begin
		       If @SystemType='P' 
			   Begin
			     Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'ActInv',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DDInvId' and DataKeyValue In(Select DdId From tblPatDueDateInv dd Inner Join tblPatActionDueInv ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
				 
				 Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			     Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'ActInv',DataKeyValue,ItemId From tblQELog 
			     Where SystemType = @systemtype AND DataKey='DelegationInvId' and DataKeyValue In(Select DelegationId From tblPatDueDateInvDelegation ddd Inner Join tblPatDueDateInv dd on dd.DdID=ddd.DdId Inner Join tblPatActionDueInv ad On ad.ActId=dd.ActId Where ad.ActId=@DataKeyValue)
                End                
		End

		IF (@DataKey = 'InvId')
		BEGIN
			IF EXISTS ( SELECT 1 FROM tblPubOptions WHERE OptionSubKey = 'isInventionActionOn' AND OptionValue = 'yes')
			BEGIN
			    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
				Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'ActInv',DataKeyValue,ItemId
				From tblQELog 
				Where SystemType = @systemtype AND DataKey='ActInvId' and DataKeyValue In(Select ActId From tblPatActionDueInv Where InvId=@DataKeyValue)
				UNION
				Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'ActInv',DataKeyValue,ItemId
				From tblQELog 
				Where SystemType = @systemtype AND DataKey='DDInvId' and DataKeyValue In(Select DdId From tblPatDueDateInv dd Inner Join tblPatActionDueInv ad On ad.ActId=dd.ActId Where ad.InvId=@DataKeyValue)
			END
			IF EXISTS ( SELECT 1 FROM tblPubOptions WHERE OptionSubKey = 'isInventionCostTrackingOn' AND OptionValue = 'yes')
			BEGIN
			    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
				Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'CostInv',DataKeyValue,ItemId
				From tblQELog 
				Where SystemType = @systemtype AND DataKey='CostTrackInvId' and DataKeyValue In(Select CostTrackInvId From tblPatCostTrackingInv Where InvId=@DataKeyValue)
			END
		END

		If (@DataKey='AppId')
			Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId) 
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Inv',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='InvId' and DataKeyValue In(Select InvId From tblPatCountryApplication Where AppId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='ActId' and DataKeyValue In(Select ActId From tblPatActionDue Where AppId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblPatDueDate dd Inner Join tblPatActionDue ad On ad.ActId=dd.ActId Where ad.AppId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Cost',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblPatCostTracking Where AppId=@DataKeyValue)

		Else If (@DataKey='TmkId')
			Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='ActId' and DataKeyValue In(Select ActId From tblTmkActionDue Where TmkId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblTmkDueDate dd Inner Join tblTmkActionDue ad On ad.ActId=dd.ActId Where ad.TmkId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Cost',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblTmkCostTracking Where TmkId=@DataKeyValue)

		Else If (@DataKey='MatId')
			Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId ) 
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='ActId' and DataKeyValue In(Select ActId From tblGMActionDue Where MatId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Act',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='DDId' and DataKeyValue In(Select DdId From tblGMDueDate dd Inner Join tblGMActionDue ad On ad.ActId=dd.ActId Where ad.MatId=@DataKeyValue)
			Union
			Select 'QE', 'Quick Email', LogID, Subject, GenDate, GenBy,'Cost',DataKeyValue,ItemId
			From tblQELog 
			Where SystemType = @systemtype AND DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblGMCostTracking Where MatId=@DataKeyValue)


	End
		
	If @DocumentCode = 'All' Or @DocumentCode = 'Let'     
	Begin
	    Declare @IsESignatureOn bit=0 

		If Exists(Select 1 From tblPubOptions where OptionKey='General' and OptionSubkey='IsESignatureOn' and OptionValue in('yes','true','1'))
		   Set @IsESignatureOn=1

		Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed) 
		Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,@ScreenCode,@DataKeyValue,main.ItemId,
		  case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
		  main.SignatureReviewed
		From tblLetLog AS main INNER JOIN
		        tblLetMain s on s.LetId=main.LetId INNER JOIN
				tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
                tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
		Where main.SystemType = @systemtype AND main.DataKey = @DataKey AND dtl.DataKeyValue = @DataKeyValue

		If (@DataKey='AppId')
		    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Inv',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='InvId' and dtl.DataKeyValue In(Select InvId From tblPatCountryApplication Where AppId=@DataKeyValue)				
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='ActId' and DataKeyValue In(Select ActId From tblPatActionDue Where AppId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			        tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			   Where main.SystemType = @systemtype AND main.DataKey='DDId' and DataKeyValue In(Select DDId From tblPatDueDate dd Inner Join tblPatActionDue ad on ad.ActId=dd.ActId Where ad.AppId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblPatCostTracking Where AppId=@DataKeyValue)

		Else If (@DataKey='InvId')
		BEGIN
			IF EXISTS ( SELECT 1 FROM tblPubOptions WHERE OptionSubKey = 'isInventionActionOn' AND OptionValue = 'yes')
			BEGIN
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
				Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'ActInv',DataKeyValue,main.ItemId,
				case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
				main.SignatureReviewed
				From tblLetLog AS main INNER JOIN
					tblLetMain s on s.LetId=main.LetId INNER JOIN
						tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
						tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
				Where main.SystemType = @systemtype AND main.DataKey='ActInvId' and DataKeyValue In(Select ActId From tblPatActionDueInv Where InvId=@DataKeyValue)
				Union
				Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'ActInv',DataKeyValue,main.ItemId,
				case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
				main.SignatureReviewed
				   From tblLetLog AS main INNER JOIN
						tblLetMain s on s.LetId=main.LetId INNER JOIN
						tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
						tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
				   Where main.SystemType = @systemtype AND main.DataKey='DDInvId' and DataKeyValue In(Select DDId From tblPatDueDateInv dd Inner Join tblPatActionDueInv ad on ad.ActId=dd.ActId Where ad.InvId=@DataKeyValue)
			END
			IF EXISTS ( SELECT 1 FROM tblPubOptions WHERE OptionSubKey = 'isInventionCostTrackingOn' AND OptionValue = 'yes')
			BEGIN
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
				Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'CostInv',DataKeyValue,main.ItemId,
				case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
				main.SignatureReviewed
				From tblLetLog AS main INNER JOIN
					tblLetMain s on s.LetId=main.LetId INNER JOIN
						tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
						tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
				Where main.SystemType = @systemtype AND main.DataKey='CostTrackInvId' and DataKeyValue In(Select CostTrackInvId From tblPatCostTrackingInv Where InvId=@DataKeyValue)
			END
		END
		Else If (@DataKey='TmkId')
		    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed) 
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='ActId' and DataKeyValue In(Select ActId From tblTmkActionDue Where TmkId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			        tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			   Where main.SystemType = @systemtype AND main.DataKey='DDId' and DataKeyValue In(Select DDId From tblTmkDueDate dd Inner Join tblTmkActionDue ad on ad.ActId=dd.ActId Where ad.TmkId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblTmkCostTracking Where TmkId=@DataKeyValue)

		Else If (@DataKey='MatId')
		    Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed) 
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='ActId' and DataKeyValue In(Select ActId From tblGMActionDue Where MatId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			        tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
			   Where main.SystemType = @systemtype AND main.DataKey='DDId' and DataKeyValue In(Select DDId From tblGMDueDate dd Inner Join tblGMActionDue ad on ad.ActId=dd.ActId Where ad.MatId=@DataKeyValue)
			Union
			Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Cost',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			From tblLetLog AS main INNER JOIN
			    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
            Where main.SystemType = @systemtype AND main.DataKey='CostTrackId' and DataKeyValue In(Select CostTrackId From tblGMCostTracking Where MatId=@DataKeyValue)

       Else If (@DataKey='ActId')
		Begin
		       Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
		            Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'Act',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			   	    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
               Where main.SystemType = @systemtype AND main.DataKey='DDId' and (
			   (@SystemType='P' and DataKeyValue In(Select DDId From tblPatDueDate Where ActId=@DataKeyValue)) or
			   (@SystemType='T' and DataKeyValue In(Select DDId From tblTmkDueDate Where ActId=@DataKeyValue)) or
			   (@SystemType='G' and DataKeyValue In(Select DDId From tblGMDueDate Where ActId=@DataKeyValue)) 
			   )
		End

		Else If (@DataKey='ActInvId')
		Begin
		       Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,ForSignature,SentToDocuSign,LogFile,SignatureQESetupId,SystemType,SignatureCompleted,EnvelopeId,SignatureReviewed ) 
		            Select Distinct 'Let', 'Letter', main.LetLogId, logLookup.CodeDesc, main.GenDate, main.GenBy,'ActInv',DataKeyValue,main.ItemId,
			case when @IsESignatureOn=1 and s.ForSignature=1 then 1 else 0 end,main.SentToDocuSign,main.LetFile,s.SignatureQESetupId,main.SystemType,main.SignatureCompleted,main.EnvelopeId,
			main.SignatureReviewed
			   From tblLetLog AS main INNER JOIN
			   	    tblLetMain s on s.LetId=main.LetId INNER JOIN
					tblLetLogDtl AS dtl ON main.LetLogId = dtl.LetLogId LEFT OUTER JOIN
					tblDoc_LogLookup AS logLookup ON main.LogLetId = logLookup.CodeId
               Where main.SystemType = @systemtype AND main.DataKey='DDInvId' and (
			   (@SystemType='P' and DataKeyValue In(Select DDId From tblPatDueDateInv Where ActId=@DataKeyValue))
			   )
		End

	End
    If Exists(Select 1 From tblPubOptions Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes') 
	Begin
	  	If @DocumentCode = 'All' Or @DocumentCode = 'EFS'
		Begin
					Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,LogFile,
					 ForSignature,SignatureQESetupId,SentToDocuSign,SystemType,SignatureCompleted,EnvelopeId,SignerAnchorCode, SignatureReviewed) 
					Select 'EFS', 'Electronic Forms', logMain.EfsLogId, 
							 Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
							 logMain.GenDate, logMain.GenBy,@ScreenCode,@DataKeyValue,logMain.ItemId,logMain.EfsFile,
							 efs.ForSignature,efs.SignatureQESetupId,logMain.SentToDocuSign,logMain.SystemType,logMain.SignatureCompleted,logMain.EnvelopeId,
							 efs.AnchorCode, logMain.SignatureReviewed
								From tblEFS_Log AS logMain LEFT OUTER JOIN
									  tblDoc_LogLookup AS logLookup ON logMain.LogEfsDocId = logLookup.CodeId LEFT JOIN
									  tblEFS efs on efs.DocDesc=logLookup.CodeDesc
									Where (logMain.SystemType = @SystemType) AND (logMain.DataKey = @DataKey) AND (logMain.DataKeyValue = @DataKeyValue) 
                
				    Update tmp Set tmp.SignerName=Case 
								When logMain.Signatory = 'Attorney1' Then atty1.AttorneyName
								When logMain.Signatory = 'Attorney2' Then atty2.AttorneyName
								When logMain.Signatory = 'Attorney3' Then atty3.AttorneyName
								When logMain.Signatory = 'Attorney4' Then atty4.AttorneyName
								When logMain.Signatory = 'Attorney5' Then atty5.AttorneyName
							End,
							tmp.SignerEmail=Case 
								When logMain.Signatory = 'Attorney1' Then atty1.Email
								When logMain.Signatory = 'Attorney2' Then atty2.Email
								When logMain.Signatory = 'Attorney3' Then atty3.Email
								When logMain.Signatory = 'Attorney4' Then atty4.Email
								When logMain.Signatory = 'Attorney5' Then atty5.Email
							End 
					From #LogTmp tmp Inner Join tblEFS_Log logMain With (NoLock) on logMain.EfsLogId=tmp.DocLogId 
					Inner Join tblPatCountryApplication ca With (NoLock) on ca.AppId=logMain.DataKeyValue 
					Inner Join tblPatInvention inv With (NoLock) on ca.InvId=inv.InvId
					Left Join tblAttorney as atty1 With (NoLock) On inv.Attorney1Id = atty1.AttorneyId
					Left Join tblAttorney as atty2 With (NoLock) On inv.Attorney2Id = atty2.AttorneyId
					Left Join tblAttorney as atty3 With (NoLock) On inv.Attorney3Id = atty3.AttorneyId
					Left Join tblAttorney as atty4 With (NoLock) On inv.Attorney4Id = atty4.AttorneyId
					Left Join tblAttorney as atty5 With (NoLock) On inv.Attorney5Id = atty5.AttorneyId
					Where tmp.DocumentCode='EFS'

       End
	End

	--Reminders begin
	Declare @UserName nvarchar(256) = Cast(SESSION_CONTEXT(N'UserName') as nvarchar(256))
	Declare @ShowReminders bit = Coalesce((Select 1 From tblPubOptions Where OptionKey = 'General' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), Cast(0 as bit))

	If @DocumentCode = 'All' Or @DocumentCode = 'REM'
	Begin
		If Coalesce((Select 1 From tblPubOptions Where OptionKey = 'AMS' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), @ShowReminders) = 1 And @SystemType='A' And
		Exists(Select 1 From tblCPiSystems Where Id = 'AMS' And IsEnabled = 1) And
		Exists(Select Top 1 1 From tblCPiUsers u Left Outer Join tblCPiUserSystemRoles r On u.Id = r.UserId Where (u.UserType In (3, 99) Or r.SystemId = 'AMS') and u.Email = @UserName)
		Begin
			If @DataKey='AnnId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblAMSRemLog AS [log] Inner Join
				tblAMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblAMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.CPIClient Inner Join
				tblAMSDue due On logDue.DueID = due.DueID 
				WHERE due.AnnID=@DataKeyValue
			Else If @DataKey='DueId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblAMSRemLog AS [log] Inner Join
				tblAMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblAMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.CPIClient
				WHERE logDue.DueID=@DataKeyValue
		End
		
		If Coalesce((Select 1 From tblPubOptions Where OptionKey = 'FF' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), @ShowReminders) = 1 And @SystemType='P' And
		Exists(Select 1 From tblCPiSystems Where Id = 'ForeignFiling' And IsEnabled = 1) And
		Exists(Select Top 1 1 From tblCPiUsers u Left Outer Join tblCPiUserSystemRoles r On u.Id = r.UserId Where (u.UserType In (3, 99) Or r.SystemId = 'ForeignFiling') and u.Email = @UserName)
		Begin
			If @DataKey='InvId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblFFRemLog AS [log] Inner Join
				tblFFRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblFFRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblPatDueDate patDue On logDue.DueID = patDue.DDId Inner Join
				tblPatActionDue patAct On patDue.ActId = patAct.ActId Inner Join
				tblPatCountryApplication patApp On patAct.AppId = patApp.AppId
				WHERE patApp.InvId=@DataKeyValue
			Else If @DataKey='AppId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblFFRemLog AS [log] Inner Join
				tblFFRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblFFRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblPatDueDate patDue On logDue.DueID = patDue.DDId Inner Join
				tblPatActionDue patAct On patDue.ActId = patAct.ActId
				WHERE patAct.AppId=@DataKeyValue
			Else If @DataKey='ActId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblFFRemLog AS [log] Inner Join
				tblFFRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblFFRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblPatDueDate patDue On logDue.DueID = patDue.DDId
				WHERE patDue.ActId=@DataKeyValue
		End
		
		If Coalesce((Select 1 From tblPubOptions Where OptionKey = 'RMS' And  OptionSubKey = 'ShowReminderCorrespondence' And OptionValue = 'yes'), @ShowReminders) = 1 And @SystemType='T' And
		Exists(Select 1 From tblCPiSystems Where Id = 'RMS' And IsEnabled = 1) And
		Exists(Select Top 1 1 From tblCPiUsers u Left Outer Join tblCPiUserSystemRoles r On u.Id = r.UserId Where (u.UserType In (3, 99) Or r.SystemId = 'RMS') and u.Email = @UserName)
		Begin
			If @DataKey='TmkId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblRMSRemLog AS [log] Inner Join
				tblRMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblRMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblTmkDueDate tmkDue On logDue.DueID = tmkDue.DDId Inner Join
				tblTmkActionDue tmkAct On tmkDue.ActId = tmkAct.ActId
				WHERE tmkAct.TmkId=@DataKeyValue
			Else If @DataKey='ActId'
				Insert Into #LogTmp ( DocumentCode, DocumentType, DocLogId, Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey ) 
				Select Distinct 'REM', 'Reminder', email.LogEmailID, email.[Subject] + ' | ' + email.ContactName +'', email.SentDate, [log].UserID,NULL,@DataKeyValue 
				From tblRMSRemLog AS [log] Inner Join
				tblRMSRemLogDue logDue On [log].RemID = logDue.RemID Inner Join
				tblRMSRemLogEmail email On email.RemID = [log].RemID And email.Client = logDue.Client Inner Join
				tblTmkDueDate tmkDue On logDue.DueID = tmkDue.DDId
				WHERE tmkDue.ActId=@DataKeyValue
		End
	End
	--Reminders end
		
	Set @sql = 'Select DocumentCode, DocumentType, DocLogId, Document + case when LogFile like ''%Signed.pdf'' then ''-Signed'' else '''' end as Document, GeneratedOn, GeneratedBy,ScreenCode,RecKey,ItemId,LogFile,
	            cast(case when isnull(ForSignature,0)=1 and LogFile like ''%Signed.pdf'' then 0 else isnull(ForSignature,0) end as bit)  as ForSignature,
	            isnull(SentToDocuSign,0) as SentToDocuSign,isnull(SignatureQESetupId,0) as SignatureQESetupId, SystemType,isnull(SignatureCompleted,0) as SignatureCompleted,EnvelopeId,
				SignerName,SignerEmail, SignerAnchorCode, isnull(SignatureReviewed,0) as SignatureReviewed From #LogTmp Order By GeneratedOn DESC'

	Exec (@sql)

End
GO

CREATE OR ALTER PROCEDURE [dbo].[procWebPatActionDueInvPrintScreen]
	(	@IDs varchar(max) = null
		, @PrintActionDueRemarks bit = null
		, @PrintDueDateRemarks bit = null
		, @PrintImage bit = 1
		, @PrintImageDetail bit = 0
		, @PrintGenDocs bit = 1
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

	DECLARE @t TABLE( [ActId] [int] NOT NULL PRIMARY KEY)

	INSERT INTO @t([ActId])
	SELECT DISTINCT [i].[ActId]
	FROM [dbo].[tblPatActionDueInv] [i] WITH (NOLOCK) 
	INNER JOIN [dbo].[fnSplitId](@Ids,'|') AS [t] ON [i].[ActId] = [t].[Id]

	SELECT MAX(DATA_OrderOfEntry) OVER(PARTITION BY [CaseNumber], [ActionType], [ActId]) AS DATA_MaxOrderOfEntry, *
				from
				(
	SELECT ROW_NUMBER() OVER(PARTITION BY [CaseNumber], [ActionType], [ActId] ORDER BY 
				MainTable.[CaseNumber], MainTable.[ActionType]
				, DD_ActId desc, Gen_ActId desc, Img_LinkId desc
				, DD_OrderOfEntry, Gen_OrderOfEntry, Img_LineNumber) AS DATA_OrderOfEntry, *
	FROM
	(
	-- 0 ActionsDue
	SELECT TOP 100 PERCENT [ad].[ActId], [ad].[CaseNumber]
		, [ad].[ActionType], [ad].[BaseDate], [ad].[ResponseDate]		
		, '' AS [RespOffice], [ad].[IsElectronic], [ad].[VerifyDate]
		, [i].[InvTitle] AS [Title]		
		, [i].[DisclosureStatus]
		, CASE	WHEN @PrintActionDueRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintActionDueRemarks = 0 THEN ''
				ELSE IIF(@ElementOutput=1, left(ISNULL([ad].[Remarks],''), 32767),ISNULL([ad].[Remarks],''))
		  END AS [Remarks]
		, [ad].[IsOfficeAction], [ad].[CreatedBy], [ad].[UpdatedBy], [ad].[DateCreated], [ad].[LastUpdate]
		, [att].[Attorney] AS Responsible
		, [DueDates] = CASE WHEN @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([dd].[ActionDue],'') 
								+ @FieldDelimiter+' '+ISNULL(FORMAT(dd.DueDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(dd.Indicator,'')
								+@FieldDelimiter+' '+ ISNULL(atty.AttorneyName,'')
								+@FieldDelimiter+' '+ ISNULL(FORMAT(dd.DateTaken,@SettingDateFormat,@SettingLanguageCode),'')
								+ CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 OR @PrintDueDateRemarks = 0 THEN ''
								ELSE @FieldDelimiter+' ' + ISNULL([dd].[Remarks],'') END
								)
								FROM [tblPatDueDateInv] [dd] WITH (NOLOCK)
								LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
								WHERE [dd].[ActId] = [ad].[ActId]
        						ORDER BY [dd].[DueDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
								ELSE '' END
		, [GenDocs] = CASE WHEN @PrintGenDocs <> 0 AND @ElementOutput=1 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+ char(10) + ISNULL([gd].Gen_DocType,'')
								+@FieldDelimiter+' '+ISNULL(gd.Gen_DocDesc,'')
								+@FieldDelimiter+' '+ISNULL(FORMAT(gd.Gen_GenDate,@SettingDateFormat,@SettingLanguageCode),'')
								+@FieldDelimiter+' '+ ISNULL(gd.Gen_GenBy,'') )
								FROM ( 
								Select [t].ActId As Gen_Id, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[ActId]
								INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActInvId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
								Where (logMain.SystemType = 'P') 
								Union
								Select [t].ActId As Gen_Id, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t] 
								INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActInvId') 
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
								Where (logMain.SystemType = 'P') 
								Union
								Select [t].ActId As Gen_Id, 'Electronic Forms' As Gen_DocType,
								Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
								logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
								From @t [t]
								INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActInvId')
								LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
								Where (logMain.SystemType = 'P') AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
								) AS gd 
								WHERE [gd].[Gen_Id] = [ad].[ActId]
        						ORDER BY [gd].[Gen_GenDate] desc
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
		, [Documents] = CASE WHEN @PrintImage <> 0 AND @PrintImageDetail=0 THEN
								LEFT(STUFF((SELECT ( @RecordDelimiter+' ' + ISNULL([img].[Img_ImageTitle],''))
								FROM ( 
								SELECT [t].[ActId] AS [Img_LinkId], [doc].[DocName] AS Img_ImageTitle
								FROM @t [t]
								INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActInvId' AND fd.DataKeyValue=t.ActId
								INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
								INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
								WHERE ([doc].[IsPrintOnReport] <> 0)
								) AS img
								WHERE img.[Img_LinkId] = ad.[ActId]
        						FOR XML PATH( '' ), TYPE).value('.', 'VARCHAR(MAX)'), 1, 2, ''), 32767)
							ELSE '' END
	FROM @t [t] 
	INNER JOIN [dbo].[tblPatActionDueInv] AS [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[ActId]
	INNER JOIN [dbo].[tblPatInvention] AS [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId] 
	LEFT JOIN [dbo].[tblAttorney] AS [att] WITH (NOLOCK) ON [ad].[ResponsibleID] = [att].[AttorneyID]
	
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [i].[RespOffice] in (Select RespOffice From @RespOfficeFilterP Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		) AS MainTable

	LEFT JOIN
	(select DATA_ActId = CASE WHEN DD_ActId IS NOT null THEN DD_ActId
							WHEN Gen_ActId IS NOT null THEN Gen_ActId
							WHEN Img_LinkId IS NOT null THEN Img_LinkId
					 END
	, * from( 	
	-- 1 DueDates
	SELECT TOP 100 PERCENT [dd].[ActId] AS DD_ActId, [dd].[DDId] AS DD_DDId
		, [dd].[ActionDue] AS DD_ActionDue, [dd].[DueDate] AS DD_DueDate, [dd].[Indicator] AS DD_Indicator
		, [atty].Attorney AS DD_Attorney, [atty].AttorneyName AS DD_AttorneyName, [dd].[DateTaken] AS DD_DateTaken
		, ISNULL(ic.value, '#ffffff') AS DD_IndicatorColor
		, CASE	WHEN @PrintDueDateRemarks IS NULL OR [xa].[isLimitedUser] <> 0 THEN NULL
				WHEN @PrintDueDateRemarks = 0 THEN ''
				ELSE ISNULL([dd].[Remarks],'')
		  END AS [DD_Remarks]
		  , ROW_NUMBER() OVER(PARTITION BY [dd].[ActId] ORDER BY [dd].[DueDate] ASC, [dd].[ActionDue]) AS DD_OrderOfEntry
	FROM @t [t]
	INNER JOIN [dbo].[tblPatActionDueInv] [ad] WITH (NOLOCK) ON [ad].[ActId] = [t].[ActId]
	INNER JOIN [dbo].[tblPatInvention] AS [i] WITH (NOLOCK) ON [ad].[InvId] = [i].[InvId] 
	INNER JOIN [dbo].[tblPatDueDateInv] [dd] WITH (NOLOCK) ON [dd].[ActId] = [ad].[ActId]
	LEFT JOIN #TempIndicatorColor ic ON ic.name = replace(dd.Indicator, substring(dd.Indicator, patindex('%[^a-zA-Z0-9]%', dd.Indicator), 1), '_')
	LEFT JOIN [dbo].[tblAttorney] [atty] WITH (NOLOCK) ON [dd].AttorneyID = [atty].AttorneyID
	cross apply ( values(
		cast(case when @IsLimitedUserP=1 Then 1
		when [i].[RespOffice] in (Select RespOffice From @RespOfficeFilterP Where RoleId='Limited') then 1 else 0 end as bit)
		) ) as xa(isLimitedUser)	-- Will be used when responsible office is on
		WHERE  @ElementOutput<>1
	) AS DueDates
	FULL OUTER JOIN

	-- 2 Images 
		(SELECT ImageTable.ParentId AS [Img_LinkId], ImageTable.LineNumber AS [Img_LineNumber], Image1,Image2,Image3,Image4,Image5,Title1,Title2,Title3,Title4,Title5 FROM
		(
		SELECT ParentId, LineNumber,[0] [Image1],[1] [Image2], [2] [Image3], [3] [Image4], [4] [Image5]
		FROM
		(
		SELECT ImageFile, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageFile = CASE WHEN ISNULL(fl.ThumbFileName, '')='' THEN 'logo_NoPreview.jpg' ELSE fl.ThumbFileName END
		, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as RowNumber, t.ActId AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActInvId' AND fd.DataKeyValue=t.ActId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageFile)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS ImageTable
		INNER JOIN 
		(
		SELECT ParentId, LineNumber,[0] [Title1],[1] [Title2], [2] [Title3], [3] [Title4], [4] [Title5]
		FROM
		(
		SELECT ImageTitle, (RowNumber-1)%5 RowNumber,  ROW_NUMBER() over (partition by (RowNumber-1)%5, ParentId order by FileId) LineNumber, ParentId
		FROM
		(SELECT ImageTitle = doc.DocName
		, ROW_NUMBER() over (partition by t.ActId order by fl.FileId) as RowNumber, t.ActId AS ParentId, fl.FileId
		FROM @t [t]
		INNER JOIN tblDocFolder [fd] WITH (NOLOCK) ON fd.SystemType='P' AND fd.DataKey='ActInvId' AND fd.DataKeyValue=t.ActId
		INNER JOIN tblDocDocument [doc] WITH (NOLOCK) ON doc.FolderId=fd.FolderId 
		INNER JOIN tblDocFile [fl] WITH (NOLOCK) ON doc.FileId=fl.FileId
		WHERE ([doc].[IsPrintOnReport] <> 0) AND @PrintImage <> 0 AND @PrintImageDetail<>0
		) AS SourceTable
		) AS T3
		PIVOT
		(
		max(ImageTitle)
		FOR RowNumber IN ([0],[1],[2],[3],[4])
		) AS PivotTable
		) AS TitleTable ON ImageTable.ParentId = TitleTable.ParentId AND ImageTable.LineNumber = TitleTable.LineNumber
		) AS Images
	ON 1=0
	FULL OUTER JOIN(
	SELECT * 
	, ROW_NUMBER() OVER(PARTITION BY Gen_ActId ORDER BY Gen_DocDesc) AS Gen_OrderOfEntry
	FROM
	(
	--8 GenDoc  
	Select [t].ActId As Gen_ActId, 'Letter' As Gen_DocType, logLookup.CodeDesc As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblLetLogDtl AS logDtl WITH (NOLOCK) ON logDtl.DataKeyValue = [t].[ActId]
		INNER JOIN dbo.tblLetLog AS logMain WITH (NoLock) ON logMain.LetLogId = logDtl.LetLogId And (logMain.DataKey = 'ActInvId') 
		 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup logLookup WITH (NOLOCK) ON logMain.LogLetId = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].ActId As Gen_ActId, 'Quick Email' As Gen_DocType, logMain.TemplateName As Gen_DocDesc, logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t] 
		INNER JOIN dbo.tblQELog AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActInvId') 
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.QESetupID = logLookup.CodeId
			Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1
	Union
	Select [t].ActId As Gen_ActId, 'Electronic Forms' As Gen_DocType,
		Gen_DocDesc = Left(logLookup.CodeDesc + Case When IsNull(logMain.PageNo,0) > 0 Then ' (' + cast(PageNo as varchar) + '/' +  cast([PageCount] as varchar) + ')' Else '' End, 500), 
		logMain.GenDate As Gen_GenDate, logMain.GenBy As Gen_GenBy
		From @t [t]
		INNER JOIN dbo.tblEFS_Log AS logMain WITH (NOLOCK) ON logMain.DataKeyValue = [t].[ActId] And (logMain.DataKey = 'ActInvId')
		LEFT OUTER JOIN dbo.tblDoc_LogLookup AS logLookup WITH (NOLOCK) ON logMain.LogEfsDocId = logLookup.CodeId
		Where (logMain.SystemType = 'P') AND (@PrintGenDocs <> 0) AND @ElementOutput<>1 
		AND Exists(Select 1 From tblPubOptions WITH (NOLOCK) Where OptionKey = 'General' And OptionSubkey = 'IsEFSOn' And OptionValue = 'yes')
	) AS GeneratedDocs
	) AS GenDocTable
	ON 1=0
	) AS SubTable
	ON MainTable.[ActId] = SubTable.DATA_ActId
	) AS DataTable
GO
/* Yi 20240120 end*/

/* ty 20240122 */
IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'SignatureFileId'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosure'))
BEGIN    
	ALTER TABLE tblDMSDisclosure
	ADD [SignatureFileId] [int] NULL	
END
GO


IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'_below_not_used'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosure'))
BEGIN    
	ALTER TABLE tblDMSDisclosure
	DROP COLUMN [_below_not_used]	
END
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'IsPendingSignature'
          AND Object_ID = Object_ID(N'dbo.tblDMSDisclosureStatus'))
BEGIN    
	ALTER TABLE tblDMSDisclosureStatus
	ADD [IsPendingSignature] [bit] NOT NULL	
	CONSTRAINT [DF_tblDMSDisclosureStatus_IsPendingSignature]  DEFAULT(0) WITH VALUES	
END
GO

UPDATE tblDMSDisclosureStatus
SET IsPendingSignature = 1, CanSubmit = 1
WHERE DisclosureStatus = 'Pending Signature'
GO
/* ty 20240122 */

/* jay 01/22/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-01-22'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 01/22/2024 end */