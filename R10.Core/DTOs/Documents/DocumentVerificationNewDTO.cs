using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using Microsoft.EntityFrameworkCore;
namespace R10.Core.DTOs
{
    [Keyless]
    public class DocumentVerificationNewDTO
    {      
        public int? DocId { get; set; }

        public string? SystemType { get; set; }

        [Display(Name = "Document Name")]
        public string? DocName { get; set; } 
        
        public string? DocFileName { get; set; }

        public int? ParentId { get; set; }

        public string? CreatedBy { get; set; }
        
        [Display(Name = "Uploaded Date")]
        public DateTime? UploadedDate { get; set; }
        
        public string? CaseNumber { get; set; }

        [Display(Name = "Country")]
        public string? Country { get; set; }

        [Display(Name = "Sub Case")]
        public string? SubCase { get; set; } 
        
        public string? Responsible { get; set; }

        public string? Source { get; set; }

        public string? DriveItemId { get; set; }

        public string? DocLibrary { get; set; }
    }
}