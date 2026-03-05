using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Localization;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Patent.ViewModels.Report;
using R10.Web.Models;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Reflection;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessRTS)]
    public class ActionCompareExceptionController : BaseController
    {
        private readonly IRTSService _rtsService;
        private readonly IStringLocalizer<SharedResource> _localizer;
        private readonly IConfiguration _configuration;

        public ActionCompareExceptionController(IRTSService rtsService,
                                  IStringLocalizer<SharedResource> localizer, IConfiguration configuration)
        {
            _rtsService = rtsService;
            _localizer = localizer;
            _configuration = configuration;
        }

        public void SetCriteria(PLActionCompareExceptionViewModel criteria)
        {
            HttpContext.Session.SetInt32("PLActionCompareExceptionActionCutOffMonths", criteria.ActionCutOffMonths);
            HttpContext.Session.SetString("PLActionCompareExceptionCaseNumber", criteria.CaseNumber==null?"":criteria.CaseNumber);
            HttpContext.Session.SetString("PLActionCompareExceptionCaseType", criteria.CaseType==null?"":criteria.CaseType);
            HttpContext.Session.SetInt32("PLActionCompareExceptionCompareOptions", criteria.CompareOptions);
            HttpContext.Session.SetString("PLActionCompareExceptionCountry", criteria.Country==null?"":criteria.Country);
            HttpContext.Session.SetInt32("PLActionCompareExceptionReportFormat", criteria.ReportFormat);
            HttpContext.Session.SetString("PLActionCompareExceptionSubCase", criteria.SubCase==null?"":criteria.SubCase);
            HttpContext.Session.SetString("PLActionCompareExceptionRespOffice", criteria.RespOffice == null ? "" : criteria.RespOffice);
            HttpContext.Session.SetString("PLActionCompareExceptionRespOffices", criteria.RespOffices == null ? "" : criteria.RespOffices);
        }

        public IActionResult GetActionCompareResultData([DataSourceRequest] DataSourceRequest request)
        {
            List<RTSActionCompareExceptionViewModel> resultList = new List<RTSActionCompareExceptionViewModel>();
            PLActionCompareExceptionViewModel _criteria = new PLActionCompareExceptionViewModel()
            {
                ActionCutOffMonths = (int)(HttpContext.Session.GetInt32("PLActionCompareExceptionActionCutOffMonths") == null ? 0 : HttpContext.Session.GetInt32("PLActionCompareExceptionActionCutOffMonths")),
                CaseNumber = HttpContext.Session.GetString("PLActionCompareExceptionCaseNumber") == "" ? null : HttpContext.Session.GetString("PLActionCompareExceptionCaseNumber"),
                CaseType = HttpContext.Session.GetString("PLActionCompareExceptionCaseType") == "" ? null : HttpContext.Session.GetString("PLActionCompareExceptionCaseType"),
                CompareOptions = (int)(HttpContext.Session.GetInt32("PLActionCompareExceptionCompareOptions") == null ? 0 : HttpContext.Session.GetInt32("PLActionCompareExceptionCompareOptions")),
                Country = HttpContext.Session.GetString("PLActionCompareExceptionCountry") == "" ? null : HttpContext.Session.GetString("PLActionCompareExceptionCountry"),
                ReportFormat = (int)(HttpContext.Session.GetInt32("PLActionCompareExceptionReportFormat") == null ? 0 : HttpContext.Session.GetInt32("PLActionCompareExceptionReportFormat")),
                SubCase = HttpContext.Session.GetString("PLActionCompareExceptionSubCase") == "" ? null : HttpContext.Session.GetString("PLActionCompareExceptionSubCase"),
                RespOffice = HttpContext.Session.GetString("PLActionCompareExceptionRespOffice") == "" ? null : HttpContext.Session.GetString("PLActionCompareExceptionRespOffice"),
                RespOffices = HttpContext.Session.GetString("PLActionCompareExceptionRespOffices") == "" ? null : HttpContext.Session.GetString("PLActionCompareExceptionRespOffices")
            };

            using (SqlConnection sqlConnection = new SqlConnection(_configuration.GetConnectionString("DefaultConnection")))
            {
                using (SqlCommand cmd = new SqlCommand())
                {
                    cmd.CommandText = "procWebPLRptBatchCompareAction";
                    cmd.CommandType = System.Data.CommandType.StoredProcedure;
                    cmd.Connection = sqlConnection;
                    cmd.CommandTimeout = 0;

                    foreach (PropertyInfo propertyInfo in _criteria.GetType().GetProperties())
                    {
                        if (!(propertyInfo.Name.Contains("Criteria") && propertyInfo.PropertyType.Name.Equals("String")))
                        {
                            SqlParameter param = new SqlParameter();
                            param.ParameterName = "@" + propertyInfo.Name;
                            param.Value = propertyInfo.PropertyType.Name.Equals("String") && propertyInfo.GetValue(_criteria, null)  != null?
                                propertyInfo.GetValue(_criteria, null).ToString().Replace('*', '%').Replace('?', '_'):
                                propertyInfo.GetValue(_criteria, null);
                            cmd.Parameters.Add(param);
                        }
                    }

                    SqlParameter paramUserId = new SqlParameter();
                    paramUserId.ParameterName = "@UserId";
                    paramUserId.Value = User.Claims.FirstOrDefault(c => c.Type == "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier").Value;
                    cmd.Parameters.Add(paramUserId);

                    sqlConnection.Open();

                    SqlDataReader reader = cmd.ExecuteReader();
                    while (reader.Read())
                    {
                        RTSActionCompareExceptionViewModel current = new RTSActionCompareExceptionViewModel();
                        current.AppId = (int)reader["AppId"];
                        current.PLAppId = (int)reader["PLAppId"];
                        current.CaseNumber = (string)reader["CaseNumber"];
                        current.Country = (string)reader["Country"];
                        current.SubCase = (string)reader["SubCase"];
                        current.CaseType = (string)reader["CaseType"];
                        current.ApplicationStatus = (string)reader["ApplicationStatus"];
                        current.ActionType_ = (string)reader["ActionType_"];
                        current.PMSBaseDate = (DateTime?)((reader["PMSBaseDate"] == DBNull.Value) ? null : reader["PMSBaseDate"]);
                        current.PMSDueDate = (DateTime?)((reader["PMSDueDate"] == DBNull.Value) ? null : reader["PMSDueDate"]);
                        current.PTOBaseDate = (DateTime?)((reader["PTOBaseDate"] == DBNull.Value) ? null : reader["PTOBaseDate"]);
                        current.PTODueDate = (DateTime?)((reader["PTODueDate"] == DBNull.Value) ? null : reader["PTODueDate"]);

                        resultList.Add(current);
                    }
                }
                return Json(resultList.ToDataSourceResult(request));
            }
        }
    }
}
