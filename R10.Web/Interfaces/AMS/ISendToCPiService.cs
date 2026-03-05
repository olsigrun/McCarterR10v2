using R10.Web.Areas.AMS.ViewModels;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface ISendToCPiService
    {
        Task<string> GetCPiClientCode();
        Task<bool> ValidateAccount();
        Task<DateTime> UploadInstructions(List<SendToCPiData> data);
        Task<int> GetSessionId();
    }
}
