using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class SendToCPiData
    {
        public string Client { get; set; }
        public string DocNo { get; set; }
        public string CtryWipo { get; set; }
        public string SubCase { get; set; }
        public string PayType { get; set; }
        public int DueYear { get; set; }
        public int DueMonth { get; set; }
        public int DueDay { get; set; }
        public string AppNo { get; set; }
        public string PubNo { get; set; }
        public string PatNo { get; set; }
        public string Tarif { get; set; }
        public string Instruct { get; set; }
    }
}
