using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.ViewModels
{
    public class InstructionViewModel
    {
        public int InvId { get; set; }
        public int AppId { get; set; }
        public int ActId { get; set; }
        public int DueId { get; set; } //DDId
        public int FFDueId { get; set; }
        public string RespOffice { get; set; }

        public string CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string Country { get; set; }
        [Display(Name = "Country")]
        public string CountryName { get; set; }
        [Display(Name = "Sub Case")]
        public string SubCase { get; set; }
        [Display(Name = "Case Type")]
        public string CaseType { get; set; }
        [Display(Name = "Status")]
        public string ApplicationStatus { get; set; }
        [Display(Name = "Title")]
        public string Title { get; set; }
        [Display(Name = "Abstract")]
        public List<InvAbstract> Abstract { get; set; } = new List<InvAbstract>();

        //public int? ClientID { get; set; }
        public string ClientCode { get; set; }
        public string ClientName { get; set; }
        public string ClientRef { get; set; }
        //public string Owners { get; set; }
        [Display(Name = "Inventors")]
        public string Inventors { get; set; }

        [Display(Name = "Application No.")]
        public string AppNumber { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }

        [Display(Name = "Patent No.")]
        public string PatNumber { get; set; }

        [Display(Name = "Issue Date")]
        public DateTime? IssDate { get; set; }

        [Display(Name = "Expiration Date")]
        public DateTime? ExpDate { get; set; }


        [Display(Name = "Action Due")]
        public string ActionDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime DueDate { get; set; }

        [Display(Name = "Instruction")]
        public string ClientInstructionType { get; set; }
        [Display(Name = "Instruction")]
        public string ClientInstruction { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public string ClientInstrxRemarks { get; set; }

        public bool IsInstructed { get; set; }
        public bool HasPatLicensee { get; set; }
        public bool HasPatProducts { get; set; }
        public bool HasCountries { get; set; }
        public bool ClientInstructionSentToAssocFlag { get; set; }
        //public DefaultImageViewModel DefaultImage { get; set; }

        public string? ActionType { get; set; }

        public bool Instructable { get; set; } = true;
        public byte[] tStamp { get; set; }

        public double PatentScore { get; set; }

        public int CostEstimatorId { get; set; }
    }
}
