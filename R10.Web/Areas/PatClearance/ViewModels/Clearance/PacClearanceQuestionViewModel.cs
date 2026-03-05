using R10.Core.Entities.PatClearance;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.PatClearance.ViewModels
{
    public class PacQuestionViewModel : PacQuestionDetail
    {
        public bool CanEdit { get; set; }
        public string QuestionGuide { get; set; }

        public string AnswerType { get; set; }

        public bool RequiredOnSubmission { get; set; }

        public string? Placeholder { get; set; }
    }

    public class PacQuestionTabViewModel
    {
        public string GroupName { get; set; }
        public string TabLabel { get; set; }
        public int GroupId { get; set; }
    }

    public class PacQuestionGridOptions
    {
        public int PacId { get; set; }
        public int GroupId { get; set; }
        public string GroupName { get; set; }
    }
}
