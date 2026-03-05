using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class ClearanceListItemViewModel : BaseEntity
    {
        public int ListId { get; set; }

        public int TmcId { get; set; }

        [Required, StringLength(255)]
        public string ListItem { get; set; }

        public string ItemStatus { get; set; }

        public DateTime? StartDate { get; set; }

        public DateTime? EndDate { get; set; }

        [StringLength(15)]
        public string Initial { get; set; }

        public int OrderOfEntry { get; set; }
    }
}
