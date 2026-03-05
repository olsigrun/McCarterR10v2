using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.Shared.ViewModels.ReportScheduler
{
    public class RSHistoryViewModel
    {
        public int parentId { get; set; }

        public int LogId { get; set; }

        public string? ScheduleName { get; set; }

        public string? Frequency { get; set; }

        public string? Action { get; set; }

        [DisplayFormat(ApplyFormatInEditMode = true, DataFormatString = "{0:dd-MMM-yyyy hh:mm tt}")]
        public DateTime? StartTime { get; set; }

        [DisplayFormat(ApplyFormatInEditMode = true, DataFormatString = "{0:dd-MMM-yyyy hh:mm tt}")]
        public DateTime? EndTime { get; set; }

        public TimeSpan? ElapsedTime { get; set; }

        public string? RunResult { get; set; }

    }
}
