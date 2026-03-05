using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.Entities.DMS
{
    public class DMSQuestionGroup : BaseEntity
    {
        [Key]
        public int GroupId { get; set; }

        [Display(Name = "Group Name")]
        public string? GroupName { get; set; }

        [Display(Name = "Tab Order")]
        public int OrderOfEntry { get; set; }

        public List<DMSQuestionGuide>? DMSQuestionGuides { get; set; }
    }
}
