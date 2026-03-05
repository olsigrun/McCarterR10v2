using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSInstructionReportViewModel //: AMSInstructionViewModel //ERROR WHEN INHERITING AMSInstructionViewModel ???
    {
        public int AnnId { get; set; }
        public int DueId { get; set; }
        public int? AppId { get; set; }
        public string CPIClientCode { get; set; }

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

        [Display(Name = "Owner")]
        public string CPIOwner { get; set; }
        [Display(Name = "Inventors")]
        public string CPIInventors { get; set; }
        public string CPIClient { get; set; }
        public string ClientRef { get; set; }

        public string CPIPrioNo { get; set; }
        public DateTime? CPIPrioDate { get; set; }
        public string CPIPrioCountry { get; set; }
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
        public string ClientInstructionType { get; set; }
        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public string CPIInstructionType { get; set; }
        public string ClientInstrxRemarks { get; set; }

        public bool HasClientInstrxRemarks { get; set; }
        public bool HasDecisionConflict { get; set; }
        public bool IsInstructed { get; set; }
        public bool IsNP { get; set; }
        public bool HasPatLicensee { get; set; }
        public bool HasPatProducts { get; set; }
        public bool ClientInstructionSentToCPIFlag { get; set; }

        public bool Instructable { get; set; } = true;
        public byte[] tStamp { get; set; }

        public string Products { get; set; }
        public List<LicenseeExport> Licensees { get; set; }

        public double PatentScore { get; set; }
        public bool ClientShowCostToExpiration { get; set; }
    }
}
