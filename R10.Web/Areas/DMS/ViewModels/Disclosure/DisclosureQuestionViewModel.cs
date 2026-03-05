using R10.Core.Entities.DMS;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureQuestionViewModel : DMSQuestionDetail
    {
        public bool CanEdit { get; set; }

        public string QuestionGuide { get; set; }

        public string AnswerType { get; set; }

        public bool RequiredOnSubmission { get; set; }

        public string? Placeholder { get; set; }
    }

    public class DMSQuestionTabViewModel
    {
        public string GroupName { get; set; }
        public string TabLabel { get; set; }
        public int GroupId { get; set; }
    }

    public class DMSQuestionGridOptions
    {
        public int DMSId { get; set; }
        public int GroupId { get; set; }
        public string GroupName { get; set; }
    }

}
