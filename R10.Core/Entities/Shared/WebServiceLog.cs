using System;
using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities
{
    public class WebServiceLog
    {      
        [Key]
        public int LogId { get; set; }
        public string? LoginName { get; set; }
        public string? Method { get; set; }
        public DateTime? StartDate { get; set; }
        public DateTime? EndDate { get; set; }
        public DateTime? RunDate { get; set; }
        public int RecordCount { get; set; }
        public string? Status { get; set; }
        public string? FileName { get; set; }
    }
}