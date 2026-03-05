using Microsoft.EntityFrameworkCore;
using R10.Core.Entities;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Core.DTOs
{    
    [Keyless]
    public class DocumentResponsibleDTO
    {
        public int? SPFileId { get; set; }
        public int? DocId { get; set;}
        public string? UserId { get; set;}
        public string? GroupId { get; set; }
    }
}
