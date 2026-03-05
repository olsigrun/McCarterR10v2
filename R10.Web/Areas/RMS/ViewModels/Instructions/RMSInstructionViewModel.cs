using R10.Core.Entities.RMS;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Helpers;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSInstructionViewModel
    {
        public int TmkId { get; set; }
        public int ActId { get; set; }
        public int DueId { get; set; } //DDId
        public int RMSDueId { get; set; }
        public string? RespOffice { get; set; }

        public string? CaseNumber { get; set; }
        [Display(Name = "Country")]
        public string? Country { get; set; }
        [Display(Name = "Country")]
        public string? CountryName { get; set; }
        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }
        [Display(Name = "Case Type")]
        public string? CaseType { get; set; }
        [Display(Name = "Trademark Name")]
        public string? TrademarkName { get; set; }
        [Display(Name = "Goods")]
        public List<TrademarkClass>? Goods { get; set; }

        //public int? ClientID { get; set; }
        public string? ClientCode { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }

        public string? OwnerName { get; set; }

        [Display(Name = "Registration No.")]
        public string? RegNumber { get; set; }
        [Display(Name = "Registration Date")]
        public DateTime? RegDate { get; set; }

        [Display(Name = "Action Due")]
        public string? ActionDue { get; set; }
        [Display(Name = "Due Date")]
        public DateTime DueDate { get; set; }

        [Display(Name = "Instruction")]
        public string? ClientInstructionType { get; set; }
        [Display(Name = "Instruction")]
        public string? ClientInstruction { get; set; }
        public DateTime? ClientInstructionDate { get; set; }
        public string ClientInstrxRemarks { get; set; }

        //public bool IsInstructed { get; set; }
        public bool HasTmkLicensee { get; set; }
        public bool HasTmkProducts { get; set; }
        public bool ClientInstructionSentToAssocFlag { get; set; }

        public string? ActionType { get; set; }

        //[Display(Name = "Image")]
        //public string ImageFile { get; set; }

        //[NoExport]
        //[Display(Name = "Image")]
        //public string ThumbnailFile { get; set; }
        public DefaultImageViewModel? DefaultImage { get; set; }

        public bool Instructable { get; set; } = true;
        public byte[] tStamp { get; set; }

        public bool NeedsRequiredDocs { get; set; }
        public bool HasRequiredDocs { get; set; }
        public bool HasUploadedDocs { get; set; }
        public List<RMSDueDocDetail>? RMSDueDocs { get; set; }

        public string? SharePointRecKey { get; set; }

        public int CostEstimatorId { get; set; }
    }
}
