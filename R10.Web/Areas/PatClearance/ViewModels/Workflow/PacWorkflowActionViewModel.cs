using R10.Core.Entities.PatClearance;
using R10.Core.Entities;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacWorkflowActionViewModel : BaseEntity
    {
        [Key]
        public int ActId { get; set; }

        public int WrkId { get; set; }

        [Required]
        public int ActionTypeId { get; set; }

        [Required]
        public int ActionValueId { get; set; }

        public int OrderOfEntry { get; set; }

        public bool Preview { get; set; }

        [NotMapped]
        public byte[] ParentTStamp { get; set; }

        [Required, Display(Name = "Action Type")]
        public string ActionType { get; set; }

        [Required, Display(Name = "Action Value")]
        public string ActionValue { get; set; }
    }
}
