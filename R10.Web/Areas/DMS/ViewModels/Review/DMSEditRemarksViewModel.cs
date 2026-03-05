using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R9.Web.Areas.DMS.ViewModels
{
    public class DMSEditRemarksViewModel : DMSReviewPopupHeaderViewModel
    {
        public string Remarks { get; set; }

        [Column(TypeName = "timestamp")]
        [MaxLength(8)]
        [ConcurrencyCheck]
        public byte[] tStamp { get; set; }
    }
}
