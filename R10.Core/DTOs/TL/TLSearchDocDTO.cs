using System.ComponentModel.DataAnnotations;
using Microsoft.EntityFrameworkCore;

namespace R10.Core.DTOs
{
    [Keyless]
    public class TLSearchDocDTO
    {
        public int TLTmkId { get; set; }

        [Display(Name = "Mail Room Date")]
        public DateTime? MailDate { get; set; }

        [Display(Name = "Description")]
        public string? Description { get; set; }
        public string? Target { get; set; }

        [Display(Name = "Filename")]
        public string? Filename { get; set; }
        
        public string? DocName { get; set; }
        public string? CaseNumber { get; set; }
        public string? Country { get; set; }
        public string? SubCase { get; set; }

    }
}
