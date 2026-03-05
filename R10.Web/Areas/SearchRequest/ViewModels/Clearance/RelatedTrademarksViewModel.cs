using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class RelatedTrademarkViewModel
    {
        public int KeyId { get; set; }
        public int TmkId { get; set; }
        public int? TmcId { get; set; }

        [Display(Name = "Docket Number")]
        public string RelatedCaseNumber { get; set; }

        [Display(Name = "Status")]
        public string TrademarkStatus { get; set; }

        [Display(Name = "Status Date")]
        public DateTime? TrademarkStatusDate { get; set; }

        [Display(Name = "Client")]
        public string? ClientCode { get; set; }

        public string? ClientName { get; set; }

        [Display(Name = "Trademark")]
        public string? TrademarkName { get; set; }

        public byte[]? tStamp { get; set; }
    }
}
