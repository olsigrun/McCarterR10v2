using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Entities.Patent
{
    public class PatDueDateWebSvc
    {
        [Key]
        public int EntityId { get; set; }

        public int LogId { get; set; }

        public int ParentId { get; set; }

        [StringLength(60)]
        public string? ActionDue { get; set; }

        public DateTime DueDate { get; set; }

        [StringLength(20)]
        public string? Indicator { get; set; }

        public DateTime? DateTaken { get; set; }

        [StringLength(5)]
        public string? Attorney { get; set; }

        public PatActionDueWebSvc? Action { get; set; }
    }
}
