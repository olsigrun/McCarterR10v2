using Microsoft.CodeAnalysis.CSharp.Syntax;
using Microsoft.Extensions.Options;
using R10.Core.Entities;
using R10.Web.Models.IManageModels;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Security.Claims;
using System.Text.Json;

namespace R10.Web.Services.iManage
{
    public class iManageClientFactory : IiManageClientFactory
    {
        private readonly IiManageAuthProvider _authProvider;
        private readonly iManageSettings _iManageSettings;

        public iManageClientFactory(IiManageAuthProvider authProvider, IOptions<iManageSettings> iManageSettings)
        {
            _authProvider = authProvider;
            _iManageSettings = iManageSettings.Value;
        }

        public async Task<iManageClient> GetClient()
        {
            return await GetClient(_authProvider.GetAuthenticationFlow());
        }

        public async Task<iManageClient?> GetClient(bool ignoreError = false)
        {
            try
            {
                return await GetClient(_authProvider.GetAuthenticationFlow());
            }
            catch (iManageServiceException ex)
            {
                if (ignoreError)
                    return null;

                throw ex;
            }
        }

        public async Task<iManageClient> GetServiceClient()
        {
            return await GetClient(_iManageSettings.ClientServiceAccountAuthentication);
        }

        private async Task<iManageClient> GetClient(iManageAuthenticationFlow authFlow)
        {
            AuthData? authData = await _authProvider.AcquireTokenSilent(authFlow);

            if (authData == null && authFlow == iManageAuthenticationFlow.Ropc)
                authData = await _authProvider.GetAuthDataByRopc();

            if (authData != null)
                return new iManageClient(authData, _iManageSettings.Library ?? "");

            throw new iManageServiceException("Error getting iManage work client.", HttpStatusCode.BadRequest);
        }
    }

    public interface IiManageClientFactory
    {
        Task<iManageClient> GetClient();

        /// <summary>
        /// Use in methods without iManageAuthorizationFilter.
        /// Returns null instead of throwing iManageServiceException.
        /// </summary>
        /// <param name="ignoreError"></param>
        /// <returns></returns>
        Task<iManageClient?> GetClient(bool ignoreError);

        Task<iManageClient> GetServiceClient();
    }

    public class iManageClient : HttpClient
    {
        public iManageClient(AuthData authData, string library)
        {
            AuthData = authData;
            Library = library;

            var customerId = authData.Data?.User?.CustomerId ?? 0;
            var apiUrl = authData.Data?.Versions?.FirstOrDefault()?.Url ?? ""; //https://cloudimanage.com/work/api/v2
            var customerEndpoint = $"/customers/{customerId}/"; //needs trailing slash for BaseAddress to work

            base.DefaultRequestHeaders.CacheControl = new CacheControlHeaderValue
            {
                NoCache = true
            };
            base.DefaultRequestHeaders.Add("X-Auth-Token", authData.XAuthToken);
            base.BaseAddress = new Uri($"{apiUrl}{customerEndpoint}");
        }

        public AuthData AuthData { get; }
        public string Library { get; }

        //todo: handle unauthorized response when cookie is still active but token is invalid
        //
        //public new async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request)
        //{
        //    var tokenSource = new CancellationTokenSource();
        //    return await SendAsync(request, tokenSource.Token);
        //}

        //public override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        //{
        //    var response = await base.SendAsync(request, cancellationToken);
        //    if (response.StatusCode == HttpStatusCode.Unauthorized)
        //    {
        //        //todo: logout and delete cookie
        //        //throw new UnauthorizedAccessException();
        //    }
        //    return response;
        //}
    }
}
