/* ty 20240401 */
UPDATE tblCPiWidgets
SET Title = 'Patent Center Download History'
WHERE Title LIKE 'PAIR Download History' AND ViewName = '_JobDownloadHistory' AND RepositoryMethodName = 'procWidgetPatPAIRDownloadHistory'
GO


--20240401
IF EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'ExRateUpdatedBy'
          AND Object_ID = Object_ID(N'dbo.tblCurrencyType'))
BEGIN    
	EXEC('
UPDATE tblCurrencyType SET ExchangeRate = 0.2723, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AED'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01403, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AFN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01039, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ALL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002519, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5495, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ANG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001182, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AOA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ARS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.649, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AUD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5435, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AWG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5865, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''AZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4902, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.009091, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BDT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5491, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.6525, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BHD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003474, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BIF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7393, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1427, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BOB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.198, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BRL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01199, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BTN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0725, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BWP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.305, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BYN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4918, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''BZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7362, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1044, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CHF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 37.684, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001016, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CLP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1383, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CNY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002586, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''COP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001978, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CRC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CUP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0097, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CVE'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04247, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''CZK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005601, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DJF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.144, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DKK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01684, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00739, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''DZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ECS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06864, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02119, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EGP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01754, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ETB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.074, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''EUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.4365, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FJD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2625, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''FKP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2564, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3697, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GEL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0752, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GHS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2625, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GIP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0147, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000115, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GNF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GTQ'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.004751, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''GYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1278, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0404, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HNL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1419, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HRK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0075, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HTG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002724, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''HUF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00006291, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IDR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2721, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ILS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01199, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''INR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000763, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IQD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000238, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''IRR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.007139, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ISK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00645, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JMD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.4085, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JOD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.006589, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''JPY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.007561, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01118, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KGS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000247, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KHR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002177, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KMF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00001195, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KPW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0007397, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KRW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 3.2488, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.1976, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.002232, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''KZT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000472, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LAK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000011, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LBP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003332, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.005128, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.05272, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LSL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.206, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''LYD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.09888, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0565, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MDL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002282, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MGA'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0174, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MKD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00047, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MMK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002907, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MNT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1239, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0252, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MRU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0215, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MUR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06452, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MVR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00057, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MWK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.06015, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MXN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2114, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MYR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01551, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''MZN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.053, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NAD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000766, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NGN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02703, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NIO'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0912, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NOK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00749, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NPR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.5946, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''NZD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 2.5973, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''OMR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.9998, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PAB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2675, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PEN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2576, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PGK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01777, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00359, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PKR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2508, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PLN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0001352, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''PYG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2741, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''QAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.216, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RON'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00917, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RSD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.01083, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RUB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.000773, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''RWF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2666, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.112, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SBD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.07154, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SCR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00166, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SDG'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0926, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SEK'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.7393, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SGD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 1.2599, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SHP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0000437, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SLL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001739, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SOS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.028, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SRD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.04296, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''STN'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1142, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SVC'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00008, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SYP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0527, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''SZL'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02733, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''THB'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0911, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TJS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.2857, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TMT'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3187, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.411, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TOP'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0312, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TRY'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.1465, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TTD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.03121, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TWD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0003891, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''TZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02548, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UAH'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0002574, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UGX'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02661, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UYU'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00007905, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''UZS'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.02756, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VES'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00004029, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VND'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00806, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''VUV'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.363, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''WST'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001605, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XAF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.3676, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XCD'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.001636, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XOF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.00895, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''XPF'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.003992, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''YER'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0527, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZAR'' AND ExRateUpdatedBy = ''CurrencyUpdate''
UPDATE tblCurrencyType SET ExchangeRate = 0.0397, ExRateLastUpdate = GETDATE() WHERE CurrencyType = ''ZMW'' AND ExRateUpdatedBy = ''CurrencyUpdate''
')
END
GO
/* ty 20240401 1oz Gold from Costco is on sale - 50% off*/

/* ronald 20240401*/
ALTER     PROC [dbo].[procFR_GenDoc_IDS] (
		@DocId int,
		@AppId int,
		@CreatedBy varchar(20)
)
As 
Begin
	Declare @Remarks nvarchar(max)
	Set @Remarks = 'This reference was added per the List of References Cited by Examiner on ' + FORMAT(getdate(), 'MMM dd yyyy')

	Set NoCount On
	

	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table
	
    --US references
	Select xtrk.* into #IDSUSDocsCited1  From tblFRIFWExtract  cross apply openjson(replace(replace(FieldData,'\"','"'),char(10),''),'$.Data') 
				With (
				DocNo varchar(50) '$.DocNo',
				DocDate varchar(10) '$.Date',
				InventorName varchar(100) '$.Name',
				CPCClass varchar(100) '$.CPCClass',
				USClass varchar(100) '$.USClass'
				)
			as xtrk Where FieldName='USDocs' and FieldData > '' and DocId=@DocId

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
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate() ,@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
           Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1 and len(t.DocNumber) < 11) and kd.DocNoTyp='P'

    --KD is empty and doc.number length <= 8
    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPatNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
           Where (t.KD is null or t.KD='') and
		   Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(replace(t.DocNumber,',','')) <=8)


    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and (kd.DocNoTyp <> 'P'  or len(t.DocNumber) >= 11)

    --KD is empty and doc.number length > 8
    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
	       Where (t.KD is null or t.KD='') and
		   Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) >= 11) 

    --Foreign references
	 Select * Into #IDSForeignDocsCited1 From tblFRIFWExtract  cross apply openjson(replace(replace(FieldData,'\"','"'),char(10),''),'$.Data') 
			With (
			DocNo varchar(50) '$.DocNo',
            DocDate varchar(10) '$.Date',
			Country varchar(5) '$.Country',
			InventorName varchar(100) '$.Name',
			CPCClass varchar(100) '$.CPCClass'
			)
		as xtrk Where FieldName='ForeignDocs' and FieldData > '' and DocId=@DocId
    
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
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@Remarks From #IDSForeignDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country=t.Country and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country=t.Country
   		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry=t.Country)
           and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@Remarks From #IDSForeignDocsCited t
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
		as xtrk Where FieldName='NPLDocs' and FieldData > '' and DocId=@DocId
    ) xtrk Where DocNo > ''

    Insert Into tblPatAppNonPatLiterature
       (AppId,NonPatLiteratureInfo, ActiveSwitch, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,Remarks)
    Select @AppId,t.NPL, 1, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@Remarks From #NPL t
       Where Not Exists(Select 1 From tblPatAppNonPatLiterature l Where l.AppId=@AppId And l.NonPatLiteratureInfo = t.NPL)
    
	
	Select cast(0 as bit) As Error, 0 As ExistingActions, 1 as ActionsAdded
End
go
ALTER    PROC [dbo].[procFR_GenIFW_IDS] (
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
	Declare @Remarks nvarchar(max)

	Set @Remarks = 'This reference was added per the List of References Cited by Examiner on ' + FORMAT(getdate(), 'MMM dd yyyy')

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
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
           Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1 and len(t.DocNumber) < 11) and kd.DocNoTyp='P'

    --KD is empty and doc.number length <= 8
    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPatNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate, @Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
           Where (t.KD is null or t.KD='') and
		   Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
   		   and (t.DocNumber is not null and t.DocNumber > '' and len(replace(t.DocNumber,',','')) <=8)

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and (kd.DocNoTyp <> 'P' or len(t.DocNumber) >= 11)

    --KD is empty and doc.number length > 8
    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate, @Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
	       Where (t.KD is null or t.KD='') and
		   Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) >= 11) 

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
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSForeignDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country=t.Country and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country=t.Country
   		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry=t.Country)
           and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSForeignDocsCited t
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
       (AppId,NonPatLiteratureInfo, ActiveSwitch, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.NonPatLiteratureID Into @NPLIds
    Select @AppId,t.NPL, 1, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #NPL t
       Where Not Exists(Select 1 From tblPatAppNonPatLiterature l Where l.AppId=@AppId And l.NonPatLiteratureInfo = t.NPL)

    Update tblPLSearchUSIFW Set AIActionGenDate = getdate() Where IFWId = @IFWId
	
	If Exists(Select 1 From @RelatedCasesIds)
	  exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@RelatedCasesIds, @Source='IDS'

    If Exists(Select 1 From @NPLIds)
	  exec procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS  @RelatedCasesIds=@NPLIds, @Source='NPL'

	Select cast(0 as bit) As Error, 0 As ExistingActions, 1 as ActionsAdded
End
go
/* ronald 20240401 end*/

/* yi 20240401 */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER PROCEDURE [dbo].[procWebPatInventorAwardsGenerate] (@AwardCriteriaId INT, @UserName NVARCHAR(20))
AS
SET NOCOUNT ON

DECLARE @CurrentTime DATETIME2(7) = GetDate()
DECLARE @BasedOn VARCHAR(20)
DECLARE @AwardType VARCHAR(20)

SELECT @BasedOn = BasedOn, @AwardType = AwardType
FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
INNER JOIN [tblPatInventorAwardType] [at] WITH (NOLOCK) ON ac.AwardTypeId = [at].AwardTypeId
WHERE ac.AwardCriteriaId = @AwardCriteriaId

IF @BasedOn = 'Filing'
BEGIN
	--INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	--SELECT CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = @AwardType, AwardDate = CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.FilDate ELSE ca.FilDate END, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
	--FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	--INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	--INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
	--INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
	--INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
	----LEFT JOIN [tblPatCountryApplication] caFirstFiled WITH (NOLOCK) ON ac.FirstFiled = 1 AND caFirstFiled.AppId IN (
	----		SELECT *
	----		FROM dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))
	----		)
	--OUTER APPLY (SELECT AppId, FilDate FROM dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))) caFirstFiled
	--INNER JOIN (
	--	SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
	--			PARTITION BY AppId ORDER BY OrderOfEntry
	--			)
	--	FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
	--	INNER JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
	--	WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
	--	) AS invt ON CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt.AppId
	--LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId AND iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
	--WHERE ac.AwardCriteriaId = @AwardCriteriaId AND ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate IS NULL OR ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR ca.FilDate <= ac.EffEndDate)) OR (ac.FirstFiled = 1 AND (ac.EffStartDate IS NULL OR caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR caFirstFiled.FilDate <= ac.EffEndDate))) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END = invt2.AppId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND iaa.AppId IS NULL AND st.ActiveSwitch = 1 AND ca.FilDate IS NOT NULL

	-- get all award case
	SELECT DISTINCT CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.AppId ELSE ca.AppId END AS AppID, AwardType = @AwardType, AwardDate = CASE WHEN ac.FirstFiled = 1 THEN caFirstFiled.FilDate ELSE ca.FilDate END, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId, ac.NoOfInventors, ac.MaxAmount, ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount
	INTO #FiledCase
	FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
	INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
	INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
	OUTER APPLY (
		SELECT AppId, FilDate
		FROM dbo.fnGetFirstFilingFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))
		) caFirstFiled
	WHERE ac.AwardCriteriaId = @AwardCriteriaId AND ((isnull(ac.FirstFiled, 0) = 0 AND ca.FilDate IS NOT NULL AND (ac.EffStartDate IS NULL OR ca.FilDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR ca.FilDate <= ac.EffEndDate)) OR (ac.FirstFiled = 1 AND (ac.EffStartDate IS NULL OR caFirstFiled.FilDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR caFirstFiled.FilDate <= ac.EffEndDate))) AND st.ActiveSwitch = 1 AND ca.FilDate IS NOT NULL

	-- append all award inventor
	SELECT c.*, [InventorId], OrderOfEntry, 0 AS Amount, 0 AS NoOfInventorsToAward
	INTO #FileAward
	FROM #FiledCase c
	INNER JOIN (
		SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
				PARTITION BY AppId ORDER BY OrderOfEntry
				)
		FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
		LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
		WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
		) AS invt ON c.AppId = invt.AppId AND OrderOfEntry <= c.NoOfInventors

	-- calculate NoOfInventorsToAward
	UPDATE #FileAward
	SET NoOfInventorsToAward = NoOfInventorsToAward.NoOfInventorsToAward
	FROM #FileAward
	INNER JOIN (
		SELECT AppID, MAX(OrderOfEntry) AS NoOfInventorsToAward
		FROM #FileAward
		GROUP BY AppID
		) NoOfInventorsToAward ON #FileAward.AppID = NoOfInventorsToAward.AppID

	-- calculate award
	UPDATE #FileAward
	SET Amount = [dbo].[fnGetInventorAwardAmount](MaxAmount, NULL, NoOfInventorsToAward, LeadAmount, IndividualAmount, IndividualMaxAmount, DivideMaxAmount, (CASE WHEN OrderOfEntry = 1 THEN 1 ELSE 0 END))

	-- delete old yet paid
	DELETE
	FROM tblPatInventorAppAward
	WHERE AwardCriteriaId = @AwardCriteriaId AND PaymentDate IS NULL

	-- insert new
	INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	SELECT awrd.[AppId], awrd.[InventorId], awrd.[Amount], awrd.[AwardType], awrd.[AwardDate], awrd.[CreatedBy], awrd.[UpdatedBy], awrd.[DateCreated], awrd.[LastUpdate], awrd.[AwardCriteriaId]
	FROM #FileAward awrd
	LEFT JOIN tblPatInventorAppAward iaa ON awrd.AppID = iaa.AppId AND awrd.InventorID = iaa.InventorId AND awrd.AwardCriteriaId = iaa.AwardCriteriaId
	WHERE iaa.AwardId IS NULL
END
ELSE IF @BasedOn = 'Issue'
BEGIN
	--INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	--SELECT DISTINCT CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = @AwardType, AwardDate = CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.IssDate ELSE ca.IssDate END, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
	--FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	--INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	--INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
	--INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
	--INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
	--OUTER APPLY (SELECT AppId, IssDate FROM dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))) caFirstGranted
	--INNER JOIN (
	--	SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
	--			PARTITION BY AppId ORDER BY OrderOfEntry
	--			)
	--	FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
	--	LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
	--	WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
	--	) AS invt ON CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt.AppId
	--LEFT JOIN tblPatInventorAppAward iaa ON CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = iaa.AppId AND invt.InventorID = iaa.InventorId AND iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
	--WHERE ac.AwardCriteriaId = @AwardCriteriaId AND ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate IS NULL OR ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR ca.IssDate <= ac.EffEndDate)) OR (ac.FirstGranted = 1 AND (ac.EffStartDate IS NULL OR caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR caFirstGranted.IssDate <= ac.EffEndDate))) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END = invt2.AppId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND iaa.AppId IS NULL AND st.ActiveSwitch = 1 AND ca.IssDate IS NOT NULL
	
	-- get all award case
	SELECT DISTINCT CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.AppId ELSE ca.AppId END AS AppID, AwardType = @AwardType, AwardDate = CASE WHEN ac.FirstGranted = 1 THEN caFirstGranted.IssDate ELSE ca.IssDate END, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId, ac.NoOfInventors, ac.MaxAmount, ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount
	INTO #IssuedCase
	FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
	INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
	INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
	OUTER APPLY (
		SELECT AppId, IssDate
		FROM dbo.fnGetFirstIssueFamilyAppIds(ca.AppId, isnull(ac.AwardCriteriaId, 0))
		) caFirstGranted
	WHERE ac.AwardCriteriaId = @AwardCriteriaId AND ((isnull(ac.FirstGranted, 0) = 0 AND ca.IssDate IS NOT NULL AND (ac.EffStartDate IS NULL OR ca.IssDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR ca.IssDate <= ac.EffEndDate)) OR (ac.FirstGranted = 1 AND (ac.EffStartDate IS NULL OR caFirstGranted.IssDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR caFirstGranted.IssDate <= ac.EffEndDate))) AND st.ActiveSwitch = 1 AND ca.IssDate IS NOT NULL

	-- append all award inventor
	SELECT c.*, [InventorId], OrderOfEntry, 0 AS Amount, 0 AS NoOfInventorsToAward
	INTO #IssueAward
	FROM #IssuedCase c
	INNER JOIN (
		SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
				PARTITION BY AppId ORDER BY OrderOfEntry
				)
		FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
		LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
		WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
		) AS invt ON c.AppId = invt.AppId AND OrderOfEntry <= c.NoOfInventors

	-- calculate NoOfInventorsToAward
	UPDATE #IssueAward
	SET NoOfInventorsToAward = NoOfInventorsToAward.NoOfInventorsToAward
	FROM #IssueAward
	INNER JOIN (
		SELECT AppID, MAX(OrderOfEntry) AS NoOfInventorsToAward
		FROM #IssueAward
		GROUP BY AppID
		) NoOfInventorsToAward ON #IssueAward.AppID = NoOfInventorsToAward.AppID

	-- calculate award
	UPDATE #IssueAward
	SET Amount = [dbo].[fnGetInventorAwardAmount](MaxAmount, NULL, NoOfInventorsToAward, LeadAmount, IndividualAmount, IndividualMaxAmount, DivideMaxAmount, (CASE WHEN OrderOfEntry = 1 THEN 1 ELSE 0 END))

	-- delete old yet paid
	DELETE
	FROM tblPatInventorAppAward
	WHERE AwardCriteriaId = @AwardCriteriaId AND PaymentDate IS NULL

	-- insert new
	INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	SELECT awrd.[AppId], awrd.[InventorId], awrd.[Amount], awrd.[AwardType], awrd.[AwardDate], awrd.[CreatedBy], awrd.[UpdatedBy], awrd.[DateCreated], awrd.[LastUpdate], awrd.[AwardCriteriaId]
	FROM #IssueAward awrd
	LEFT JOIN tblPatInventorAppAward iaa ON awrd.AppID = iaa.AppId AND awrd.InventorID = iaa.InventorId AND awrd.AwardCriteriaId = iaa.AwardCriteriaId
	WHERE iaa.AwardId IS NULL
END
ELSE IF @BasedOn = 'Disclosure'
BEGIN
	--INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	--SELECT ca.AppId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = @AwardType, AwardDate = i.DisclosureDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
	--FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	--INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	--INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
	--INNER JOIN (
	--	SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
	--			PARTITION BY AppId ORDER BY OrderOfEntry
	--			)
	--	FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
	--	LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
	--	WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
	--	) AS invt ON ca.AppId = invt.AppId
	--INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
	--INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
	--LEFT JOIN tblPatInventorAppAward iaa ON ca.AppId = iaa.AppId AND invt.InventorID = iaa.InventorId AND iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
	--WHERE ac.AwardCriteriaId = @AwardCriteriaId AND (ac.EffStartDate IS NULL OR i.DisclosureDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR i.DisclosureDate <= ac.EffEndDate) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblPatInventorApp] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt2.EligibleForBasicAward = 1 AND invt3.EligibleForBasicAward = 1 AND ca.AppId = invt2.AppId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND iaa.AppId IS NULL AND st.ActiveSwitch = 1 AND i.DisclosureDate IS NOT NULL

	-- get all award case
	SELECT DISTINCT ca.AppId, AwardType = @AwardType, AwardDate = i.DisclosureDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId, ac.NoOfInventors, ac.MaxAmount, ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount
	INTO #DisclosuredCase
	FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	INNER JOIN [tblPatCountryApplication] ca WITH (NOLOCK) ON (ac.Country IS NULL OR ac.Country = ca.Country) AND (ac.CaseType IS NULL OR ac.CaseType = ca.CaseType)
	INNER JOIN [tblPatApplicationStatus] st WITH (NOLOCK) ON ca.ApplicationStatus = st.ApplicationStatus
	INNER JOIN tblPatInvention i WITH (NOLOCK) ON ca.InvId = i.InvId AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(i.ClientID AS VARCHAR(20)) + ',%')
	WHERE ac.AwardCriteriaId = @AwardCriteriaId AND (ac.EffStartDate IS NULL OR i.DisclosureDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR i.DisclosureDate <= ac.EffEndDate) AND st.ActiveSwitch = 1 AND i.DisclosureDate IS NOT NULL

	-- append all award inventor
	SELECT c.*, [InventorId], OrderOfEntry, 0 AS Amount, 0 AS NoOfInventorsToAward
	INTO #DisclosureAward
	FROM #DisclosuredCase c
	INNER JOIN (
		SELECT invtapp.InventorID, AppId, OrderOfEntry = ROW_NUMBER() OVER (
				PARTITION BY AppId ORDER BY OrderOfEntry
				)
		FROM [tblPatInventorApp] invtapp WITH (NOLOCK)
		LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
		WHERE invtapp.EligibleForBasicAward = 1 AND invt.EligibleForBasicAward = 1
		) AS invt ON c.AppId = invt.AppId AND OrderOfEntry <= c.NoOfInventors

	-- calculate NoOfInventorsToAward
	UPDATE #DisclosureAward
	SET NoOfInventorsToAward = NoOfInventorsToAward.NoOfInventorsToAward
	FROM #DisclosureAward
	INNER JOIN (
		SELECT AppID, MAX(OrderOfEntry) AS NoOfInventorsToAward
		FROM #DisclosureAward
		GROUP BY AppID
		) NoOfInventorsToAward ON #DisclosureAward.AppID = NoOfInventorsToAward.AppID

	-- calculate award
	UPDATE #DisclosureAward
	SET Amount = [dbo].[fnGetInventorAwardAmount](MaxAmount, NULL, NoOfInventorsToAward, LeadAmount, IndividualAmount, IndividualMaxAmount, DivideMaxAmount, (CASE WHEN OrderOfEntry = 1 THEN 1 ELSE 0 END))

	-- delete old yet paid
	DELETE
	FROM tblPatInventorAppAward
	WHERE AwardCriteriaId = @AwardCriteriaId AND PaymentDate IS NULL

	-- insert new
	INSERT INTO [tblPatInventorAppAward] ([AppId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	SELECT awrd.[AppId], awrd.[InventorId], awrd.[Amount], awrd.[AwardType], awrd.[AwardDate], awrd.[CreatedBy], awrd.[UpdatedBy], awrd.[DateCreated], awrd.[LastUpdate], awrd.[AwardCriteriaId]
	FROM #DisclosureAward awrd
	LEFT JOIN tblPatInventorAppAward iaa ON awrd.AppID = iaa.AppId AND awrd.InventorID = iaa.InventorId AND awrd.AwardCriteriaId = iaa.AwardCriteriaId
END
ELSE IF @BasedOn = 'Submission'
BEGIN
	--INSERT INTO [tblPatInventorDMSAward] ([DMSId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	--SELECT d.DMSId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = @AwardType, AwardDate = d.SubmittedDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
	--FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	--INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	--INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.SubmittedDate IS NOT NULL AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(d.ClientID AS VARCHAR(20)) + ',%')
	--INNER JOIN (
	--	SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() OVER (
	--			PARTITION BY DMSId ORDER BY OrderOfEntry
	--			)
	--	FROM [tblDMSInventor] invtdms WITH (NOLOCK)
	--	LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID
	--	WHERE invt.EligibleForBasicAward = 1
	--	) AS invt ON d.DMSId = invt.DMSId
	--LEFT JOIN tblPatInventorDMSAward iaa ON d.DMSId = iaa.DMSId AND invt.InventorID = iaa.InventorId AND iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
	--WHERE ac.AwardCriteriaId = @AwardCriteriaId AND d.SubmittedDate IS NOT NULL AND (ac.EffStartDate IS NULL OR d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR d.SubmittedDate <= ac.EffEndDate) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND iaa.DMSId IS NULL
	
	-- get all award case
	SELECT DISTINCT DMSId, AwardType = @AwardType, AwardDate = d.SubmittedDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId, ac.NoOfInventors, ac.MaxAmount, ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount
	INTO #SubmittedCase
	FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.SubmittedDate IS NOT NULL AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(d.ClientID AS VARCHAR(20)) + ',%')
	WHERE ac.AwardCriteriaId = @AwardCriteriaId AND (ac.EffStartDate IS NULL OR d.SubmittedDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR d.SubmittedDate <= ac.EffEndDate) AND d.SubmittedDate IS NOT NULL

	-- append all award inventor
	SELECT c.*, [InventorId], OrderOfEntry, 0 AS Amount, 0 AS NoOfInventorsToAward
	INTO #SubmissionAward
	FROM #SubmittedCase c
	INNER JOIN (
		SELECT invtapp.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() OVER (
				PARTITION BY DMSId ORDER BY OrderOfEntry
				)
		FROM [tblDMSInventor] invtapp WITH (NOLOCK)
		LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
		WHERE invt.EligibleForBasicAward = 1
		) AS invt ON c.DMSId = invt.DMSId AND OrderOfEntry <= c.NoOfInventors

	-- calculate NoOfInventorsToAward
	UPDATE #SubmissionAward
	SET NoOfInventorsToAward = NoOfInventorsToAward.NoOfInventorsToAward
	FROM #SubmissionAward
	INNER JOIN (
		SELECT DMSId, MAX(OrderOfEntry) AS NoOfInventorsToAward
		FROM #SubmissionAward
		GROUP BY DMSId
		) NoOfInventorsToAward ON #SubmissionAward.DMSId = NoOfInventorsToAward.DMSId

	-- calculate award
	UPDATE #SubmissionAward
	SET Amount = [dbo].[fnGetInventorAwardAmount](MaxAmount, NULL, NoOfInventorsToAward, LeadAmount, IndividualAmount, IndividualMaxAmount, DivideMaxAmount, (CASE WHEN OrderOfEntry = 1 THEN 1 ELSE 0 END))

	-- delete old yet paid
	DELETE
	FROM tblPatInventorDMSAward
	WHERE AwardCriteriaId = @AwardCriteriaId AND PaymentDate IS NULL

	-- insert new
	INSERT INTO [tblPatInventorDMSAward] ([DMSId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	SELECT awrd.[DMSId], awrd.[InventorId], awrd.[Amount], awrd.[AwardType], awrd.[AwardDate], awrd.[CreatedBy], awrd.[UpdatedBy], awrd.[DateCreated], awrd.[LastUpdate], awrd.[AwardCriteriaId]
	FROM #SubmissionAward awrd
	LEFT JOIN tblPatInventorDMSAward iaa ON awrd.DMSId = iaa.DMSId AND awrd.InventorID = iaa.InventorId AND awrd.AwardCriteriaId = iaa.AwardCriteriaId
END
ELSE IF @BasedOn = 'Recommendation'
BEGIN
	--INSERT INTO [tblPatInventorDMSAward] ([DMSId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	--SELECT d.DMSId, invt.InventorID, Amount = dbo.fnGetInventorAwardAmount(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)), AwardType = @AwardType, AwardDate = d.RecommendationDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId
	--FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	--INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	--INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.RecommendationDate IS NOT NULL AND (ac.Recommendation IS NULL OR ac.Recommendation = d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(d.ClientID AS VARCHAR(20)) + ',%')
	--INNER JOIN (
	--	SELECT invtdms.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() OVER (
	--			PARTITION BY DMSId ORDER BY OrderOfEntry
	--			)
	--	FROM [tblDMSInventor] invtdms WITH (NOLOCK)
	--	LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtdms.InventorID = invt.InventorID
	--	WHERE invt.EligibleForBasicAward = 1
	--	) AS invt ON d.DMSId = invt.DMSId
	--LEFT JOIN tblPatInventorDMSAward iaa ON d.DMSId = iaa.DMSId AND invt.InventorID = iaa.InventorId AND iaa.AwardCriteriaId = @AwardCriteriaId AND iaa.AwardType = @AwardType
	--WHERE ac.AwardCriteriaId = @AwardCriteriaId AND d.RecommendationDate IS NOT NULL AND (ac.EffStartDate IS NULL OR d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR d.RecommendationDate <= ac.EffEndDate) AND invt.OrderOfEntry <= dbo.fnGetNoOfInventorToAward(ac.MaxAmount, aty.MaxAmount, (
	--			CASE WHEN (
	--						SELECT Count(invt2.InventorId)
	--						FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--						INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--						WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--						) <= ac.NoOfInventors THEN (
	--							SELECT Count(invt2.InventorId)
	--							FROM [tblDMSInventor] invt2 WITH (NOLOCK)
	--							INNER JOIN [tblPatInventor] invt3 WITH (NOLOCK) ON invt2.InventorID = invt3.InventorID
	--							WHERE invt3.EligibleForBasicAward = 1 AND d.DMSId = invt2.DMSId
	--							) ELSE ac.NoOfInventors END
	--			), ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount, (CASE WHEN invt.OrderOfEntry = 1 THEN 1 ELSE 0 END)) AND iaa.DMSId IS NULL
		-- get all award case
	SELECT DISTINCT DMSId, AwardType = @AwardType, AwardDate = d.RecommendationDate, CreatedBy = @UserName, UpdatedBy = @UserName, DateCreated = @CurrentTime, LastUpdate = @CurrentTime, ac.AwardCriteriaId, ac.NoOfInventors, ac.MaxAmount, ac.LeadAmount, ac.IndividualAmount, ac.IndividualMaxAmount, ac.DivideMaxAmount
	INTO #RecommendedCase
	FROM [tblPatInventorAwardCriteria] ac WITH (NOLOCK)
	INNER JOIN [tblPatInventorAwardType] [aty] WITH (NOLOCK) ON ac.AwardTypeId = aty.AwardTypeId
	INNER JOIN tblDMSDisclosure d WITH (NOLOCK) ON d.RecommendationDate IS NOT NULL AND (ac.Recommendation IS NULL OR ac.Recommendation = d.Recommendation) AND (aty.ClientIds IS NULL OR ',' + aty.ClientIds + ',' LIKE '%,' + Cast(d.ClientID AS VARCHAR(20)) + ',%')
	WHERE ac.AwardCriteriaId = @AwardCriteriaId AND (ac.EffStartDate IS NULL OR d.RecommendationDate >= ac.EffStartDate) AND (ac.EffEndDate IS NULL OR d.RecommendationDate <= ac.EffEndDate) AND d.RecommendationDate IS NOT NULL

	-- append all award inventor
	SELECT c.*, [InventorId], OrderOfEntry, 0 AS Amount, 0 AS NoOfInventorsToAward
	INTO #RecommendationAward
	FROM #RecommendedCase c
	INNER JOIN (
		SELECT invtapp.InventorID, DMSId, OrderOfEntry = ROW_NUMBER() OVER (
				PARTITION BY DMSId ORDER BY OrderOfEntry
				)
		FROM [tblDMSInventor] invtapp WITH (NOLOCK)
		LEFT JOIN tblPatInventor invt WITH (NOLOCK) ON invtapp.InventorID = invt.InventorID
		WHERE invt.EligibleForBasicAward = 1
		) AS invt ON c.DMSId = invt.DMSId AND OrderOfEntry <= c.NoOfInventors

	-- calculate NoOfInventorsToAward
	UPDATE #RecommendationAward
	SET NoOfInventorsToAward = NoOfInventorsToAward.NoOfInventorsToAward
	FROM #RecommendationAward
	INNER JOIN (
		SELECT DMSId, MAX(OrderOfEntry) AS NoOfInventorsToAward
		FROM #RecommendationAward
		GROUP BY DMSId
		) NoOfInventorsToAward ON #RecommendationAward.DMSId = NoOfInventorsToAward.DMSId

	-- calculate award
	UPDATE #RecommendationAward
	SET Amount = [dbo].[fnGetInventorAwardAmount](MaxAmount, NULL, NoOfInventorsToAward, LeadAmount, IndividualAmount, IndividualMaxAmount, DivideMaxAmount, (CASE WHEN OrderOfEntry = 1 THEN 1 ELSE 0 END))

	-- delete old yet paid
	DELETE
	FROM tblPatInventorDMSAward
	WHERE AwardCriteriaId = @AwardCriteriaId AND PaymentDate IS NULL

	-- insert new
	INSERT INTO [tblPatInventorDMSAward] ([DMSId], [InventorId], [Amount], [AwardType], [AwardDate], [CreatedBy], [UpdatedBy], [DateCreated], [LastUpdate], [AwardCriteriaId])
	SELECT awrd.[DMSId], awrd.[InventorId], awrd.[Amount], awrd.[AwardType], awrd.[AwardDate], awrd.[CreatedBy], awrd.[UpdatedBy], awrd.[DateCreated], awrd.[LastUpdate], awrd.[AwardCriteriaId]
	FROM #RecommendationAward awrd
	LEFT JOIN tblPatInventorDMSAward iaa ON awrd.DMSId = iaa.DMSId AND awrd.InventorID = iaa.InventorId AND awrd.AwardCriteriaId = iaa.AwardCriteriaId
END
GO
/* yi 20240401 end */

/* ronald 20240402*/

CREATE OR ALTER   PROCEDURE [dbo].[procPatWorkflowIndicator]
(
	@ActIds as TVP_RecId readonly
)
AS
Begin
	Insert Into tblPatDueDate(ActId,ActionDue,DueDate,Indicator,AttorneyID,CreatedBy,DateCreated,UpdatedBy,LastUpdate)
	Select t4.ActId,t1.ActionDue,DATEADD(DAY,t1.Dy,DATEADD(MONTH,t1.Mo,DATEADD(YEAR,t1.Yr,t4.DueDate))) as DueDate,
	t1.Indicator,t4.ResponsibleID, t4.CreatedBy, t4.DateCreated, t4.CreatedBy, t4.DateCreated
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

CREATE OR ALTER    PROCEDURE [dbo].[procTmkWorkflowIndicator]
(
	@ActIds as TVP_RecId readonly
)
AS
Begin
	Insert Into tblTmkDueDate(ActId,ActionDue,DueDate,Indicator,AttorneyID,CreatedBy,DateCreated,UpdatedBy,LastUpdate)
	Select t4.ActId,t1.ActionDue,DATEADD(DAY,t1.Dy,DATEADD(MONTH,t1.Mo,DATEADD(YEAR,t1.Yr,t4.DueDate))) as DueDate,
	t1.Indicator,t4.ResponsibleID, t4.CreatedBy, t4.DateCreated, t4.CreatedBy, t4.DateCreated
	 From tblTmkWorkflowActionParameter t1 Inner Join tblTmkWorkflow t2 on t1.WrkId=t2.WrkId and t2.ActiveSwitch=1
	Inner Join tblTmkIndicator t3 on t3.IndicatorId=t2.TriggerValueId
	cross Apply(Select ad.ActId, dd.DueDate,ad.ResponsibleId,ad.CreatedBy,ad.DateCreated From tblTmkActionDue ad Inner Join tblTmkDueDate dd on dd.ActId=ad.ActId 
	Inner Join @ActIds actIds on actIds.Id=ad.ActId
	Inner Join tblTmkTrademark tmk on tmk.TmkId=ad.TmkId 
	Where dd.Indicator=t3.Indicator And t1.ActionDue <> dd.ActionDue and
	(isnull(t2.ClientFilter,'')='' or t2.ClientFilter like '%|'+cast(tmk.ClientId as varchar)+'|%') and
	(isnull(t2.CountryFilter,'')='' or t2.CountryFilter like '%|'+tmk.Country+'|%') and
	(isnull(t2.CaseTypeFilter,'')='' or t2.CaseTypeFilter like '%|'+tmk.CaseType+'|%') and
	(isnull(t2.RespOfficeFilter,'')='' or t2.RespOfficeFilter like '%|'+tmk.RespOffice+'|%') and

	(isnull(t2.AttorneyFilter,'')='' or (
		t2.AttorneyFilter like '%|'+cast(tmk.Attorney1Id as varchar)+'|%' or
		t2.AttorneyFilter like '%|'+cast(tmk.Attorney2Id as varchar)+'|%' or
		t2.AttorneyFilter like '%|'+cast(tmk.Attorney3Id as varchar)+'|%' or 
		t2.AttorneyFilter like '%|'+cast(tmk.Attorney3Id as varchar)+'|%' or
		t2.AttorneyFilter like '%|'+cast(tmk.Attorney5Id as varchar)+'|%'
	))
	) t4
	Where Not Exists(Select 1 From tblTmkDueDate dd Where dd.ActId=t4.ActId and dd.ActionDue=t1.ActionDue and dd.DueDate=DATEADD(DAY,t1.Dy,DATEADD(MONTH,t1.Mo,DATEADD(YEAR,t1.Yr,t4.DueDate))))
End
go


CREATE OR ALTER     TRIGGER [dbo].[tblClient_Update_SyncTrn] ON [dbo].[tblClient]
   AFTER Update
As

Update inv Set inv.LastUpdate=getdate(),inv.UpdatedBy=i.UpdatedBy From tblPatInvention inv Inner Join inserted i on i.ClientId=inv.ClientId
Inner Join deleted d on d.ClientId=i.ClientId Where i.Client<>d.Client 

Update inv Set inv.LastUpdate=getdate(),inv.UpdatedBy=i.UpdatedBy From tblPatInvention inv Inner Join inserted i on i.ClientId=inv.ClientId
Inner Join deleted d on d.ClientId=i.ClientId Where isnull(i.ClientPaidThruCPi,0)<>isnull(d.ClientPaidThruCPi,0)

Update ca Set ca.LastUpdate=getdate(),ca.UpdatedBy=i.UpdatedBy From tblPatCountryApplication ca Inner Join tblPatInvention inv on ca.InvId=inv.InvID
Inner Join inserted i on i.ClientId=inv.ClientId
Inner Join deleted d on d.ClientId=i.ClientId Where isnull(i.ClientPaidThruCPi,0)<>isnull(d.ClientPaidThruCPi,0)

go

CREATE OR ALTER     TRIGGER [dbo].[tblAgent_Update_SyncTrn] ON [dbo].[tblAgent]
   AFTER Update
As

Update ca Set ca.LastUpdate=getdate(),ca.UpdatedBy=i.UpdatedBy From tblPatCountryApplication ca Inner Join inserted i on i.AgentId=ca.AgentId
Inner Join deleted d on d.AgentId=i.AgentId Where i.Agent<>d.Agent
GO


CREATE OR ALTER PROCEDURE [dbo].[procPL_UpdatePMS_Data]
  @JobId int
AS
BEGIN

  Declare @LastUpdate datetime
  Set @LastUpdate = getdate()

  Declare @UserId varchar(20)
  Set @UserId = 'PO'

  Select  pto.AppId AS PMSAppID,
			pto.PLAppID,
			OrderOfEntry,
			pto.CaseNumber,
			pto.SubCase,
			pto.SearchAction,
			pto.ActionType AS PMSActionType,
			pto.ActionDue AS PMSActionDue,
			pto.PMSIndicator,
			pto.Country,
			pto.CaseType,
			pto.BaseDate,
			pto.PTODueDate AS DueDate,
			pto.DateCompleted,
			case when IsNull(pto.Remarks, '') like '' then '' else 'Patent Links Remarks: ' + convert(varchar(1900), pto.Remarks) end as Remarks,
			@JobId as JobId,
			1 as UpdateOK into #tmpPLUpdAction
            From vwPLActionPTO_duedate pto
			Left Join vwPLActionPMS_duedate pms ON (pto.AppId = pms.AppId) 
				AND (pto.ActionType = pms.ActionType) 
				AND (pto.ActionDue = pms.ActionDue)
				AND (pto.BaseDate = pms.BaseDate)
			Inner Join tblPLDLoadJobDataSourceHistory t1 on pto.PLAppId = t1.PLAppId
		Where (t1.JobId = @JobId Or t1.JobId In(Select top 10 JobId From tblPLJob order by JobId desc))
			and t1.Processed = 1 
			and pms.AppId Is Null
			and pto.IncludeUpdate = 1

  If Exists(Select 1 From tblPubOptions Where OptionKey='RTS' and OptionSubkey='AutoAddUnMapAIActions' And (OptionValue in ('yes', 'true', '1', '-1')))
  Begin
     Declare @Term int
     Select @Term = cast(OptionValue as int) From tblPubOptions Where OptionKey = 'RTS' And OptionSubKey = 'AutoAddUnMapAIActionsTermMonth'
     Set @Term = IsNull(@Term, 3)

	 Insert Into #tmpPLUpdAction(PMSAppID, pto.PLAppID, OrderOfEntry, pto.CaseNumber,pto.SubCase,pto.SearchAction,PMSActionType,PMSActionDue,pto.PMSIndicator,pto.Country,pto.CaseType, pto.BaseDate,	DueDate, JobId,UpdateOK)
     Select pto.AppID, pto.PLAppID, OrderOfEntry, pto.CaseNumber,pto.SubCase,pto.SearchAction,pto.SearchAction,pto.SearchAction,pto.Indicator,pto.Country,pto.CaseType, pto.BaseDate,	
            DateAdd(MONTH,@Term,pto.BaseDate), JobId, 1
            From vwPLActionPTO_duedate_UnMapAIAction pto
			Left Join vwPLActionPMS_duedate pms ON (pto.AppId = pms.AppId) 
				AND (pto.SearchAction = pms.ActionType) 
				AND (pto.SearchAction = pms.ActionDue)
				AND (pto.BaseDate = pms.BaseDate)
			Inner Join tblPLDLoadJobDataSourceHistory t1 on pto.PLAppId = t1.PLAppId
		Where t1.JobId = @JobId 
			and t1.Processed = 1 
			and pms.AppId Is Null
  End

  --in case AI extraction ran first
  Delete t From #tmpPLUpdAction t Where Exists(Select 1 From tblPatActionDue act Where act.AppId=t.PMSAppID and act.BaseDate=t.BaseDate and act.CreatedBy='PO'
  And act.ActionType In 
  (Select  frActMapPat.PMSActionType  From dbo.tblPLMapActionDueSource AS src 
	Inner Join dbo.tblPLMapActionDocument AS doc ON src.MapCountry = doc.Country AND src.MapSearchAction = doc.SearchAction 
	Inner Join dbo.tblFRIFWDocType AS frDocType ON doc.DocumentDescription = frDocType.DocDesc 
	Inner Join tblFRIFWActMap as frActMap on frDocType.DocTypeId=frActMap.DocTypeId
	Inner Join tblFRIFWActMapPat as frActMapPat on frActMap.MapHdrId=frActMapPat.MapHdrId Where (frDocType.IsEnabled = 1))
  )

  --date completed (repeating entries considered)
  Update act Set act.DateCompleted = src.DateCompleted From #tmpPLUpdAction act
	Inner Join
	(Select t1.PLAppId, t2.DtnAction, t3.BaseDate, t1.BaseDate as DateCompleted, 
	row_number() Over(Partition By t1.PLAppId, t2.DtnAction, t3.BaseDate Order By t1.BaseDate) as Rank
	 From tblPLSearchAction t1 Inner Join 
	(Select dateSrc.MapCountry, dateSrc.MapSearchAction as SourceAction, dateDtn.MapSearchAction as DtnAction From tblPLMapActionClose cl
		Inner Join tblPLMapActionDueSource dateSrc With (Nolock) on cl.MapSourceId=dateSrc.MapSourceId
		Inner Join tblPLMapActionDueSource dateDtn With (Nolock) on cl.CloseSourceID=dateDtn.MapSourceId) t2 on t1.SearchAction=t2.SourceAction
	Inner Join	tblPLSearchAction t3 With (Nolock) On  t1.PLAppId=t3.PLAppId and t3.SearchAction=t2.DtnAction Where t1.BaseDate >= t3.BaseDate) src
	On act.PLAppId=src.PLAppId and act.SearchAction=src.DtnAction and act.BaseDate=src.BaseDate Where src.Rank=1


  Declare @ActionCutOffMonths varchar(10)
  Select @ActionCutOffMonths = OptionValue From tblPubOptions Where OptionKey = 'RTS' and OptionSubKey = 'ActionCutOffDate'
  Select @ActionCutOffMonths = isnull(@ActionCutOffMonths,6)

  Declare @ActionCutOffDate datetime
  Set @ActionCutOffDate = dateadd(month, -convert(int, @ActionCutOffMonths), getdate())

  --discard actions that are not needed
  If IsDate(@ActionCutOffDate) = 1
	 Delete From #tmpPLUpdAction Where JobId = @JobId and BaseDate < @ActionCutOffDate


  If exists(select 1 from #tmpPLUpdAction)
  Begin
    Declare @AddedActIds as TVP_RecId
    Declare @Remarks varchar(100)
	Set @Remarks = 'Appended from Public Data - ' + @UserId + ' - ' + convert(char(10), @LastUpdate, 101) 

	Insert Into tblPatActionDue ( AppId, CaseNumber, Country, SubCase, ActionType, 
			ComputerGenerated, IsOfficeAction, BaseDate, CreatedBy, UpdatedBy, DateCreated, LastUpdate, IsElectronic,AutoDocketWorkflowStatus)
			Output inserted.ActId Into @AddedActIds
	Select distinct t1.PMSAppID,
			t1.CaseNumber,
			t1.Country,
			t1.SubCase,
			t1.PMSActionType,
			0,
			ISNULL(OA.IsOfficeAction, 0) AS IsOfficeAction,
			t1.BaseDate,
			@UserId,
			@UserId,
			@LastUpdate,
			@LastUpdate,
			1,'1'
		From #tmpPLUpdAction t1
			Left Join vwPLPMSDueDate t2 ON t1.PMSAppID = t2.AppId
				AND t1.PMSActionType = t2.ActionType
				AND t1.BaseDate = t2.BaseDate
			LEFT OUTER JOIN tblPatActionDue t3 on t1.PMSAppID = t3.AppId
				AND t1.PMSActionType = t3.ActionType
				AND t1.BaseDate = t3.BaseDate
			Outer Apply (SELECT Top 1 ActionType, IsOfficeAction
                             FROM tblPatActionType WITH(NOLOCK)  WHERE ISNULL(CDueId, 0) = 0
                             AND (Country = t1.Country Or Isnull(Country,'')='')
                             --AND  IsOfficeAction !=0 
							 And t1.PMSActionType = tblPatActionType.ActionType Order By tblPatActionType.Country DESC) OA 

		WHERE t2.AppID Is Null
			AND t3.AppID is null
			AND t1.JobId = @JobId
		group by 
			t1.PMSAppID,
			t1.CaseNumber,
			t1.Country,
			t1.SubCase,
			t1.PMSActionType,
			t1.BaseDate,
			t1.Remarks,
 		   ISNULL(OA.IsOfficeAction, 0)

       /*since text datatype doesn't allow usage of distinct, update remarks separately*/
		Update t1
			set Remarks = @remarks + char(13) + char(10) + char(13) + Char(10) + t2.Remarks
		FROM tblPatActionDue t1
			inner join #tmpPLUpdAction t2 on t1.AppId = t2.PMSAppId 
				and t1.ActionType = t2.PMSActionType
				and t1.BaseDate = t2.BaseDate
		WHERE t2.JobId = @JobId
			and t1.LastUpdate = @LastUpdate

		Insert Into  tblPatDueDate (ActId, ActionDue, DueDate, Indicator, DateTaken,IsForVerify,CreatedBy, UpdatedBy, DateCreated, LastUpdate)
		Select Distinct t3.ActId, t1.PMSActionDue, t1.DueDate, t1.PMSIndicator,t1.DateCompleted, 1,@UserId,@UserId,@LastUpdate,@LastUpdate
		From #tmpPLUpdAction t1 
			Left Join vwPLPMSDueDate t2 ON t1.PMSAppID = t2.AppId
				AND t1.PMSActionType = t2.ActionType
				AND t1.BaseDate = t2.BaseDate
				AND t1.PMSActionDue = t2.ActionDue
				AND t1.DueDate = t2.DueDate 
			INNER JOIN tblPatActionDue t3 ON  t1.PMSAppID = t3.AppId
				AND t1.PMSActionType = t3.ActionType
				AND t1.BaseDate = t3.BaseDate
		Where t2.AppId Is Null 
			AND t1.JobId = @JobId


       --close existing actions
      Update t1 Set DateTaken = t2.DateCompleted From vwPLPMSDueDate t1
		Inner Join #tmpPLUpdAction t2 ON t2.PMSAppID = t1.AppID
			AND t2.PMSActionType = t1.ActionType
			AND t2.BaseDate = t1.BaseDate
			AND t2.PMSActionDue = t1.ActionDue
			AND t2.DueDate = t1.DueDate
			AND t2.PMSIndicator = t1.Indicator
	    Where t2.DateCompleted is not null

		Update t1 Set t1.AutoDocketWorkflowStatus='3' From vwPLPMSDueDate t1
		Inner Join #tmpPLUpdAction t2 ON t2.PMSAppID = t1.AppID
			AND t2.PMSActionType = t1.ActionType
			AND t2.BaseDate = t1.BaseDate
			AND t2.PMSActionDue = t1.ActionDue
			AND t2.DueDate = t1.DueDate
			AND t2.PMSIndicator = t1.Indicator
	    Where t2.DateCompleted is not null
       
        --indicator workflow
        exec procPatWorkflowIndicator @ActIds=@AddedActIds

     Insert Into tblPLUpdLogAction (PMSAppId, PMSActID,	ChangeDate,	PLAppId, CaseType,	SearchAction,BaseDate,	DueDate, DateCompleted,	PMSActionType,
	                                PMSActionDue, PMSCountryLaw, PMSIndicator,UpdateSource,ChangeUserID, UpdateType, UndoUserID, JobId)
     Select Distinct  t1.PMSAppId, t2.ActId, @LastUpdate, t1.PLAppId, t1.CaseType,	t1.SearchAction, t1.BaseDate, t1.DueDate,t1.DateCompleted, t1.PMSActionType,
	        t1.PMSActionDue, 0,	t1.PMSIndicator, 'M', @UserId,	case when t1.DateCompleted is not null then 'U' else 'I' end, '', @JobId
     From #tmpPLUpdAction t1 Inner Join tblPatActionDue t2 ON  t2.AppId = t1.PMSAppId
		  And t2.ActionType = t1.PMSActionType	And t2.BaseDate = t1.BaseDate


  End
 
END
go


CREATE OR ALTER   PROC [dbo].[procFR_GenIFWAct] (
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
	Insert Into tblPatActionDue ( AppId, CaseNumber, Country, SubCase, ActionType, BaseDate, ComputerGenerated, [Source], IsElectronic,Remarks, IsOfficeAction,CreatedBy, UpdatedBy, DateCreated, LastUpdate )
		Select Distinct t.AppId, t.CaseNumber, t.Country, t.SubCase, t.ActionType, t.BaseDate, 0, 'AI', 1,@Remarks,	ISNULL(OA.IsOfficeAction, 0), @CreatedBy, @CreatedBy, @DateNow, @DateNow
		From @tmp t Left Join tblPatActionDue ad On t.AppId = ad.AppId And t.ActionType = ad.ActionType And t.BaseDate = ad.BaseDate
	    Outer Apply (SELECT Top 1  ActionType, IsOfficeAction
                             FROM tblPatActionType WITH(NOLOCK)  WHERE ISNULL(CDueId, 0) = 0
                             AND (Country = t.Country Or Isnull(Country,'')='')
                             --AND  IsOfficeAction !=0 
							 And t.ActionType = tblPatActionType.ActionType Order By tblPatActionType.Country DESC) OA 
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
	End

	
	Select cast(0 as bit) As Error, @ExistingActions As ExistingActions, @ActionsAdded as ActionsAdded
End
go

CREATE OR ALTER PROCEDURE [dbo].[procTLUpdateAction]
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
	Declare @AddedActIds as TVP_RecId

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
		Output inserted.ActId Into @AddedActIds
	Select  Distinct t1.TMSTmkId,
			t1.TMSCaseNumber,
			t1.TMSCountry,
			t1.TMSSubCase,
			t1.TMSActionType,
			0,
			t1.BaseDate,
			1,
			ISNULL(OA.IsOfficeAction, 0) AS IsOfficeAction,
			@Remarks,
			@UpdatedBy,
			@UpdatedBy,
			@ChangeDate,
			@ChangeDate,'1'
		From #tmpTLUpdAction t1
		Left Join tblTmkActionDue tms On (t1.TMSTmkId = tms.TmkId) 
				AND (t1.TMSActionType = tms.ActionType) 
				AND (t1.BaseDate = tms.BaseDate)
        Outer Apply (SELECT Top 1 ActionType, IsOfficeAction
                             FROM tblTmkActionType WITH(NOLOCK)  WHERE ISNULL(CDueId, 0) = 0
						     AND (Country = t1.TMSCountry Or Isnull(Country,'')='')
                             --AND  IsOfficeAction !=0 
							 And t1.TMSActionType = tblTmkActionType.ActionType Order By tblTmkActionType.Country DESC) OA 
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

      --close existing actions
      Update t1 Set t1.DateTaken = t2.DateCompleted From 
	  (Select d1.TmkId, d1.ActId, d1.ActionType, d1.BaseDate,d2.ActionDue, d2.DueDate, d2.DateTaken, AutoDocketWorkflowStatus,Indicator From tblTmkActionDue d1 Inner Join tblTmkDueDate d2 On d1.ActId = d2.ActId) t1 
		Inner Join #tmpTLUpdAction t2 ON t2.TMSTmkId = t1.TmkID
			AND t2.TMSActionType = t1.ActionType
			AND t2.BaseDate = t1.BaseDate
			AND t2.TMSActionDue = t1.ActionDue
			AND t2.DueDate = t1.DueDate
			AND t2.Indicator = t1.Indicator
	    Where t2.DateCompleted is not null

	  Update t1 Set t1.AutoDocketWorkflowStatus='3' From 
	  (Select d1.TmkId, d1.ActId, d1.ActionType, d1.BaseDate,d2.ActionDue,	d2.DueDate, AutoDocketWorkflowStatus,Indicator From tblTmkActionDue d1 Inner Join tblTmkDueDate d2 On d1.ActId = d2.ActId) t1 
		Inner Join #tmpTLUpdAction t2 ON t2.TMSTmkId = t1.TmkID
			AND t2.TMSActionType = t1.ActionType
			AND t2.BaseDate = t1.BaseDate
			AND t2.TMSActionDue = t1.ActionDue
			AND t2.DueDate = t1.DueDate
			AND t2.Indicator = t1.Indicator
	    Where t2.DateCompleted is not null


     --indicator workflow
     exec procTmkWorkflowIndicator @ActIds=@AddedActIds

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

ALTER PROCEDURE [dbo].[procPatDesCtry_Gen_Apps] (
	@AppID int,
	@DesCountries varchar(max), 
	@UpdatedBy varchar(20)
)  AS
Set NoCount On

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

--Unitary Patent start (auto add UPC fields if missing)
Insert into tblPatDesCaseTypeFields(DesCaseType,FromField,ToField,InUse,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
   Select t1.DesCaseType,'UPCStatus','UPCStatus',1,'CPI','CPI',getdate(),getdate() From
   (Select Distinct DesCaseType From tblPatDesCaseType Where IntlCode='EP') t1
   Where Not Exists(select 1 from tblPatDesCaseTypeFields where descasetype=t1.DesCaseType and fromfield='UPCStatus')

Insert into tblPatDesCaseTypeFields(DesCaseType,FromField,ToField,InUse,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
   Select t1.DesCaseType,'UPCStatusDate','UPCStatusDate',1,'CPI','CPI',getdate(),getdate() From
   (Select Distinct DesCaseType From tblPatDesCaseType Where IntlCode='EP') t1
   Where Not Exists(select 1 from tblPatDesCaseTypeFields where descasetype=t1.DesCaseType and fromfield='UPCStatusDate')
--Unitary Patent end

Select  ca_parent.*, dc.GenCaseNumber, dc.DesCountry As GenCountry, dc.GenSubCase, dc.DesCaseType AS GenCaseType Into #tmpPatDesCountry
	From dbo.tblPatCountryApplication ca_parent Inner Join
		tblPatDesignatedCountry dc On	ca_parent.AppId = dc.AppId Left Join
		tblPatCountryApplication ca On dc.DesCountry = ca.Country 
								And dc.GenCaseNumber = ca.CaseNumber 
								And dc.GenSubCase = ca.SubCase
								And dc.DesCaseType = ca.CaseType
Where (dc.GenApp = 1) And ca_parent.AppId=@AppID and ca.AppId Is Null 
--and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'
and @DesCountries Like '%|' + dc.DesCountry + '|%'

-- map existing application
update dc set dc.GenAppId = ca.AppId
	From dbo.tblPatCountryApplication ca_parent Inner Join
		tblPatDesignatedCountry dc On	ca_parent.AppId = dc.AppId Inner Join
		tblPatCountryApplication ca On dc.DesCountry = ca.Country 
								And dc.GenCaseNumber = ca.CaseNumber 
								And dc.GenSubCase = ca.SubCase
								And dc.DesCaseType = ca.CaseType
Where (dc.GenApp = 1) And ca_parent.AppId=@AppID 
--and @DesCountries Like '%|' + dc.DesCountry + '~' + dc.GenSubCase + '|%'
and @DesCountries Like '%|' + dc.DesCountry + '|%'


If not Exists(Select 1 From #tmpPatDesCountry)
begin
   return
end

-- Update stamp fields
Update #tmpPatDesCountry Set DateCreated = getdate(), LastUpdate=getdate(), CreatedBy = @UpdatedBy, UpdatedBy = @UpdatedBy

Declare @Sql as varchar(max);
Declare @ToFields as varchar(max);
Declare @FromFields as varchar(max);


Declare @DesCaseType varchar(3);
Declare desCaseTypeCursor Cursor Local Fast_Forward For Select Distinct GenCaseType From  #tmpPatDesCountry;

Begin Try

	Begin Transaction

	Open desCaseTypeCursor 
	Fetch desCaseTypeCursor INTO @DesCaseType
	While @@FETCH_STATUS = 0 
	Begin
		Set @ToFields = '';
		Set @FromFields = '';

		Select @ToFields = concat(@ToFields, '[', f.ToField,'],'),
			   @FromFields = concat(@FromFields, '[', f.FromField,'],')  from tblPatDesCaseTypeFields f Where f.DesCaseType=@DesCaseType And f.InUse=1 --And f.FromField <> 'OwnerId'
			    And f.FromField IN (select col.name from sys.tables as tab inner join sys.columns as col on tab.object_id = col.object_id where tab.name = 'tblPatCountryApplication')
                And f.ToField IN (select col.name from sys.tables as tab inner join sys.columns as col on tab.object_id = col.object_id where tab.name = 'tblPatCountryApplication')

		If Len(@ToFields) > 0
		Begin
			Set @ToFields = Substring(@ToFields,1,len(@ToFields)-1)
			Set @FromFields = Substring(@FromFields,1,len(@FromFields)-1)

			Set @Sql = concat('Insert Into tblPatCountryApplication(CaseNumber, Country, SubCase, CaseType, ParentAppId, RespOffice,PMSID,',@ToFields,') ',
							  'Select GenCaseNumber, GenCountry, GenSubCase, GenCaseType,AppId,RespOffice,[dbo].[fnDefaultCPiID](getdate(), CAST(RAND(CAST(NEWID() AS VARBINARY))*50652 AS INT),1),',@FromFields, ' From  #tmpPatDesCountry Where GenCaseType=''' + @DesCaseType + '''')
			exec(@Sql)

			If @@Error=0
			Begin
			   Update tmp Set tmp.ParentAppId=tmp.AppId, tmp.AppId = ca.AppId From tblPatCountryApplication ca Inner Join #tmpPatDesCountry tmp On ca.CaseNumber = tmp.GenCaseNumber AND ca.Country = tmp.GenCountry AND ca.SubCase = tmp.GenSubCase
				      Where tmp.GenCaseType=@DesCaseType

			   Update desctry Set desctry.GenDate = getdate(),GenAppId=tmp.AppId From tblPatDesignatedCountry desctry 
				      Inner Join #tmpPatDesCountry tmp On desctry.GenCaseNumber = tmp.GenCaseNumber AND desctry.DesCountry = tmp.GenCountry AND desctry.GenSubCase = tmp.GenSubCase Where tmp.GenCaseType=@DesCaseType

			End

		End
		Fetch desCaseTypeCursor INTO @DesCaseType
	End
	Close desCaseTypeCursor
	DeAllocate desCaseTypeCursor

	Declare @AppIds as TVP_RecId;
	Insert Into @AppIds(Id)  Select AppId From #tmpPatDesCountry tmp

	exec procPatCL_CalcActions @AppIds=@AppIds,
		 @IsChgCaseType=1, @IsChgFilDate=1, @IsChgPubDate=1, @IsChgIssDate=1,
		 @IsChgParentFilDate=1, @IsChgParentIssDate=1, @IsChgPCTDate=1, @IsChgPriorityDate=1, @UpdatedBy = @UpdatedBy;

	exec procPatCL_CalcExpiration @AppIds=@AppIds, @AutoUpdate=1

	If Exists(Select 1 from tblPubOptions Where OptionKey='PMS' and OptionSubkey='IsTaxStartCalc_ON' and OptionValue='yes')
	   exec procPatCL_CalcTaxStart	@AppIds=@AppIds, @AutoUpdate=1

	---Populate related information
	Insert Into tblPatAssignmentHistory ( AppId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus,Remarks, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select tmp.AppId, assignH.AssignmentFrom, assignH.AssignmentTo, assignH.AssignmentDate, assignH.Reel,assignH.Frame, assignH.AssignmentStatus,assignH.Remarks, tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate
			From tblPatAssignmentHistory assignH Inner Join #tmpPatDesCountry tmp ON assignH.AppID = tmp.ParentAppID

	Delete From tblPatInventorApp where Appid in(select appid From #tmpPatDesCountry) --added from trigger
	Insert Into tblPatInventorApp ( AppId, InventorID, OrderOfEntry, Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	  Select tmp.AppId, invtr.InventorID, invtr.OrderOfEntry, invtr.Remarks,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatInventorApp invtr Inner Join 
					#tmpPatDesCountry tmp ON invtr.AppID = tmp.ParentAppID

	Delete From tblPatOwnerApp where Appid in(select appid From #tmpPatDesCountry) --added from trigger
	Insert Into tblPatOwnerApp ( AppId, OwnerID, OrderOfEntry, Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	  Select tmp.AppId, [owner].OwnerID, [owner].OrderOfEntry, [owner].Remarks,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatOwnerApp [owner] Inner Join 
					#tmpPatDesCountry tmp ON [owner].AppID = tmp.ParentAppID

    --do not copy for sharepoint, files need to be in a separate location
	If Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
		Declare @FolderIds as TVP_RecId
		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
			Output inserted.FolderId Into @FolderIds  
						Select f.Author,f.SystemType,f.DataKey,tmp.AppId,f.FolderName,f.ParentFolderId,f.Remarks,f.IsPrivate,f.ScreenCode,@UpdatedBy,getdate(),getdate(),@UpdatedBy
						From tblDocFolder f inner join #tmpPatDesCountry tmp ON f.DataKeyValue = tmp.ParentAppID
			WHERE  f.SystemType='P' and f.DataKey='AppId' 

		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsDefault,LockedBy,IsPrintOnReport,Tags,IsVerified,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
				Select 	tmp.Id,d.Author,d.DocName,d.DocTypeId,d.DocUrl,d.FileId,d.Remarks,d.IsPrivate,
				d.IsDefault,d.LockedBy,d.IsPrintOnReport,d.Tags,d.IsVerified,
				@UpdatedBy,getdate(),getdate(),@UpdatedBy From tblDocDocument d
				cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
				Where FolderId in(Select FolderId From tblDocFolder Where SystemType='P' and DataKey='AppId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and 
								  DataKeyValue In(Select ParentAppID From #tmpPatDesCountry))
	End
	
    Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
       Select tmp.AppId, prod.ProductId, prod.OrderOfEntry,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatProduct [prod] Inner Join 
					#tmpPatDesCountry tmp ON [prod].AppID = tmp.ParentAppID
       Where not exists(Select 1 from tblPatProduct prd where prd.Appid=tmp.AppId and prd.ProductId=prod.ProductId) --somewhere, product was auto added
   
    Insert Into tblPatLicensee(AppId,Licensee,Licensor,LicenseNo,LicenseStart,LicenseExpire,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
       Select tmp.AppId, lic.Licensee,lic.Licensor,lic.LicenseNo,lic.LicenseStart,lic.LicenseExpire,lic.Remarks,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate	From tblPatLicensee [lic] Inner Join 
					#tmpPatDesCountry tmp ON [lic].AppID = tmp.ParentAppID           

    Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select tmp.AppId, rc.RelatedAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,tmp.CreatedBy,tmp.UpdatedBy,tmp.DateCreated,tmp.LastUpdate
	   From tblPatAppRelatedCases rc Inner Join #tmpPatDesCountry tmp ON [rc].AppID = tmp.ParentAppID           

    --add newly added family members to existing records
    If Exists(Select 1 From tblPubOptions Where  OptionKey = 'PMS' And OptionSubKey = 'IsRelatedCasesMassCopyOn' And OptionValue in ('yes','true','1')) 
    Begin
          Declare @Ids as TVP_AppInvId
          Insert into @Ids(Appid,Invid) Select ca.AppId,ca.InvId From tblPatCountryApplication ca Inner Join #tmpPatDesCountry tmp ON ca.AppID = tmp.AppId
		  Exec  procPatRelatedCasesMassCopyFamily @InvId=0,  @CreatedBy=@UpdatedBy,  @Ids=@Ids
    End

	--generate designated country for the newly generated app
	Declare desCountryGenCursor Cursor Local Fast_Forward For Select tmp.AppId 
		From  #tmpPatDesCountry tmp Inner Join
				tblPatDesCaseType ON tmp.GenCaseType = tblPatDesCaseType.CaseType AND tmp.GenCountry = tblPatDesCaseType.IntlCode  Inner Join
				tblPatCountryLaw ON tmp.GenCountry = tblPatCountryLaw.Country AND tmp.GenCaseType = tblPatCountryLaw.CaseType Left Join
				tblPatDesignatedCountry ON tmp.AppId = tblPatDesignatedCountry.AppId
		Where (tblPatDesignatedCountry.AppId IS NULL) AND (tblPatDesCaseType.GenApp <> 0) AND (tblPatCountryLaw.AutoGenDesCtry <> 0)

	Declare @tmpAppId as int
	Open desCountryGenCursor 
	Fetch desCountryGenCursor INTO @tmpAppId
	While @@FETCH_STATUS = 0 
	Begin
		Exec procPatDesCtry_Gen @tmpAppId, 1,@UpdatedBy
		Fetch desCountryGenCursor INTO @tmpAppId
	End
	Close desCountryGenCursor
	DeAllocate desCountryGenCursor


	Commit Transaction

End Try
   Begin Catch
		If @@trancount > 0 Rollback Tran
		Declare @error varchar(max)
		Set @error = error_message()
		RaisError (@error,12,1)
  End Catch
go


/* ronald 20240402 end*/

/* ty 20240404 */

IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'CheckAct'
          AND Object_ID = Object_ID(N'dbo.tblDocDocument'))
BEGIN
    ALTER TABLE tblDocDocument
	ADD [CheckAct] [bit] NOT NULL
	CONSTRAINT [DF_tblDocDocument_CheckAct] DEFAULT 0 
END
GO


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerificationNewView]    Script Date: 4/4/2024 12:48:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER     PROCEDURE [dbo].[procSysDocumentVerificationNewView]
	(
		 @SystemTypes varchar(50) = null
		, @DocName nvarchar(max) = null
		, @DocCreatedBy nvarchar(max) = null
		, @FromUploadedDate datetime = null, @ToUploadedDate datetime = null
		, @ActionType nvarchar(max) = null		
		, @Responsible nvarchar(max) = null
		, @HasResponsible bit = 0
		, @CheckAct bit = 0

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
		fol.[SystemType], 
		doc.DocName,
		fil.DocFileName, 
		0 AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,					
		'' AS CaseNumber, 
		'' AS Country, 
		'' AS SubCase, 					
		'' AS [Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
	FROM tblDocDocument doc WITH (NOLOCK)
	INNER JOIN tblDocFile fil WITH (NOLOCK) ON doc.FileId = fil.FileId
	INNER JOIN tblDocFolder fol WITH (NOLOCK) ON doc.FolderId = fol.FolderId
	WHERE ((fol.SystemType = '' OR fol.SystemType IS NULL) AND (fol.DataKey IS NULL OR fol.DataKey = '') AND (fol.DataKeyValue IS NULL OR fol.DataKeyValue = 0)) AND @IsOrphanage_On <> 0			
		AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
		AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
		AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
		AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)

	UNION
	--PATENT
	SELECT  
		doc.DocId, 
		folder.[SystemType], 
		doc.DocName,
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,									
		ca.CaseNumber, 
		ca.Country, 
		ca.SubCase, 
		r.[Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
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
		folder.[SystemType], 
		doc.DocName, 					
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,									
		tmk.CaseNumber, 
		tmk.Country, 
		tmk.SubCase, 
		r.[Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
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
		folder.[SystemType], 
		doc.DocName, 					
		fil.DocFileName, 
		folder.DataKeyValue AS ParentId,
		fil.CreatedBy,
		fil.DateCreated AS UploadedDate,								
		g.CaseNumber, 
		'' AS Country, 
		g.SubCase, 
		r.[Responsible],
		doc.[Source],
		fil.DriveItemId, '' AS DocLibrary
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


/****** Object:  StoredProcedure [dbo].[procSysDocumentVerification]    Script Date: 4/4/2024 12:49:00 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER     PROCEDURE [dbo].[procSysDocumentVerification]
	(
		 @SystemTypes varchar(50) = null
		, @DocName nvarchar(max) = null
		, @DocCreatedBy nvarchar(max) = null
		, @FromUploadedDate datetime = null, @ToUploadedDate datetime = null
		, @ActionType nvarchar(max) = null		
		, @Responsible nvarchar(max) = null
		, @HasResponsible bit = 0
		, @CheckAct bit = 0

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
	
	Declare @AttorneyIDs varchar(max)		
	
	Set Transaction Isolation Level Read Uncommitted --equivalent to with (nolock) on each table

	Set @SystemTypes = IsNull(@SystemTypes,'')
	If @SystemTypes <> '' Begin		
		If Charindex('|P|', @SystemTypes) > 0 Set @IsPatent_On = 1 Else Set @IsPatent_On = 0
		If Charindex('|T|', @SystemTypes) > 0 Set @IsTrademark_On = 1 Else Set @IsTrademark_On = 0
		If Charindex('|G|', @SystemTypes) > 0 Set @IsGenMatter_On = 1 Else Set @IsGenMatter_On = 0		
	End

	If @TargetData = 'docList' begin
		Select @ActCreatedBy = null, @FromActDateCreated = null, @ToActDateCreated = null, @FromDueDate = null, @ToDueDate = null, @Attorney = null, @FilterAtty = null
	End
	
	Declare @AttorneyFilter1 bit
	Declare @AttorneyFilter2 bit
	Declare @AttorneyFilter3 bit 
	Declare @AttorneyFilter4 bit 
	Declare @AttorneyFilter5 bit 
	Declare @AttorneyFilterR bit 	

	Set @FilterAtty = ',' + @FilterAtty + ','
	Set @AttorneyFilter1 = CASE WHEN @FilterAtty LIKE '%|A1|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter2 = CASE WHEN @FilterAtty LIKE '%|A2|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter3 = CASE WHEN @FilterAtty LIKE '%|A3|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter4 = CASE WHEN @FilterAtty LIKE '%|A4|%' THEN 1 ELSE 0 END
	Set @AttorneyFilter5 = CASE WHEN @FilterAtty LIKE '%|A5|%' THEN 1 ELSE 0 END
	Set @AttorneyFilterR = CASE WHEN @FilterAtty LIKE '%|AR|%' THEN 1 ELSE 0 END	
		
	Set @SortCol = IsNull(@SortCol, '')
	--If @SortCol = '' Set @SortCol = 'DocName'
	
	If Not (@Attorney Is Null) 
		Select @AttorneyIDs = '|' + String_Agg(AttorneyId,'|') + '|' from tblattorney where @Attorney Like '%|' + Attorney + '|%' 
	
	Set NoCount ON
	
	Create Table #tmpDV (RowID int IDENTITY, DocId int, VerifyId int, [System] nvarchar(1), SortColumnDate datetime, SortColumnText nvarchar(100))
	
    Declare @EntityFilterType char(1)
	Declare @EntityFilter varchar(max)

	Set @EntityFilterType = cast(SESSION_CONTEXT(N'EntityFilterType') as varchar)
	Set @EntityFilter = cast(SESSION_CONTEXT(N'EntityFilter') as varchar(max))

	If @IsPatent_On <> 0  
	Begin
	    Declare @RespOfficePatFilter varchar(max)
		Set @RespOfficePatFilter =  cast(SESSION_CONTEXT(N'RespOfficePat') as varchar(max))  
		if (@RespOfficePatFilter='')
		   Set @RespOfficePatFilter =  null


		Insert Into #tmpDV ([DocId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT doc.DocId, vef.VerifyId, 'P' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then fil.DateCreated
				When 'FilDate' Then ca.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then doc.DocName
				When 'ActionType' Then ad.ActionType
				When 'ActionDue' Then dd.ActionDue
				When 'Indicator' Then dd.Indicator
				When 'CaseNumber' Then ca.CaseNumber
				When 'Country' Then ca.Country
				When 'SubCase' Then ca.SubCase
				When 'CaseType' Then ca.CaseType 
				When 'AppNumber' Then ca.AppNumber				
				When 'Status' Then ca.ApplicationStatus
				When 'System' Then 'P'				
				Else Null
			End

			FROM tblDocDocument doc
			INNER JOIN tblDocFile fil ON doc.FileId = fil.FileId
			LEFT JOIN tblDocVerification vef ON vef.DocId = doc.DocId
			INNER JOIN tblDocFolder folder ON doc.FolderId = folder.FolderId
			INNER JOIN tblPatCountryApplication ca on folder.DataKeyValue = ca.AppId and folder.DataKey = 'AppId' AND folder.ScreenCode = 'CA'
			INNER JOIN tblPatInvention i on ca.InvId = i.InvId	
			LEFT JOIN tblPatActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblPatActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblPatDueDate dd ON act.ActId = dd.ActId
			LEFT JOIN tblDocResponsible rep ON doc.DocId = rep.DocId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)		
				
				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

				AND (@CheckAct IS NULL OR doc.CheckAct = @CheckAct)
				
				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney1ID] as varchar) + '|%')
							or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney2ID] as varchar) + '|%')
							or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney3ID] as varchar) + '|%')
							or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney4ID] as varchar) + '|%')
							or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([i].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))	
					))

				AND (@RespOfficePatFilter Is Null or @RespOfficePatFilter Like '%|' + ca.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(i.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(ca.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and  Exists(Select 1 From vwPatOwnerApp_Filter ownerFilter Where ownerFilter.AppId=ca.AppId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(i.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(i.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(i.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(i.Attorney5Id as varchar) + '|%'))
		 		          or  (@EntityFilterType = '5' and Exists(Select 1 From vwPatInventorApp_Filter invtrFilter Where invtrFilter.AppId=ca.AppId)))
				)

	End

	If (@IsTrademark_On <> 0) 
	Begin
	    Declare @RespOfficeTmkFilter varchar(max)
	    Set @RespOfficeTmkFilter =  cast(SESSION_CONTEXT(N'RespOfficeTmk') as varchar(max))  
		if (@RespOfficeTmkFilter='')
		   Set @RespOfficeTmkFilter =  null


		Insert Into #tmpDV ([DocId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT doc.DocId, vef.VerifyId, 'T' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then fil.DateCreated
				When 'FilDate' Then tmk.FilDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then doc.DocName
				When 'ActionType' Then ad.ActionType
				When 'ActionDue' Then dd.ActionDue
				When 'Indicator' Then dd.Indicator
				When 'CaseNumber' Then tmk.CaseNumber
				When 'Country' Then tmk.Country
				When 'SubCase' Then tmk.SubCase
				When 'CaseType' Then tmk.CaseType 
				When 'AppNumber' Then tmk.AppNumber				
				When 'Status' Then tmk.TrademarkStatus
				When 'System' Then 'T'				
				Else Null
			End

			FROM tblDocDocument doc
			INNER JOIN tblDocFile fil ON doc.FileId = fil.FileId
			LEFT JOIN tblDocVerification vef ON vef.DocId = doc.DocId
			INNER JOIN tblDocFolder folder ON doc.FolderId = folder.FolderId
			INNER JOIN tblTmkTrademark tmk on folder.DataKeyValue = tmk.TmkId and folder.DataKey = 'TmkId' AND folder.ScreenCode = 'Tmk'
			LEFT JOIN tblTmkActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblTmkActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblTmkDueDate dd ON act.ActId = dd.ActId
			LEFT JOIN tblDocResponsible rep ON doc.DocId = rep.DocId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')	
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

				AND (@CheckAct IS NULL OR (@CheckAct = doc.CheckAct))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)					
						and (@AttorneyIDs is null
							or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney1ID] as varchar) + '|%')
							or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney2ID] as varchar) + '|%')
							or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney3ID] as varchar) + '|%')
							or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney4ID] as varchar) + '|%')
							or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([tmk].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))

				AND (@RespOfficeTmkFilter Is Null or @RespOfficeTmkFilter Like '%|' + tmk.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(tmk.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(tmk.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '3' and Exists(Select 1 From vwTmkOwner_Filter ownerFilter Where ownerFilter.TmkId=tmk.TmkId))
						  or  (@EntityFilterType = '4' And ((@EntityFilter Like '%|' + cast(tmk.Attorney1Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney2Id as varchar) + '|%') 
						       or (@EntityFilter Like '%|' + cast(tmk.Attorney3Id as varchar) + '|%') or (@EntityFilter Like '%|' + cast(tmk.Attorney4Id as varchar) + '|%')
							   or (@EntityFilter Like '%|' + cast(tmk.Attorney5Id as varchar) + '|%'))) 
							   
				)
				
	End

	If (@IsGenMatter_On <> 0) 
	Begin
		Declare @RespOfficeGmFilter varchar(max)
	    Set @RespOfficeGmFilter =  cast(SESSION_CONTEXT(N'RespOfficeGM') as varchar(max))  
		if (@RespOfficeGmFilter='')
		   Set @RespOfficeGmFilter =  null



		Insert Into #tmpDV ([DocId], [VerifyId], [System], SortColumnDate, SortColumnText)
		SELECT DISTINCT doc.DocId, vef.VerifyId, 'G' AS [System],
			Case @SortCol 
				When 'DueDate' Then dd.DueDate 
				When 'BaseDate' Then act.BaseDate 
				When 'UploadedDate' Then fil.DateCreated
				When 'FilDate' Then g.EffectiveOpenDate
				Else Null
			End,
			Case @SortCol 
				When 'DocName' Then doc.DocName
				When 'ActionType' Then ad.ActionType
				When 'ActionDue' Then dd.ActionDue
				When 'Indicator' Then dd.Indicator
				When 'CaseNumber' Then g.CaseNumber
				When 'Country' Then ''
				When 'SubCase' Then g.SubCase
				When 'CaseType' Then g.MatterType 
				When 'AppNumber' Then ''				
				When 'Status' Then g.MatterStatus
				When 'System' Then 'G'				
				Else Null
			End

			FROM tblDocDocument doc
			INNER JOIN tblDocFile fil ON doc.FileId = fil.FileId
			LEFT JOIN tblDocVerification vef ON vef.DocId = doc.DocId
			INNER JOIN tblDocFolder folder ON doc.FolderId = folder.FolderId
			INNER JOIN tblGMMatter g on folder.DataKeyValue = g.MatId and folder.DataKey = 'MatId' AND folder.ScreenCode = 'GM'						
			Left Join  (Select MatId,[1] as Attorney1Id, [2] as Attorney2Id, [3] as Attorney3Id , [4] as Attorney4Id, [5] as Attorney5Id   from 
							(Select * from (Select Matid, AttorneyId, rowno=row_number() over (partition by matid order by orderofentry)  from tblgmmatterattorney) as at1 where rowno < 6) as at2 
							Pivot (min(AttorneyId) for rowno in([1],[2],[3],[4],[5])) as at3) as matatty
				on matatty.MatId=g.MatId
			LEFT JOIN tblGMActionType ad ON vef.ActionTypeID = ad.ActionTypeID
			LEFT JOIN tblGMActionDue act ON vef.ActId = act.ActId
			LEFT JOIN tblGMDueDate dd ON act.ActId = dd.ActId
			LEFT JOIN tblDocResponsible rep ON doc.DocId = rep.DocId
			WHERE doc.IsActRequired = 1 
				AND (vef.DocId IS NULL OR (vef.ActId > 0 OR vef.ActionTypeID > 0))

				AND (@DocName Is Null Or @DocName Like '%|' + doc.DocName + '|%')
				AND (@DocCreatedBy Is Null Or @DocCreatedBy Like '%|' + fil.CreatedBy + '|%')
				AND (@FromUploadedDate Is Null Or fil.DateCreated >= @FromUploadedDate)
				AND (@ToUploadedDate Is Null Or fil.DateCreated <= @ToUploadedDate)			

				AND (@ActionType Is Null Or  @ActionType Like '%|' + ad.ActionType + '|%' Or  @ActionType Like '%|' + act.ActionType + '|%')
				AND (@Responsible Is Null 
						OR (@Responsible Like '%|' + rep.UserId + '|%') 
						OR (@Responsible Like '%|' + cast(rep.GroupId as nvarchar) + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.GroupId = rep.GroupId and @Responsible Like '%|' + gs.UserId + '|%')
						OR Exists(select 1 from tblCPiUserGroups as gs where gs.UserId = rep.UserId and @Responsible Like '%|' + cast(gs.GroupId as nvarchar) + '|%'))
				AND (@HasResponsible IS NULL OR (@HasResponsible = 1 AND (IsNull(rep.UserId, '') <> '' Or rep.GroupId > 0)) OR (@HasResponsible = 0 AND ((rep.UserId Is Null Or rep.UserId Like '') And (rep.GroupId Is null Or rep.GroupId = 0))))

				AND (@CheckAct IS NULL OR (@CheckAct = doc.CheckAct))

				AND (@TargetData = 'docList' OR (@TargetData = 'actList' 
						and (@IsVerified IS NULL OR (@IsVerified = 1 AND act.DateVerified IS NOT NULL) OR (@IsVerified = 0 AND act.DateVerified IS NULL))
						and (@ActCreatedBy Is Null Or @ActCreatedBy Like '%|' + act.CreatedBy + '|%')
						and (@FromActDateCreated Is Null Or act.DateCreated >= @FromActDateCreated)
						and (@ToActDateCreated Is Null Or act.DateCreated <= @ToActDateCreated)	
						and (@FromDueDate Is Null Or dd.DueDate >= @FromDueDate)
						and (@ToDueDate Is Null Or dd.DueDate <= @ToDueDate)	
						and (@AttorneyIDs is null
							or (@AttorneyFilter1 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney1ID] as varchar) + '|%')
							or (@AttorneyFilter2 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney2ID] as varchar) + '|%')
							or (@AttorneyFilter3 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney3ID] as varchar) + '|%')
							or (@AttorneyFilter4 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney4ID] as varchar) + '|%')
							or (@AttorneyFilter5 <> 0 and @AttorneyIDs Like '%|' + cast([matatty].[Attorney5ID] as varchar) + '|%')
							or (@AttorneyFilterR <> 0 and @AttorneyIDs Like '%|' + cast([act].[ResponsibleID] as varchar) + '|%'))
					))
						
				AND (@RespOfficeGmFilter Is Null or @RespOfficeGmFilter Like '%|' + g.RespOffice + '|%')  		
				AND (@EntityFilterType is null 
						  or  (@EntityFilterType = '1' and (@EntityFilter Like '%|' + cast(g.ClientId as varchar) + '|%'))
				          or  (@EntityFilterType = '2' and (@EntityFilter Like '%|' + cast(g.AgentId as varchar) + '|%') )
						  or  (@EntityFilterType = '4' and Exists(Select 1 From vwGMAttorney_Filter attyFilter Where attyFilter.MatId=g.MatId)))
				
	End
	
	--select * from #tmpDV order by VerifyId, [System]

	If @TargetData In ('docList') Begin
		exec procSysDocumentVerificationDocView @SortCol=@SortCol,@SortOrder=@SortOrder
	End

	Else If @TargetData = 'actList' Begin
		exec procSysDocumentVerificationActView @SortCol=@SortCol,@SortOrder=@SortOrder,@UserName=@UserName,@FromDueDate=@FromDueDate,@ToDueDate=@ToDueDate
	End

END
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE Name = N'CheckAct' AND Object_ID = Object_ID(N'dbo.tblSharePointToAzureBlobSyncLog'))
BEGIN
    ALTER TABLE tblSharePointToAzureBlobSyncLog
	ADD [CheckAct] [bit] NOT NULL
	CONSTRAINT [DF_tblSharePointToAzureBlobSyncLog_CheckAct] DEFAULT 0 
END
GO


/****** Object:  StoredProcedure [dbo].[procDocSharePointGetDocInfo]    Script Date: 4/4/2024 1:43:24 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[procDocSharePointGetDocInfo] (
		@List as TVP_RecIdString readonly
) 
As 
Begin
     Select Distinct f.DriveItemId, d.Remarks,d.IsPrivate,d.IsDefault,d.IsPrintOnReport,d.Tags,d.IsVerified,d.IncludeInWorkflow,d.IsActRequired,d.[Source],d.[CheckAct]  From dbo.tblDocDocument d
	 Inner Join tblDocFile f on f.FileId=d.FileId
	 Inner Join @List l on f.DriveItemId=l.Id

End
GO


IF EXISTS (SELECT 1 FROM sys.objects WHERE type = 'P' AND OBJECT_ID = OBJECT_ID('dbo.procSharePointToAzureBlobCleanup'))
BEGIN
	/****** Object:  StoredProcedure [dbo].[procSharePointToAzureBlobCleanup]    Script Date: 4/4/2024 1:46:07 PM ******/
	DROP PROCEDURE [dbo].[procSharePointToAzureBlobCleanup]
END
GO

IF EXISTS (SELECT 1 FROM sys.objects WHERE type = 'P' AND OBJECT_ID = OBJECT_ID('dbo.procSharePointToAzureBlobPrepare'))
BEGIN
	/****** Object:  StoredProcedure [dbo].[procSharePointToAzureBlobPrepare]    Script Date: 4/4/2024 1:46:10 PM ******/
	DROP PROCEDURE [dbo].[procSharePointToAzureBlobPrepare]
END
GO

IF EXISTS (SELECT 1 FROM sys.objects WHERE type = 'P' AND OBJECT_ID = OBJECT_ID('dbo.procSharePointToDocCopy'))
BEGIN
	/****** Object:  StoredProcedure [dbo].[procSharePointToDocCopy]    Script Date: 4/4/2024 1:46:17 PM ******/
	DROP PROCEDURE [dbo].[procSharePointToDocCopy]
END
GO

IF EXISTS (SELECT 1 FROM sys.objects WHERE type = 'P' AND OBJECT_ID = OBJECT_ID('dbo.procSharePointToDocCopySource'))
BEGIN
	/****** Object:  StoredProcedure [dbo].[procSharePointToDocCopySource]    Script Date: 4/4/2024 1:46:21 PM ******/
	DROP PROCEDURE [dbo].[procSharePointToDocCopySource]
END
GO


/****** Object:  UserDefinedTableType [dbo].[TVP_SharePointToAzureBlobSync]    Script Date: 4/4/2024 1:46:40 PM ******/
DROP TYPE [dbo].[TVP_SharePointToAzureBlobSync]
GO

/****** Object:  UserDefinedTableType [dbo].[TVP_SharePointToAzureBlobSync]    Script Date: 4/4/2024 1:46:40 PM ******/
CREATE TYPE [dbo].[TVP_SharePointToAzureBlobSync] AS TABLE(
	[Id] [varchar](255) NOT NULL,
	[Name] [varchar](255) NULL,
	[Key] [varchar](255) NULL,
	[DocLibrary] [varchar](255) NULL,
	[DocLibraryFolder] [varchar](255) NULL,
	[IsImage] [bit] NULL DEFAULT ((0)),
	[Author] [nvarchar](255) NULL,
	[IsPrivate] [bit] NULL DEFAULT ((0)),
	[DocUrl] [varchar](4000) NULL,
	[Remarks] [nvarchar](max) NULL,
	[IsDefault] [bit] NULL,
	[IsPrintOnReport] [bit] NULL,
	[Tags] [nvarchar](max) NULL,
	[IsVerified] [bit] NULL,
	[IncludeInWorkflow] [bit] NULL DEFAULT ((0)),
	[IsActRequired] [bit] NULL,
	[Source] [nvarchar](20) NULL,
	[CheckAct] [bit] NULL
)
GO


/****** Object:  StoredProcedure [dbo].[procSharePointToAzureBlobCleanup]    Script Date: 4/4/2024 1:46:07 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   PROCEDURE [dbo].[procSharePointToAzureBlobCleanup] (
        @SystemType char(1),
		@DocLibrary varchar(255),
		@List as TVP_SharePointToAzureBlobSync readonly
) 
As 
Begin
    
	--make sure that sharepoint is on
	If Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue='1')
	Begin

	    Select f.FileId, d.DocId Into #docFileToDelete From tblDocFile f Inner Join tblDocDocument d on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		Where fd.SystemType=@SystemType and f.DriveItemId not in(Select Id From @List)

		--delete the non-existing
		Delete From tblDocDocument Where DocId In(Select DocId From #docFileToDelete)
		Delete From tblDocFile Where FileId In(Select FileId From #docFileToDelete)
		
		Update f Set f.UserFileName=l.[Name]  From tblDocFile f Inner Join tblDocDocument d on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		Inner Join @List l on l.Id=f.DriveItemId Where fd.SystemType=@SystemType and f.UserFileName <> l.[Name]

		--update existing
		if not exists(Select 1 from tblpuboptions where optionkey='General' and optionsubkey='IsSharePointIntegrationKeyFieldsOnly' and optionValue in('yes','true','1'))
		Begin
		   --do the tags first
		   Delete t From tblDocDocumentTag t Inner Join tblDocDocument d on t.DocId=d.DocId
		   Inner Join tblDocFile f on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		   Inner Join @List l on l.Id=f.DriveItemId Where fd.SystemType=@SystemType and
		                isnull(d.Tags,'') <> isnull(l.Tags,'')
           
		   Insert Into tblDocDocumentTag(DocId,Tag,CreatedBy,UpdatedBy, DateCreated,LastUpdate)           
			Select DocId, Value,doc.CreatedBy, doc.UpdatedBy,getdate(),getdate()
			From tblDocDocument doc 
			Cross apply (Select Value From string_split(Tags,';')) tags
			Where doc.Tags > '' and not  Exists(Select 1 From tblDocDocumentTag t Where t.DocId=doc.DocId )

  		   Update d Set  d.IsPrivate = isnull(l.IsPrivate,0),
		                d.DocUrl = isnull(l.DocUrl,''),
						d.Remarks = isnull(l.Remarks,''),
						d.IsDefault = isnull(l.IsDefault,0),
		  	            d.IsPrintOnReport = isnull(l.IsPrintOnReport,0),
						d.IsVerified = isnull(l.IsVerified,0),
						d.IncludeInWorkflow = isnull(l.IncludeInWorkflow,0),
						d.IsActRequired = isnull(l.IsActRequired,0),
						d.CheckAct = isnull(l.CheckAct,0),
						d.[Source] = isnull(l.[Source],''),
						d.[Tags] = isnull(l.[Tags],'')
		   From tblDocFile f Inner Join tblDocDocument d on f.FileId=d.FileId Inner Join tblDocFolder fd on fd.FolderId=d.FolderId
		   Inner Join @List l on l.Id=f.DriveItemId Where fd.SystemType=@SystemType and
		                isnull(d.IsPrivate,0) <> isnull(l.IsPrivate,0) or
		                isnull(d.DocUrl,'') <> isnull(l.DocUrl,'') or
						isnull(d.Remarks,'') <> isnull(l.Remarks,'') or
						isnull(d.IsDefault,0) <> isnull(l.IsDefault,0) or
		  	            isnull(d.IsPrintOnReport,0) <> isnull(l.IsPrintOnReport,0) or
						isnull(d.IsVerified,0) <> isnull(l.IsVerified,0) or
						isnull(d.IncludeInWorkflow,0) <> isnull(l.IncludeInWorkflow,0) or
						isnull(d.IsActRequired,0) <> isnull(l.IsActRequired,0) or
						isnull(d.CheckAct,0) <> isnull(l.CheckAct,0) or
						isnull(d.[Source],'') <> isnull(l.[Source],'') or
						isnull(d.[Tags],'') <> isnull(l.[Tags],'')

		End

		if exists(Select 1 from tblpuboptions where optionkey='General' and optionsubkey='IsCognitiveSearchOn' and optionValue in('yes','true','1'))
		Begin
			--already processed, need to be removed
			Update lg Set lg.UpdateType='D', lg.Processed=0 From tblSharePointToAzureBlobSyncLog lg 
			Where DocLibrary=@DocLibrary and UpdateType='I' and Processed=1 and  not Exists(Select 1 From @List lst Where lst.Id=lg.DriveItemId)

			--not processed yet, just delete
			Delete lg  From tblSharePointToAzureBlobSyncLog lg 
			Where DocLibrary=@DocLibrary and UpdateType='I' and Processed <> 1 and  not Exists(Select 1 From @List lst Where lst.Id=lg.DriveItemId)

		End

	End

End
GO



/****** Object:  StoredProcedure [dbo].[procSharePointToAzureBlobPrepare]    Script Date: 4/4/2024 1:46:10 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE           PROCEDURE [dbo].[procSharePointToAzureBlobPrepare] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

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

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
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

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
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

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
GO



/****** Object:  StoredProcedure [dbo].[procSharePointToDocCopy]    Script Date: 4/4/2024 1:46:17 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE     PROCEDURE [dbo].[procSharePointToDocCopy] (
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
	CreatedBy,UpdatedBy, DateCreated,LastUpdate,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],CheckAct,DocTypeId)           
	Select Distinct @Author,tmp.NewFileName,fd.FolderId, f.FileId,dSrc.Remarks,dSrc.IsPrivate, dSrc.IsDefault,dSrc.IsPrintOnReport,
	substring(@Author,1,charindex('@',@Author)-1),
	substring(@Author,1,charindex('@',@Author)-1),
	getdate(),getdate(),
	dSrc.Tags,dSrc.IsVerified,dSrc.IncludeInWorkflow,dSrc.IsActRequired,dSrc.[Source],dSrc.CheckAct,dSrc.DocTypeId
	From tblDocFolder fd Inner Join #tmpSharePointToDocCopy tmp on fd.DataKey=tmp.DataKey and fd.DataKeyValue=tmp.RecordId
	Inner Join 
	(Select ds.*,fds.DataKey,fds.DataKeyValue From tblDocDocument ds Inner Join tblDocFolder fds on ds.FolderId=fds.FolderId Inner Join #tmpSharePointToDocCopy tmps on fds.DataKey=tmps.DataKey 
		and fds.DataKeyValue=tmps.ParentId) dsrc on dsrc.DataKey=tmp.DataKey and dsrc.DataKeyValue=tmp.ParentId
	Inner Join tblDocFile f on f.DriveItemId=tmp.NewDriveItemId and f.UserFileName=tmp.NewFileName
	Where fd.SystemType=@SystemType 
	And not exists(select 1 from tblDocDocument d Where d.FolderId=fd.FolderId and d.FileId=f.FileId)
	


End
GO



/****** Object:  StoredProcedure [dbo].[procSharePointToDocCopySource]    Script Date: 4/4/2024 1:46:21 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE   PROCEDURE [dbo].[procSharePointToDocCopySource] (
		@CreatedBy varchar(20)=null,
		@List as TVP_SharePointToAzureBlobSync readonly --not yet sync
) 
As 
Begin
  Declare @DocLibrary varchar(255)
  Declare @SystemType varchar(1)

  Select Top 1 @DocLibrary=DocLibrary From @List

  Insert Into tblSharePointToAzureBlobSyncLog(DriveItemId,[FileName],DocLibrary,DocLibraryFolder,RecordId,UpdateType,Processed,IsImage,
         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],CheckAct,
		CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	  Select Id,[Name],DocLibrary,DocLibraryFolder,[Key],'I',0,[IsImage],
	         Author,IsPrivate,DocUrl,Remarks,IsDefault,IsPrintOnReport,Tags,IsVerified,IncludeInWorkflow,IsActRequired,[Source],CheckAct,
	         @CreatedBy,@CreatedBy,getdate(),getdate() From @List lst 
	  Where Not Exists(Select 1 From tblSharePointToAzureBlobSyncLog lg Where lg.DriveItemId=lst.Id and lg.DocLibrary=@DocLibrary)

  If @DocLibrary='Patent'
	Begin
	    Set @SystemType = 'P'
		Update lg Set lg.ScreenCode='Inv',lg.DataKey='InvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Invention'
		Update lg Set lg.ScreenCode='CA',lg.DataKey='AppId' From tblSharePointToAzureBlobSyncLog lg	 Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Application'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'
		Update lg Set lg.ScreenCode='ActInv',lg.DataKey='ActInvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Invention Action'
		Update lg Set lg.ScreenCode='CostInv',lg.DataKey='CostTrackInvId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Invention Cost'
	End

	Else If @DocLibrary='Trademark'
	Begin
	    Set @SystemType = 'T'
		Update lg Set lg.ScreenCode='Tmk',lg.DataKey='TmkId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Trademark'
		Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'
	End

	Else If @DocLibrary='General Matter'
	Begin
	    Set @SystemType = 'G'
		Update lg Set lg.ScreenCode='GM',lg.DataKey='MatId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='General Matter'
        Update lg Set lg.ScreenCode='Act',lg.DataKey='ActId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Action'
		Update lg Set lg.ScreenCode='Cost',lg.DataKey='CostTrackId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and DocLibraryFolder='Cost'		
	End

	Else If @DocLibrary='DMS'
	Begin
	Set @SystemType = 'D'
		Update lg Set lg.ScreenCode='DMS',lg.DataKey='DMSId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='DMS'
	End

	Else If @DocLibrary='Patent Clearance'
	Begin
	    Set @SystemType = 'E'
		Update lg Set lg.ScreenCode='Pac',lg.DataKey='PacId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Clearance'
	End

	Else If @DocLibrary='Trademark Request'
	Begin
	    Set @SystemType = 'C'
		Update lg Set lg.ScreenCode='Tmc',lg.DataKey='TmcId' From tblSharePointToAzureBlobSyncLog lg Where lg.RecordID > 0 and lg.SyncInsertToDoc <> 1 and	lg.DocLibraryFolder='Trademark Request'
	End
    
	Insert Into tblDocFile(DriveItemId, FileExt,UserFileName,IsImage,FileSize,CreatedBy,UpdatedBy,DateCreated,LastUpdate) 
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

	Commit Tran

	Select l.Id As DriveItemId From @List l Where Exists(Select 1 From tblDocFile doc Where doc.DriveItemId=l.Id)

End
GO

/* ty 20240404 end */

/* ronald 20240404*/

CREATE OR ALTER     PROCEDURE [dbo].[procPatRelatedCasesMassCopyFamily](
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
	--called from procPatDesCtry_Gen_Apps, ctry app trigger(priority), and ctry app save
	--@Ids is passed here where @Ids.AppId will become the RelatedAppId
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
		/* Not sure if we should reapply the possible combinations here (CHAIN), if we do, related cases that were already removed will be added back */

		Insert Into @Priorities(InvId,Country,AppNumber,FilDate)
        Select  InvId,Country,AppNumber,FilDate From tblPatPriority Where InvID In(Select InvId From @Ids)

    End
	
	--called from invention update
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
	--called from procPatDesCtry_Gen_Apps, ctry app trigger(priority), and ctry app save
	--@Ids is passed here where @Ids.AppId will become the RelatedAppId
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

    --called from invention update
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

    Declare @RelatedCasesIds as TVP_RecId
	Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber, RelatedCountry, RelatedSubCase,RelatedPatNumber, RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	Output inserted.RelatedCasesId Into @RelatedCasesIds
	Select Distinct AppId, RelatedAppId, RelatedCaseNumber, RelatedCountry, RelatedSubcase, RelatedPatNumber,'Family','Auto-Reference','Auto-Reference',getdate(),getdate() From @Tmp t
	Where Not Exists(Select 1 From tblPatAppRelatedCases rc Where rc.AppId=t.AppId and rc.RelatedAppId=t.RelatedAppId)



End
go

CREATE OR ALTER    PROCEDURE [dbo].[procPatIDSRelatedCasesCopyFrom_RelCases_or_IDS]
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
				 Select Distinct dtn.DtnAppID,src.RelatedAppId,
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

			    --avoids dupe
				And Exists(Select 1 From
				(
						Select dtn.DtnAppID,src.RelatedAppId, src.RelatedCountry, src.RelatedPatNumber,RelatedPubNumber,min(RelatedCasesId) as RelatedCasesId
					From #tmpIdsCopyFamily src Inner Join #tmpIdsCopyDtn dtn on src.AppId=dtn.SrcAppId
					Group By dtn.DtnAppID,src.RelatedAppId, src.RelatedCountry, src.RelatedPatNumber,RelatedPubNumber
				) unq Where unq.RelatedCasesId=src.RelatedCasesID)
			
			--source NPL (family is based from related cases)
			Select CaseNumber, FamilyNumber,Country, SubCase, AppId,NonPatLiteratureInfo,DocFilePath,
				RelatedDateFiled,ReferenceDate,ReferenceSrc,ActiveSwitch,
				FileId,HasTranslation,MetaUpdate, DataSource, Remarks,
				RelatedCasesRelatedAppId,NonPatLiteratureID  Into #tmpNPLCopyFamily
			From
			(Select inv.CaseNumber, inv.FamilyNumber,ca.Country, ca.SubCase, npl.AppId,npl.NonPatLiteratureInfo,npl.DocFilePath,
				npl.RelatedDateFiled,npl.ReferenceDate,npl.ReferenceSrc,npl.ActiveSwitch,
				npl.FileId,npl.HasTranslation,npl.MetaUpdate, npl.DataSource, isnull(npl.Remarks,'')+ ' ' as Remarks,
				rcases.RelatedAppId as RelatedCasesRelatedAppId,npl.NonPatLiteratureID 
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
				rcases.AppId as RelatedCasesRelatedAppId,npl.NonPatLiteratureID  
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
			Select Distinct dtn.DtnAppID,src.NonPatLiteratureInfo,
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

					--avoids dupe
					And Exists(Select 1 From
					(
							Select dtn.DtnAppID,src.NonPatLiteratureInfo,min(NonPatLiteratureID) as NonPatLiteratureID
						From #tmpNPLCopyFamily src Inner Join #tmpNPLCopyDtn dtn on src.AppId=dtn.SrcAppId
						Group By dtn.DtnAppID,src.NonPatLiteratureInfo
					) unq Where unq.NonPatLiteratureID=src.NonPatLiteratureID)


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
                --prevent dupes
				(Select DtnAppId,min(SrcAppID) as SrcAppID From
				(Select DtnAppId,SrcAppID From #tmpIdsCopyDtn Union Select DtnAppId,SrcAppID From #tmpNPLCopyDtn) t
				Group By DtnAppId) dtn
				on ca.AppId=dtn.DtnAppId 

				Inner Join	tblPatCountryApplication src on src.AppId=dtn.SrcAppId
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

CREATE OR ALTER PROC [dbo].[procFR_GenIFW_IDS] (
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
	Declare @Remarks nvarchar(max)

	Set @Remarks = 'This reference was added per the List of References Cited by Examiner on ' + FORMAT(getdate(), 'MMM dd yyyy')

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
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
           Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1 and len(t.DocNumber) < 11) and kd.DocNoTyp='P'

    --KD is empty and doc.number length <= 8
    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPatNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, t.USClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate, @Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
           Where (t.KD is null or t.KD='') and
		   Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry='US')
   		   and (t.DocNumber is not null and t.DocNumber > '' and len(replace(t.DocNumber,',','')) <=8)

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country='US'
		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and (kd.DocNoTyp <> 'P' or len(t.DocNumber) >= 11)

    --KD is empty and doc.number length > 8
    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,USClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', 'US', t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass,t.USClass,'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate, @Remarks From #IDSUSDocsCited t
           Outer Apply (Select AppId,PubNumber,PubDate From tblPatCountryApplication ca Where ca.Country='US' and dbo.fnGetNumberFromData(ca.PubNumber)=t.DocNumber) c
	       Where (t.KD is null or t.KD='') and
		   Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPubNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPubNumber)) and r.RelatedCountry='US')
		   and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) >= 11) 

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
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSForeignDocsCited t
           Outer Apply (Select AppId From tblPatCountryApplication ca Where ca.Country=t.Country and dbo.fnGetNumberFromData(ca.PatNumber)=t.DocNumber) c
		   Inner Join tblPFSKindDocComp kd on kd.KD=t.KD and kd.Country=t.Country
   		   Where Not Exists(Select 1 From tblPatIDSRelatedCases r Where r.AppId=@AppId And (t.DocNumber=r.RelatedPatNumber or t.DocNumber=dbo.fnGetNumberFromData(r.RelatedPatNumber)) and r.RelatedCountry=t.Country)
           and (t.DocNumber is not null and t.DocNumber > '' and len(t.DocNumber) > 1) and kd.DocNoTyp='P'

    Insert Into tblPatIDSRelatedCases
           (AppId,RelatedAppId,ActiveSwitch,MatchTypeUsed,RelatedCountry,RelatedPubNumber,ExaminerDocDate,
            RelatedFirstNamedInventor,KindCode, CPCClass,DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.RelatedCasesId Into @RelatedCasesIds
    Select Distinct @AppId,IsNull(c.AppId,0),1, 'Cited', t.Country, t.DocNumber, t.DocDate,
           t.InventorName, t.KD, t.CPCClass, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #IDSForeignDocsCited t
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
       (AppId,NonPatLiteratureInfo, ActiveSwitch, DataSource,CreatedBy,UpdatedBy,DateCreated,LastUpdate,RelatedDateFiled,Remarks)
    Output inserted.NonPatLiteratureID Into @NPLIds
    Select @AppId,t.NPL, 1, 'Examiner',@CreatedBy,@CreatedBy, getdate(),getdate(),@MailRoomDate,@Remarks From #NPL t
       Where Not Exists(Select 1 From tblPatAppNonPatLiterature l Where l.AppId=@AppId And l.NonPatLiteratureInfo = t.NPL)

    Update tblPLSearchUSIFW Set AIActionGenDate = getdate() Where IFWId = @IFWId

	Select cast(0 as bit) As Error, 0 As ExistingActions, 1 as ActionsAdded
End
go
CREATE OR ALTER      PROCEDURE [dbo].[procIDS_ImportXMLV2] (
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
			
	   End
       Commit Tran
go

ALTER PROCEDURE [dbo].[procPatAppCopy] (
	@OldAppId int, 
	@NewAppId int, 
	@CreatedBy varchar(20),
	@CopyImages bit,
	@CopyAssignments bit,
	@CopyInventors bit,
	@CopyLicenses bit,
	@CopyOwners bit,
	@CopyCosts bit,
	@CopyIDS bit,
	@CopyRelatedCases bit,
	@CopyRelatedTrademarks bit,
	@CopyInventorAward bit,
	@CopyProducts bit=0,
	@CopyTerminalDisclaimer bit=0
	)
AS

Set NoCount On

Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

Begin Try
	Begin Transaction

	If @CopyAssignments=1
	Begin
		Insert Into tblPatAssignmentHistory ( AppID, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, AssignmentFrom, AssignmentTo, AssignmentDate, Reel, Frame, AssignmentStatus, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatAssignmentHistory WHERE (AppId=@OldAppId)
	END
	--do not copy for sharepoint, files need to be in a separate location
	If @CopyImages=1 and Exists(select 1 from tblPubOptions Where OptionKey='General' and OptionSubkey='DocumentStorage' and OptionValue <> '1')
	Begin
	    Declare @FolderIds as TVP_RecId

		Insert Into tblDocFolder(Author,SystemType,DataKey,DataKeyValue,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,CreatedBy,DateCreated,LastUpdate,UpdatedBy)
		Output inserted.FolderId Into @FolderIds  
		Select Author,SystemType,DataKey,@NewAppId,FolderName,ParentFolderId,Remarks,IsPrivate,ScreenCode,@CreatedBy,getdate(),getdate(),@CreatedBy
		From tblDocFolder Where SystemType='P' and DataKey='AppId' and DataKeyValue=@OldAppId
		
		Insert Into tblDocDocument (FolderId,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport,CreatedBy,DateCreated,LastUpdate,UpdatedBy,LockedBy)
		Select 	Distinct tmp.Id,Author,DocName,DocTypeId,DocUrl,FileId,Remarks,IsPrivate,IsPrintOnReport, @CreatedBy,getdate(),getdate(),@CreatedBy,LockedBy From tblDocDocument 
		cross join (Select folderid as id,foldername,parentfolderid from tbldocfolder where FolderId In(Select Id From @FolderIds)) tmp
		Where FolderId in(Select FolderId From tblDocFolder Where SystemType='P' and DataKey='AppId' and FolderName=tmp.FolderName and ParentFolderID=tmp.ParentFolderId and DataKeyValue=@OldAppId)
	END
 
	If @CopyInventors=1
	Begin
		Delete From tblPatInventorApp Where AppID=@NewAppId --auto added from invention during ctry app save
		Insert Into tblPatInventorApp ( AppID, InventorID, OrderOfEntry, Remarks, CreatedBy, UpdatedBy,DateCreated,LastUpdate)
			Select @NewAppId, InventorID, OrderOfEntry, Remarks, @CreatedBy, @CreatedBy,getdate(),getdate()
			From tblPatInventorApp WHERE (AppId=@OldAppId)
	END

	If @CopyLicenses=1
	Begin
		Insert Into tblPatLicensee (AppId, Licensee,Licensor,LicenseNo,LicenseStart,LicenseExpire,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	    Select @NewAppId, licensee.Licensee,licensee.Licensor,licensee.LicenseNo,licensee.LicenseStart,licensee.LicenseExpire,licensee.Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()
	    From tblPatLicensee licensee WHERE (AppId=@OldAppId)
	END

	If @CopyOwners=1
	Begin
	   Delete From tblPatOwnerApp Where AppID=@NewAppId --auto added from invention during ctry app save
	   Insert Into tblPatOwnerApp ( AppId, OwnerID, OrderOfEntry, [Percentage], IsApplicant,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, [owner].OwnerID, [owner].OrderOfEntry, [Percentage], IsApplicant, [owner].Remarks,@CreatedBy,@CreatedBy,getdate(),getdate()	From tblPatOwnerApp [owner] WHERE (AppId=@OldAppId)
	END
	
	If @CopyCosts=1
	Begin
		Insert Into tblPatCostTracking(AppId,CaseNumber,Country,SubCase,CostType,InvoiceDate,InvoiceNumber,InvoiceAmount,PayDate,CurrencyType,ExchangeRate,EuroRate,EuroCost,AgentID,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, ca.CaseNumber,ca.Country,ca.SubCase,ct.CostType,ct.InvoiceDate,ct.InvoiceNumber,ct.InvoiceAmount,ct.PayDate,ct.CurrencyType,ct.ExchangeRate,ct.EuroRate,ct.EuroCost,ct.AgentID,ct.Remarks,@CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatCostTracking ct Cross Apply (Select CaseNumber,Country,SubCase From tblPatCountryApplication ca Where ca.AppId=@NewAppId) ca 
		WHERE (ct.AppId=@OldAppId)
	END
	
	--consider the mass related cases copy from family that was triggered first
	If @CopyIDS=1
	Begin
	    Delete tblPatIDSRelatedCasesInfo Where AppId=@NewAppId
	    Insert Into tblPatIDSRelatedCasesInfo(AppId,GroupArtUnit,Examiner,AttorneyDocketNo,CustomerNo,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   	Select @NewAppId, GroupArtUnit,Examiner,AttorneyDocketNo,CustomerNo, @CreatedBy, @CreatedBy,getdate(),getdate()
	   	From tblPatIDSRelatedCasesInfo WHERE (AppId=@OldAppId)

		Insert Into tblPatIDSRelatedCases(AppId,RelatedAppId,RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,CreatedBy,UpdatedBy,DateCreated,LastUpdate,FileId,DocFilePath,DataSource)           
        Select Distinct @NewAppId,isnull(RelatedAppId,0), RelatedCaseNumber,RelatedCountry,RelatedSubCase,ActiveSwitch,MatchTypeUsed,RelatedAppNumber,RelatedFilDate
           ,RelatedPubNumber,RelatedPubDate,RelatedPatNumber,RelatedIssDate,RelatedFirstNamedInventor,ForeignDate,ReferenceSrc,ReferenceDate
           ,ReliedUpon,DocURL,DocTitle,KindCode,RefPages,HasTranslation,Remarks,@CreatedBy,@CreatedBy,getdate(),getdate(),FileId,DocFilePath,DataSource
	    From tblPatIDSRelatedCases ids WHERE (AppId=@OldAppId) and ids.RelatedAppId <> @NewAppId
        And not exists(Select 1 From tblPatIDSRelatedCases ids2 Where ids2.AppId=@NewAppId and ids2.RelatedAppId=ids.RelatedAppId and ids2.RelatedCountry=ids.RelatedCountry and 
		 isnull(ids2.RelatedPatNumber,'')=isnull(ids.RelatedPatNumber,'') and isnull(ids2.RelatedPubNumber,'')=isnull(ids.RelatedPubNumber,'') and 
		 isnull(ids2.RelatedIssDate,'1/1/1900')=isnull(ids.RelatedIssDate,'1/1/1900') and isnull(ids2.RelatedPubDate,'1/1/1900')=isnull(ids.RelatedPubDate,'1/1/1900'))

        Insert Into tblPatAppNonPatLiterature(AppId,NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,CreatedBy,UpdatedBy,DateCreated,LastUpdate,DataSource)
        Select @NewAppId, NonPatLiteratureInfo,DocFilePath,ReferenceDate,ReferenceSrc,ActiveSwitch,FileId,HasTranslation,@CreatedBy, @CreatedBy,getdate(),getdate(),DataSource
	   	From tblPatAppNonPatLiterature i WHERE (AppId=@OldAppId)           
		And Not Exists(Select 1 From tblPatAppNonPatLiterature e Where e.AppId=@NewAppId And e.NonPatLiteratureInfo = i.NonPatLiteratureInfo)

	END

	--consider the mass related cases copy from family that was triggered first
	If @CopyRelatedCases=1
	Begin
	   Insert Into tblPatAppRelatedCases (AppId, RelatedAppID,RelatedCaseNumber,RelatedCountry,RelatedSubCase,RelatedPatNumber,Remarks,RelationshipType,CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, rc.RelatedAppId, rc.RelatedCaseNumber,rc.RelatedCountry,rc.RelatedSubCase,rc.RelatedPatNumber,rc.Remarks,rc.RelationshipType,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatAppRelatedCases rc WHERE (AppId=@OldAppId) And rc.RelatedAppId <> @NewAppId
       and not exists(select 1 From tblPatAppRelatedCases rc2 Where rc2.AppId=@NewAppId and isnull(rc2.RelatedAppId,0)=isnull(rc.RelatedAppId,0) and
	   rc2.RelatedCountry=rc.RelatedCountry and isnull(rc2.RelatedPatNumber,'')=isnull(rc.RelatedPatNumber,''))
	   And not exists(select 1 From tblPatAppRelatedCases rc2 Where rc2.AppId=rc.RelatedAppId and rc2.RelatedAppId=@NewAppId and rc2.RelatedAppId > 0)
	END
	
	If @CopyRelatedTrademarks=1
	Begin
		 
	   Insert Into tblPatRelatedTrademark (AppId, TmkId, CreatedBy,UpdatedBy,DateCreated,LastUpdate )
	   Select @NewAppId, related.TmkId,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatRelatedTrademark related  WHERE (AppId=@OldAppId)
	END

	If @CopyInventorAward=1
	Begin
		 
	   Insert Into tblPatInventorAppAward(AppId,InventorId,Amount,AwardType,AwardDate,Remarks,AwardCriteriaId,PaymentDate, CreatedBy,UpdatedBy,DateCreated,LastUpdate)
	   Select @NewAppId, award.InventorId,award.Amount,award.AwardType,award.AwardDate,award.Remarks,AwardCriteriaId, PaymentDate,@CreatedBy,@CreatedBy,getdate(),getdate()
	   From tblPatInventorAppAward award  WHERE (AppId=@OldAppId)
	END

	If @CopyProducts=1
	Begin
	  Insert Into tblPatProduct(AppId,ProductId,OrderOfEntry,CreatedBy,UpdatedBy, DateCreated,LastUpdate)
      Select @NewAppId, prod.ProductId, prod.OrderOfEntry,@CreatedBy,@CreatedBy,getdate(),getdate()
	  From tblPatProduct prod  WHERE (AppId=@OldAppId)
	  and not exists(Select 1 from tblPatProduct prd where prd.Appid=@NewAppId and prd.ProductId=prod.ProductId) --somewhere, product was auto added
	End

	if @CopyTerminalDisclaimer=1
	Begin
	  Insert Into tblPatTerminalDisclaimer(AppId,TerminalDisclaimerAppId,CreatedBy,UpdatedBy,DateCreated,LastUpdate)
      Select @NewAppId,TerminalDisclaimerAppId,@CreatedBy,@CreatedBy,getdate(),getdate()
      From tblPatTerminalDisclaimer  WHERE (AppId=@OldAppId)           
	End

	Commit Transaction
	
End Try
Begin Catch
	if @@trancount > 0 RollBack Transaction
	exec procSysRaiseError
End Catch
go

IF OBJECT_ID('tblPatIDSRelatedcases_DF_RelatedAppId', 'D') IS NULL
BEGIN
    ALTER TABLE tblPatIDSRelatedcases
    ADD CONSTRAINT tblPatIDSRelatedcases_DF_RelatedAppId
    DEFAULT 0 FOR RelatedAppId;
END
go
/* ronald 20240404 end*/

/* ty 20240405 */
/****** Object:  StoredProcedure [dbo].[procPatIDSSearchCases]    Script Date: 4/5/2024 10:22:50 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[procPatIDSSearchCases](
   @Action int,
   @MaxAttempts int = 5,
   @Ids varchar(max) = null
) AS
BEGIN
	Set Transaction Isolation Level Read Uncommitted --same as with (nolock) on each table

	If (@Action=1) Begin

		Declare @t Table ( [AppId] [int] Not Null Primary Key)

		If (ISNULL(@Ids,'') <> '')
		Begin
			Insert Into @t([AppId])
			Select Distinct [i].[AppId]
			From [dbo].[tblPatIDSRelatedCases] [i] With (NoLock)
			Inner Join [dbo].[fnSplitId](@Ids,',') As [t] On [i].[AppId] = [t].[Id]
		End

		;WITH cte AS
		(
		   SELECT *,
				 ROW_NUMBER() OVER (PARTITION BY [AppId], [RelatedCasesId] ORDER BY Attempts DESC) AS rn
		   FROM tblPatIDSDownloadWebSvc
		)
		Select Top 50 ids.RelatedCasesID as RelatedCasesId, 
			ids.AppId, 
			SearchStr = ids.RelatedCountry + Case When (ids.RelatedPubNumber Is Not Null And ids.RelatedPubNumber <> '') Then ids.RelatedPubNumber
												When (ids.RelatedPatNumber Is Not Null And ids.RelatedPatNumber <> '') Then ids.RelatedPatNumber
											Else '' End + ids.KindCode,
			ids.KindCode
		FROM tblPatIDSRelatedCases ids 		
		LEFT JOIN cte AS svc ON ids.RelatedCasesID = svc.RelatedCasesId AND ids.AppId = svc.AppId AND svc.rn = 1
		WHERE ((ids.FileId Is Null OR ids.FileId = 0) AND (ids.DocFilePath Is Null Or ids.DocFilePath LIKE ''))		
			And (svc.EntityId Is Null OR svc.Attempts < @MaxAttempts)
			And (ids.RelatedCountry Is Not Null And ids.RelatedCountry <> '')
			And ((ids.RelatedPubNumber Is Not Null And ids.RelatedPubNumber <> '') Or (ids.RelatedPatNumber Is Not Null And ids.RelatedPatNumber <> ''))
			And (ids.KindCode Is Not Null And ids.KindCode <> '')	
			And (ISNULL(@Ids,'') = '' Or Exists (Select AppId From @t Where AppId = ids.AppId))
		Order by svc.Attempts, ids.AppId		
	End
	Else If (@Action=2) Begin
		Select COUNT(*)
		FROM tblPatIDSRelatedCases ids 		
		WHERE ((ids.FileId Is Null OR ids.FileId = 0) AND (ids.DocFilePath Is Null Or ids.DocFilePath LIKE ''))	
			And (ids.RelatedCountry Is Not Null And ids.RelatedCountry <> '')
			And ((ids.RelatedPubNumber Is Not Null And ids.RelatedPubNumber <> '') Or (ids.RelatedPatNumber Is Not Null And ids.RelatedPatNumber <> ''))
			And (ids.KindCode Is Not Null And ids.KindCode <> '')	
			And Not Exists (select 1 from tblPatIDSDownloadWebSvc where RelatedCasesId = ids.RelatedCasesID)
	End
END
GO
/* ty 20240405 TGIF */


/* jay 04/05/2024 begin */
DECLARE @ReleaseDate varchar(10) = '2024-04-05'

If(NOT EXISTS(SELECT * FROM tblPubOptions WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'))
	INSERT INTO tblPubOptions (OptionKey, OptionSubKey, OptionValue, OptionRemarks)
	Values('General', 'ReleaseDate', @ReleaseDate, 'Release date')
Else
	UPDATE tblPubOptions
	SET OptionValue = @ReleaseDate
	WHERE OptionKey='General' AND OptionSubKey='ReleaseDate'

GO
/* jay 04/05/2024 end */