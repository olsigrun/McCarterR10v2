using R10.Core;
using R10.Core.Entities.DMS;
using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using R10.Web.Areas.Patent.ViewModels;
using R10.Core.Entities;

namespace R10.Web.Interfaces
{
    public interface IEPOService
    {
        Task<int> DownloadEPOMailDocuments(List<int> appIds, string userName, string userEmail, int logId = 0);
        bool IsAPIOn();
    }
}
