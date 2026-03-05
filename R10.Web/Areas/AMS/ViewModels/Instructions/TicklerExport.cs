using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class TicklerExport //: TicklerExportBase
    {
        [Display(Name = "LabelCaseNumber")]
        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Country")]
        public string CountryName { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Case Type")]
        public string CPICaseType { get; set; }
        [Display(Name = "Title")]
        public string CPITitle { get; set; }
        [Display(Name = "Status")]
        public string CPIStatus { get; set; }
        [Display(Name = "Abstract")]
        public string CPIAbstract { get; set; }

        [Display(Name = "LabelOwner")]
        public string CPIOwner { get; set; }
        [Display(Name = "Inventors")]
        public string CPIInventors { get; set; }
        [Display(Name = "LabelClient")]
        public string CPIClient { get; set; }
        [Display(Name = "Reference")]
        public string ClientRef { get; set; }

        [Display(Name = "App No")]
        public string CPIAppNo { get; set; }
        [Display(Name = "Pat No")]
        public string CPIPatNo { get; set; }
        [Display(Name = "Expiration Date")]
        public DateTime? CPIExpireDate { get; set; }

        [Display(Name = "No")]
        public string AnnuityNoDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime? AnnuityDueDate { get; set; }
        [Display(Name = "Amount")]
        public decimal TotalCost { get; set; }
        [Display(Name = "Cost to Expire")]
        public decimal CostToExpiration { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }
        [Display(Name = "Remarks")]
        public string ClientInstrxRemarks { get; set; }

        public string Products { get; set; }


        [Display(Name = "Licensor{{,}} Licensee{{,}} License No{{,}} Start Date{{,}} Expiration Date")]
        public string Licensees { get; set; }

        [Display(Name = "Patent Score")]
        public double PatentScore { get; set; }

        [Display(Name = "Weblinks URL")]
        public string? WebLinksUrl { get; set; }
    }
}
