using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureStatusViewModel
    {
        //INVENTOR CAN EDIT?
        //public bool CanEdit { get; set; }

        //REVIEWER CAN REVIEW?
        public bool CanReview { get; set; }

        //INVENTOR CAN SUBMIT?
        public bool CanSubmit { get; set; }

        //MODIFY CAN REVERT TO EDIT?
        //public bool CanRevertToEdit { get; set; }

        //SEND EMAIL
        public bool IsSendEmail { get; set; }

        //LOCK RECORD?
        public bool LockRecord { get; set; }
    }
}
