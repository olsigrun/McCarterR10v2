using Microsoft.AspNetCore.Hosting;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Helpers
{
    public static class AMSHelper
    {
        //MOVED TO FileHelper
        //private static string AMSLogFolder => @"UserFiles\Logs\AMS";

        //MOVED TO FileHelper
        //public static string GetAMSLogFolder(this IHostingEnvironment hostingEnvironment)
        //{
        //    var dir = new DirectoryInfo(Path.Combine(hostingEnvironment.ContentRootPath, AMSHelper.AMSLogFolder));
        //    if (!dir.Exists)
        //        dir.Create();

        //    return dir.FullName;
        //}

        //MOVED TO FileHelper
        //public static string AppendTimeStamp(this string fileName)
        //{
        //    return string.Concat(
        //        Path.GetFileNameWithoutExtension(fileName),
        //        "_",
        //        DateTime.Now.ToString("yyyyMMddHHmmssfff"),
        //        Path.GetExtension(fileName)
        //        );
        //}

        //MOVED TO QueryHelper
        //public static string GetToken(this List<QueryFilterViewModel> mainSearchFilters)
        //{
        //    var token = mainSearchFilters.FirstOrDefault(f => f.Property == "Token");
        //    if (token != null)
        //    {
        //        mainSearchFilters.Remove(token);
        //        return token.Value;
        //    }

        //    return "";
        //}

        public static bool GetServiceFeeOption(this List<QueryFilterViewModel> mainSearchFilters, bool hasServiceFee)
        {
            var includeServiceFeeOption = mainSearchFilters.FirstOrDefault(f => f.Property == "IncludeServiceFee");
            var includeServiceFee = hasServiceFee && includeServiceFeeOption != null;

            mainSearchFilters.Remove(includeServiceFeeOption);

            return includeServiceFee;
        }
    }
}
