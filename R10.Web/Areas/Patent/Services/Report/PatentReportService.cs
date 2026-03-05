using Microsoft.AspNetCore.Http;
using Microsoft.EntityFrameworkCore;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Patent.ViewModels.Report;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Linq;
using System.Reflection;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Areas.Patent.Services
{
    public class PatentReportService
    {
        private readonly IApplicationDbContext _repository;
        private readonly IHttpContextAccessor _httpContextAccessor;

        public PatentReportService(
                IApplicationDbContext repository
            , IHttpContextAccessor httpContextAccessor
            )
        {
            _repository = repository;
            _httpContextAccessor = httpContextAccessor;
        }

        public IDSCrossCheckData GetIDSCrossCheckData(PatIDSCrossCheckViewModel criteria)
        {
            IDSCrossCheckData data = new IDSCrossCheckData();
            data.FullDataViewModels = GetIDSCrossCheckDataInDB(criteria);

            if (data.FullDataViewModels.Count() > 0)
            {
                data.ComparingCasesViewModels = new List<PatIDSCrossCheckDataViewModel>();
                List<int> ComparingAppIds = data.FullDataViewModels.Select(c => c.AppID).Distinct().ToList();
                foreach(int AppID in ComparingAppIds)
                {
                    PatIDSCrossCheckDataViewModel viewModel = data.FullDataViewModels.FirstOrDefault(c => c.AppID == AppID);
                    data.ComparingCasesViewModels.Add(viewModel);
                }
                data.BaseCaseViewModel = data.FullDataViewModels.FirstOrDefault();
            }

            foreach (PropertyInfo propertyInfo in criteria.GetType().GetProperties())
            {
                foreach (PropertyInfo propertyInfoData in criteria.GetType().GetProperties())
                {
                    if (propertyInfoData.Name.Equals(propertyInfo.Name))
                    {
                        propertyInfoData.SetValue(data, propertyInfo.GetValue(criteria, null));
                        break;
                    }
                }
            }

            return data;
        }

        private IList<PatIDSCrossCheckDataViewModel> GetIDSCrossCheckDataInDB(PatIDSCrossCheckViewModel criteria)
        {
            IList<PatIDSCrossCheckDataViewModel> result = new List<PatIDSCrossCheckDataViewModel>();
            using (SqlCommand cmd = new SqlCommand("procWebPatIDSCrossCheck"))
            {
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.CommandTimeout = 0;
                cmd.Connection = new SqlConnection(_repository.Database.GetDbConnection().ConnectionString);
                if (cmd.Connection?.State == ConnectionState.Closed)
                    cmd.Connection.Open();
                criteria.ReportFormat = 4;
                foreach (PropertyInfo propertyInfo in criteria.GetType().GetProperties())
                {
                    if (propertyInfo.Name.Equals("LanguageCode"))
                        continue;
                    if (propertyInfo.PropertyType.Name.Equals("String"))
                    {
                        var value = propertyInfo.GetValue(criteria, null);
                        if (value != null)
                            propertyInfo.SetValue(criteria, value.ToString().Replace('*', '%').Replace('?', '_'));
                        else
                        {
                            if (propertyInfo.Name.EndsWith("Op"))
                            {
                                propertyInfo.SetValue(criteria, "eq");
                            }
                        }
                    }
                    cmd.Parameters.AddWithValue("@"+ propertyInfo.Name, propertyInfo.GetValue(criteria, null));
                    
                }
                cmd.Parameters.AddWithValue("@UserID", _httpContextAccessor.HttpContext.User.GetUserIdentifier());

                SqlDataReader reader = cmd.ExecuteReader();
                while (reader.Read())
                {
                    PatIDSCrossCheckDataViewModel viewModel = new PatIDSCrossCheckDataViewModel();
                    if (reader["BaseAppId"] != DBNull.Value)
                    {
                        viewModel.BaseAppId = (int)reader["BaseAppId"];
                        viewModel.BaseCaseNumber = reader["BaseCaseNumber"] != DBNull.Value ? (string)reader["BaseCaseNumber"] : null;
                        viewModel.BaseCountry = reader["BaseCountry"] != DBNull.Value ? (string)reader["BaseCountry"] : null;
                        viewModel.BaseSubCase = reader["BaseSubCase"] != DBNull.Value ? (string)reader["BaseSubCase"] : null;
                        viewModel.BaseCaseType = reader["BaseCaseType"] != DBNull.Value ? (string)reader["BaseCaseType"] : null;
                        viewModel.RowID = (int)reader["RowID"];
                        viewModel.AppID = (int)reader["AppID"];
                        viewModel.RelatedCasesId = (int)reader["RelatedCasesId"];
                        viewModel.CaseNumber = reader["CaseNumber"] != DBNull.Value ? (string)reader["CaseNumber"] : null;
                        viewModel.Country = reader["Country"] != DBNull.Value ? (string)reader["Country"] : null;
                        viewModel.SubCase = reader["SubCase"] != DBNull.Value ? (string)reader["SubCase"] : null;
                        viewModel.RelCountries = reader["RelCountries"] != DBNull.Value ? (string)reader["RelCountries"] : null;
                        viewModel.CaseType = reader["CaseType"] != DBNull.Value ? (string)reader["CaseType"] : null;
                        viewModel.RelPubNo = reader["RelPubNo"] != DBNull.Value ? (string)reader["RelPubNo"] : null;
                        viewModel.RelPubDate = reader["RelPubDate"] == DBNull.Value ? null : (DateTime?)reader["RelPubDate"];
                        viewModel.RelPatNo = reader["RelPatNo"] != DBNull.Value ? (string)reader["RelPatNo"] : null;
                        viewModel.RelIssDate = reader["RelIssDate"] == DBNull.Value ? null : (DateTime?)reader["RelIssDate"];
                        viewModel.CitedInMaster = (bool)reader["CitedInMaster"];
                        viewModel.CitedInCompare = (bool)reader["CitedInCompare"];
                        viewModel.RelatedDateFiledInMaster = reader["RelatedDateFiledInMaster"] == DBNull.Value ? null : (DateTime?)reader["RelatedDateFiledInMaster"];
                        viewModel.RelatedDateFiledInCompare = reader["RelatedDateFiledInCompare"] == DBNull.Value ? null : (DateTime?)reader["RelatedDateFiledInCompare"];
                        viewModel.ActiveSwitchInMaster = (bool)reader["ActiveSwitchInMaster"];
                        viewModel.ActiveSwitchInCompare = (bool)reader["ActiveSwitchInCompare"];
                    }
                    result.Add(viewModel);
                }

                return result;
            }
        }

        public class IDSCrossCheckData : PatIDSCrossCheckViewModel
        {
            public IList<PatIDSCrossCheckDataViewModel> FullDataViewModels { get; set; }
            public IList<PatIDSCrossCheckDataViewModel> ComparingCasesViewModels { get; set; }
            public PatIDSCrossCheckDataViewModel BaseCaseViewModel { get; set; }
        }
    }
}
