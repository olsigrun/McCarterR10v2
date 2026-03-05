using CPiEARSCommunication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using R10.Core.Entities;
using R10.Core.Entities.AMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.AMS.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Services;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net.Mail;
using System.Security.Claims;
using System.ServiceModel;
using System.ServiceModel.Channels;
using System.Text;
using System.Threading.Tasks;
using System.Xml;
using System.Xml.Serialization;

namespace R10.Web.Areas.AMS.Services
{
    public class SendToCPiService : ISendToCPiService
    {
        protected readonly ClaimsPrincipal _user;
        protected readonly IAuthorizationService _authService;
        protected readonly CPiUserManager _userManager;
        protected readonly HttpContext _context;
        protected readonly ISystemSettings<AMSSetting> _amsSettings;
        protected readonly SendToCPiSettings _serviceSettings;
        protected readonly ICPiEncryption _cpiEncryption;
        protected readonly ICPiCompression _cpiCompression;
        protected readonly ILogger _logger;
        protected readonly IEmailSender _emailSender;
        protected readonly IEmailTemplateService _emailTemplateService;
        protected readonly IUrlHelper _url;

        protected string _cpiClientCode;

        public SendToCPiService(
            ClaimsPrincipal user,
            IAuthorizationService authService,
            CPiUserManager userManager,
            IHttpContextAccessor context,
            ISystemSettings<AMSSetting> amsSettings,
            IOptions<SendToCPiSettings> serviceSettings,
            ICPiEncryption cpiEncryption,
            ICPiCompression cpiCompression,
            ILogger<SendToCPiService> logger,
            IEmailSender emailSender,
            IEmailTemplateService emailTemplateService,
            IUrlHelper url)
        {
            _user = user;
            _authService = authService;
            _userManager = userManager;
            _context = context.HttpContext;
            _amsSettings = amsSettings;
            _serviceSettings = serviceSettings.Value;
            _cpiEncryption = cpiEncryption;
            _cpiCompression = cpiCompression;
            _logger = logger;
            _emailSender = emailSender;
            _emailTemplateService = emailTemplateService;
            _url = url;
        }

        protected string RunTimeErrorMessage => "Unable to upload instructions. " +
            "CPI has been notified and is working to resolve the issue. " +
            "If you need to send instructions immediately, " +
            "please contact your CPI representative or call (301) 424-8890.";

        public async Task<string> GetCPiClientCode()
        {
            if (string.IsNullOrEmpty(_cpiClientCode))
            {
                if (_user.HasRespOfficeFilter(SystemType.AMS))
                {
                    var userAMSRespOffices = await _userManager.GetUserRespOfficesBySystem(_user.GetUserIdentifier(), SystemType.AMS);

                    foreach (var respOffice in userAMSRespOffices)
                    {
                        if ((await _authService.AuthorizeAsync(_user, respOffice, AMSAuthorizationPolicy.FullModifyByRespOffice)).Succeeded)
                        {
                            _cpiClientCode = respOffice;
                            break;
                        }
                    }
                }
                else
                    _cpiClientCode = await _amsSettings.GetMainCPIClientCode();
            }

            return _cpiClientCode;
        }

        protected async Task<string> GetEndpointUrl()
        {
            if (!string.IsNullOrEmpty(_serviceSettings.EndpointUrl))
                return _serviceSettings.EndpointUrl;

            return (await _amsSettings.GetSetting()).SendToCPiURL;
        }

        public async Task<int> GetSessionId()
        {
            var email = _user.GetEmail();
            var clientCode = await GetCPiClientCode();

            try
            {
                using (var sendToCPiClient = new cpiEARSCommunicationSoapClient(await GetBindingForEndpoint(), new EndpointAddress(await GetEndpointUrl())))
                {
                    var encryptionKey = _cpiEncryption.Decrypt((await sendToCPiClient.GetEncryptionKeyAsync(30)).Body.GetEncryptionKeyResult, true);
                    var response = await sendToCPiClient.WriteSessionAsync(
                        _cpiEncryption.Encrypt(clientCode, encryptionKey),
                        _cpiEncryption.Encrypt(email, encryptionKey));

                    return response.Body.WriteSessionResult;
                }
            }
            catch (Exception e)
            {
                _logger.LogError(e, "AMS web service create session failed using email {0} and client code {1}.", email, clientCode);
                await SendErrorNotification($"Error Creating Session For AMS User.", e);
                throw new Exception(RunTimeErrorMessage);
            }
        }

        public async Task<bool> ValidateAccount()
        {
            var email = _user.GetEmail();
            var clientCode = await GetCPiClientCode();

            try
            {
                using (var sendToCPiClient = new cpiEARSCommunicationSoapClient(await GetBindingForEndpoint(), new EndpointAddress(await GetEndpointUrl())))
                {
                    var encryptionKey = _cpiEncryption.Decrypt((await sendToCPiClient.GetEncryptionKeyAsync(30)).Body.GetEncryptionKeyResult, true);
                    var response = await sendToCPiClient.ValidateAccountAMSAsync(
                        _cpiEncryption.Encrypt(email, encryptionKey),
                        _cpiEncryption.Encrypt(clientCode, encryptionKey),
                        (await _authService.AuthorizeAsync(_user, AMSAuthorizationPolicy.FullModify)).Succeeded,
                        await _amsSettings.IsMultiClient(),
                        _context.Connection.RemoteIpAddress.ToString());

                    return response.Body.ValidateAccountAMSResult;
                }
            }
            catch (Exception e)
            {
                _logger.LogError(e, "AMS web service authentication failed using email {0} and client code {1}.", email, clientCode);
                await SendErrorNotification($"Error Validating AMS User.", e);
                throw new Exception(RunTimeErrorMessage);
            }
        }

        public async Task<DateTime> UploadInstructions(List<SendToCPiData> data)
        {
            if (data.Count == 0)
                throw new Exception("There is nothing to send.");

            //prepare instructions for upload
            //  convert list to xml
            //  compress xml to byte array
            var instructions = new byte[] { };
            var ns = new XmlSerializerNamespaces(); ns.Add("", "");
            var serializer = new XmlSerializer(typeof(List<SendToCPiData>), new XmlRootAttribute("NewDataSet"));
            using (var msOut = new MemoryStream())
            {
                using (var writer = XmlWriter.Create(msOut, new XmlWriterSettings { OmitXmlDeclaration = true }))
                {
                    serializer.Serialize(writer, data, ns);
                }

                instructions = _cpiCompression.Compress(msOut);

                if (_serviceSettings.DebugMode)
                {
                    //decompress for testing
                    var ds = _cpiCompression.DecompressToDataSet(instructions);

                    //view xml for testing
                    var xml = Encoding.UTF8.GetString(msOut.ToArray());
                }
            }

            //do not upload in DebugMode
            if (_serviceSettings.DebugMode)
                throw new Exception($"Debug mode is on. {data.Count} instruction(s) NOT uploaded.");

            //upload instructions
            var email = _user.GetEmail();
            var clientCode = await GetCPiClientCode();
            var sendToCPiDate = new DateTime(100, 1, 1);

            try
            {
                using (var sendToCPiClient = new cpiEARSCommunicationSoapClient(await GetBindingForEndpoint(), new EndpointAddress(await GetEndpointUrl())))
                {
                    var encryptionKey = _cpiEncryption.Decrypt((await sendToCPiClient.GetEncryptionKeyAsync(30)).Body.GetEncryptionKeyResult, true);
                    var response = await sendToCPiClient.AMSUploadInstructionAsync(
                        _cpiEncryption.Encrypt(email, encryptionKey),
                        _cpiEncryption.Encrypt(clientCode, encryptionKey),
                        data.Count,
                        instructions);

                    sendToCPiDate = response.Body.AMSUploadInstructionResult;
                }
            }
            catch (Exception e)
            {
                _logger.LogError(e, "AMS upload instructions failed using email {0} and client code {1}.", email, clientCode);
                await SendErrorNotification($"Error Uploading {data.Count} AMS Instructions.", e);
                throw new Exception(RunTimeErrorMessage);
            }

            //error handling
            var message = "Unable to send instructions to CPI.";

            if (sendToCPiDate == DateTime.ParseExact("1/1/0100", "M/d/yyyy", CultureInfo.InvariantCulture))
                throw new Exception(message);

            if (sendToCPiDate == DateTime.ParseExact("1/2/0100", "M/d/yyyy", CultureInfo.InvariantCulture))
                throw new Exception($"{message} Authentication failed.");

            if (sendToCPiDate == DateTime.MinValue)
                throw new Exception(message);

            return sendToCPiDate;
        }

        private async Task<Binding> GetBindingForEndpoint()
        {
            var endpointUrl = await GetEndpointUrl();
            var timeoutInSeconds = _serviceSettings.TimeoutInSeconds;

            HttpBindingBase binding;
            if (endpointUrl.StartsWith("https://"))
                binding = new BasicHttpsBinding(BasicHttpsSecurityMode.Transport);
            else
                binding = new BasicHttpBinding(BasicHttpSecurityMode.TransportCredentialOnly);

            var integerMaxValue = int.MaxValue;
            binding.MaxBufferSize = integerMaxValue;
            binding.MaxReceivedMessageSize = integerMaxValue;
            //binding.ReaderQuotas = System.Xml.XmlDictionaryReaderQuotas.Max;
            //binding.AllowCookies = true;

            if (timeoutInSeconds > 0)
            {
                binding.ReceiveTimeout = new TimeSpan(0, 0, timeoutInSeconds);
                binding.SendTimeout = new TimeSpan(0, 0, timeoutInSeconds);
                binding.OpenTimeout = new TimeSpan(0, 0, timeoutInSeconds);
                binding.CloseTimeout = new TimeSpan(0, 0, timeoutInSeconds);
            }

            return binding;
        }

        private async Task<EmailSenderResult> SendErrorNotification(string message, Exception e)
        {
            if (string.IsNullOrEmpty(_serviceSettings.ErrorNotificationRecipients))
                return new EmailSenderResult() { ErrorMessage = "Notification recipient not found. Unable to send email." };

            var recipients = _serviceSettings.ErrorNotificationRecipients.Split(',')
                                .Select(email => new MailAddress(email))
                                .ToList();
            var error = string.IsNullOrEmpty(e.InnerException?.Message) ? e.Message : e.InnerException.Message;
            var subject = "AMS SendToCPi Error";
            var body = $"<p>{message}</p>" +
                $"<p>" +
                $"<strong>User:</strong> {_user.GetFullName()}<br />" +
                $"<strong>Email:</strong> {_user.GetEmail()}<br />" +
                $"<strong>Client Code:</strong> {await GetCPiClientCode()}<br />" +
                $"</p>" +
                $"<p>" +
                $"<strong>Client Url:</strong> {_url.ApplicationBaseUrl(_context.Request.Scheme)}<br />" +
                $"<strong>Remote IP:</strong> {_context.Connection.RemoteIpAddress}<br />" +
                $"<strong>Web Service Url:</strong> {await GetEndpointUrl()}<br />" +
                $"</p>" +
                $"<p>" +
                $"<strong>Error:</strong> {error}<br />" +
                $"</p>";

            var emailMessage = await _emailTemplateService.GetNotificationMessage(subject, body);
            emailMessage.ApplyData(new EmailContent() { LogoUrl = _url.CPiLogoLink(_context.Request.Scheme) });
            return await _emailSender.SendEmailAsync(recipients, emailMessage.Subject, emailMessage.Body);
        }
    }
}
