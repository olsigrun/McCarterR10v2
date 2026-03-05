using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace R10.Core.Entities.Patent
{
    public class PatEPODocumentMap : BaseEntity
    {
        [Key]
        public int MapId { get; set; }

        [Required, Display(Name = "Map Name")]
        public string? MapName { get; set; }

        [Required, Display(Name = "Order Of Entry")]
        public int OrderOfEntry { get; set; }

        [Required, Display(Name = "File Name")]
        public string? FileName { get; set; }

        [Display(Name = "Enabled?")]
        public bool Enabled { get; set; } = true;

        /// <summary>
        /// If multiple mappings/combinations apply to a single batch of downloaded documents,
        /// stop processing succeeding mappings/combinations once first converted document is completed
        /// </summary>
        [Display(Name = "Stop Processing More Combinations?")]
        public bool StopProcessing { get; set; } = true;

        public List<PatEPODocumentMapGuide>? MapGuides { get; set; }
    }
}
