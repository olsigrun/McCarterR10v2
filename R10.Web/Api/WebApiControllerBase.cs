using Microsoft.AspNetCore.Mvc;
using R10.Core.Entities;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Api.Models;
using R10.Web.Filters;
using System.Text.Json;

namespace R10.Web.Api
{
    [ServiceFilter(typeof(ExceptionFilter))]
    public class WebApiControllerBase : ControllerBase
    {
        protected readonly IEntityService<WebServiceLog> _logService;

        public WebApiControllerBase(IEntityService<WebServiceLog> logService)
        {
            _logService = logService;
        }

        protected async Task<int> InitWebService(string methodName, DateTime? startDate = null, DateTime? endDate = null, DateTime? runDate = null, CPiWebApiStatus statusType = CPiWebApiStatus.NotSet, int recCount = 0)
        {
            WebServiceLog log = new WebServiceLog()
            {
                Method = methodName,
                LoginName = User.GetUserName(),
                StartDate = startDate,
                EndDate = endDate,
                RunDate = runDate,
                Status = statusType.ToString(),
                RecordCount = recCount
            };

            await _logService.Add(log);

            return log.LogId;
        }

        protected async Task UpdateWebServiceLog(int logId, CPiWebApiStatus statusType, int recCount = 0, DateTime? endDate = null)
        {
            var log = await _logService.GetByIdAsync(logId);
            if (log != null)
            {
                log.Status = statusType.ToString();
                log.RecordCount = recCount;
                log.EndDate = endDate;
                await _logService.Update(log);
            }
        }

        protected ApiError GetWebApiError(WebApiValidationException exception)
        {
            return new ApiError(exception.Message, JsonSerializer.Deserialize<List<string>>(exception.InnerException?.Message ?? ""));
        }
    }

    public enum CPiWebApiStatus
    {
        NotSet,
        Success,
        Failed
    }
}
