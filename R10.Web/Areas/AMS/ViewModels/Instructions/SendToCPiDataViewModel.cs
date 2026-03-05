using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class SendToCPiDataViewModel : SendToCPiData
    {
        public int DueID { get; set; }
        public DateTime ClientInstructionDate { get; set; }
        public int ClientInstructionLogId { get; set; }
    }
}
