using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text;

namespace R10.Core.Entities
{
    public class AddLog
    {
        [Key]
        public int AddLogId { get; set; }
                
        public string? SystemType { get; set; }

        public string? DataKey { get; set; }

        public int? DataKeyValue { get; set; }

        public string? AddedBy { get; set; }

        public DateTime? DateAdded { get; set; }

        public string? Record { get; set; }
    }
}
