using R10.Core.Entities.Clearance;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class TmcQuestionViewModel : TmcQuestionDetail
    {
        public bool CanEdit { get; set; }
        public string QuestionGuide { get; set; }

        public string AnswerType { get; set; }

        public bool RequiredOnSubmission { get; set; }

        public string? Placeholder { get; set; }
    }

    public class TmcQuestionTabViewModel
    {
        public string GroupName { get; set; }
        public string TabLabel { get; set; }
        public int GroupId { get; set; }
    }

    public class TmcQuestionGridOptions
    {
        public int TmcId { get; set; }
        public int GroupId { get; set; }
        public string GroupName { get; set; }
    }
}
