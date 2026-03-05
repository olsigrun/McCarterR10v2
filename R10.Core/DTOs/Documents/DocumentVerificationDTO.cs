using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using Microsoft.EntityFrameworkCore;

namespace R10.Core.DTOs
{
    [Keyless]
    public class DocumentVerificationDTO
    {
        public int? VerifyId { get; set; }
        public int? ActionTypeID { get; set; }

        public int? DocId { get; set; }

        public string? System { get; set; }

        [Display(Name = "Document Name")]
        public string? DocName { get; set; }

        public string? DocFileName { get; set; }

        public int? ParentId { get; set; }

        [Display(Name = "Uploaded Date")]
        public DateTime? UploadedDate { get; set; }

        [Display(Name = "Action Type")]
        public string? ActionType { get; set; }

        public string? CaseNumber { get; set; }

        [Display(Name = "Country")]
        public string? Country { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; }

        [Display(Name = "Case Type")]
        public string? CaseType { get; set; }

        [Display(Name = "Title")]
        public string? Title { get; set; }

        [Display(Name = "Application No.")]
        public string? AppNumber { get; set; }

        [Display(Name = "Filing Date")]
        public DateTime? FilDate { get; set; }

        [Display(Name = "Status")]
        public string? Status { get; set; }

        public string? Attorneys { get; set; }

        public string? Responsible { get; set; }

        public string? DriveItemId { get; set; }

        public string? DocLibrary { get; set; }
    }    
}
