/*ronald 20240429*/
IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'NoOfClaims' AND Object_ID = Object_ID(N'dbo.tblPLSearchClaims'))
 begin
    ALTER TABLE tblPLSearchClaims
    Add NoOfClaims int
end
go

ALTER      PROCEDURE [dbo].[procPL_SaveUS_Claims]
  @Abstract varchar(max)=null,
  @Claims as TVP_RTSClaim readonly
  
as
Begin

  Set NoCount On;
  Declare @ClaimsAll varchar(max)
  Declare @PLAppId int
  Declare @NoOfClaims int

  Select Top 1 @PLAppID = PLAppId from @Claims
  Set @ClaimsAll=''
  Select @ClaimsAll = @ClaimsAll + Claim + '<br>' From @Claims
  Select @NoOfClaims = Count(*) From @Claims
  
  If Exists(Select 1 From tblPLSearchClaims Where PLAppId=@PLAppId)
     Update tblPLSearchClaims Set Claims=@ClaimsAll,NoOfClaims=@NoOfClaims, LastWebUpdate=getdate() Where PLAppId=@PLAppId
  Else
  Begin
      Insert Into tblPLSearchClaims(PLAppId,Claims,NoOfClaims,LastWebUpdate)
	  Values(@PLAppId,@ClaimsAll,@NoOfClaims, getdate())
  End

  If Exists(Select 1 From tblPLSearchAbstract Where PLAppId=@PLAppId)
     Update tblPLSearchAbstract Set Abstract=@Abstract,LastWebUpdate=getdate() Where PLAppId=@PLAppId
  Else
  Begin
      Insert Into tblPLSearchAbstract(PLAppId,Abstract,LastWebUpdate)
	  Values(@PLAppId,@Abstract,getdate())
  End
  
End
go

CREATE OR ALTER PROCEDURE [dbo].[procPLPTO_ClaimsCount]
	@AppId int, @NoOfClaims int output
AS
	Set NoCount On
	Select @NoOfClaims=NoOfClaims From tblPLSearchClaims t1 Inner Join tblPLSearch t2 on t1.PLAppId=t2.PLAppId Where t2.PMSAppId=@AppId

go
/*ronald 20240429 end*/


/* ty 20240429 */
--20240429
IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'ExRateUpdatedBy'
          AND Object_ID = Object_ID(N'dbo.tblCurrencyType'))
BEGIN    
	EXEC('
UPDATE tblCurrencyType SET ExchangeRate = 0.2722, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AED'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01378, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AFN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0106, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ALL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00257, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5495, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ANG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001173, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AOA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001141, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ARS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.6551, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AUD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5435, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AWG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5865, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4902, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.009091, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BDT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5472, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.6522, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BHD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003469, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BIF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7347, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1429, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BOB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1956, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BRL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01198, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BTN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0723, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BWP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.305, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BYN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4918, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7315, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.0959, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CHF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 39.405, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001058, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1381, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CNY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002576, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''COP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001981, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CRC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CUP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0096, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CVE'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0425, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CZK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005601, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DJF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1435, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DKK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01704, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00741, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ECS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06843, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02088, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EGP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01727, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ETB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.0703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4361, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FJD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.252, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FKP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2531, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3715, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GEL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0731, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GHS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.252, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GIP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0146, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000115, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GNF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1284, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GTQ'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.004752, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1278, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0404, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HNL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1419, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HRK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0075, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HTG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002731, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HUF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000615, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IDR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2652, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ILS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01198, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''INR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000763, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IQD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IRR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.007114, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ISK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00636, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.411, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JOD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.006377, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JPY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00738, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01125, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KGS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000246, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KHR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KMF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.17, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KPW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0007261, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KRW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 3.2461, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1976, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002259, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KZT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000467, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LAK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000011, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003368, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05353, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LSL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.205, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09889, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0563, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MDL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002237, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MGA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0173, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00047, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MMK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002916, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MNT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1239, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02526, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MRU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0215, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06452, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MVR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00057, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MWK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0585, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MXN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2096, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MYR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01558, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05353, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000737, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NIO'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09079, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NOK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00749, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NPR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5962, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.5971, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''OMR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.9998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PAB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2684, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PEN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2544, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PGK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01732, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00359, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2474, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PLN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000134, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PYG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2741, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''QAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.215, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RON'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00913, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01065, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RUB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000769, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RWF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2666, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.112, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06733, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SCR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SDG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0914, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7346, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SGD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2531, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000437, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SLL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001739, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SOS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02908, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04282, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''STN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1142, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SVC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00008, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SYP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05353, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SZL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02698, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''THB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0913, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TJS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2853, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TMT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3172, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4116, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0308, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TRY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1465, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TTD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03066, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003854, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02519, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UAH'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002618, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UGX'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02618, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UYU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00007957, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02745, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00003943, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00803, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VUV'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.352, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''WST'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00163, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XAF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3676, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XCD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001625, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XOF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00892, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XPF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003992, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''YER'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05353, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0373, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZMW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
')
END
GO

UPDATE i
SET i.IsEnabled = 0
FROM tblCPiMenuItems i
INNER JOIN tblCPiMenuPages p on i.PageId = p.Id
WHERE i.Title = 'EPO Document Mapping' AND p.Controller = 'EPODocumentMap'
GO
/* ty 20240429 end */

/* jay 05/06/2024 begin */
If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='IsCountryApplicationDocumentRoot'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'IsCountryApplicationDocumentRoot', 'no', 'yes/no - Allow country app to have own root doc folder?')
Else
	UPDATE tblPubOptions
	SET OptionValue = 'no'
	WHERE OptionKey='General' AND OptionSubKey='IsCountryApplicationDocumentRoot'

If(DB_NAME() = 'DemoCorpIManageRTPatTmkGnmV2R10')
	UPDATE tblPubOptions
	SET OptionValue = 'yes'
	WHERE OptionKey='General' AND OptionSubKey='IsCountryApplicationDocumentRoot'

GO

DECLARE @ReleaseDate varchar(10) = '2024-05-06'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 05/06/2024 end */