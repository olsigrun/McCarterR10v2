using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Entities.Patent
{
    public class PatActionDueWebSvc
    {
        [Key]
        public int EntityId { get; set; }

        public int LogId { get; set; }

        [StringLength(25)]
        public string? CaseNumber { get; set; }

        [StringLength(5)]
        public string? Country { get; set; }

        [StringLength(8)]
        public string? SubCase { get; set; }

        [StringLength(60)]
        public string? ActionType { get; set; }

        public DateTime BaseDate { get; set; }

        public DateTime? ResponseDate { get; set; }

        [StringLength(5)]
        public string? Attorney { get; set; }

        public List<PatDueDateWebSvc>? DueDates { get; set; }
    }
}
