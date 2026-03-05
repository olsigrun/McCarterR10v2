using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using R10.Web.Areas.Shared.ViewModels;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterAttorneyViewModel : BaseEntity // GMMatterAttorney
    {
        public int AttID { get; set; }

        public int MatId { get; set; }

        public int AttorneyID { get; set; }

        public int OrderOfEntry { get; set; }

        //public GMMatter GMMatter { get; set; }
        [UIHint("Attorney")]
        [Display(Name = "Attorney")]
        public AttorneyListViewModel Attorney { get; set; }

        //public string AttorneyCode { get; set; }
        //public string AttorneyName { get; set; }

        public bool ReadOnly { get; set; }
    }
}
