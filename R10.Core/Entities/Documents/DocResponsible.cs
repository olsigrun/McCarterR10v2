using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Core.Entities.Documents
{    
    public class DocResponsible : DocResponsibleDetail
    {
        public DocDocument? DocDocument { get; set; }
    }

    public class DocResponsibleDetail : BaseEntity
    {
        [Key]
        public int RespId { get; set; }

        public int? DocId { get; set; }        

        public string? UserId { get; set; }

        public int? GroupId { get; set; }
    }
}
