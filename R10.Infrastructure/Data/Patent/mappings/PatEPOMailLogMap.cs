using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities.Patent;

namespace R10.Infrastructure.Data.Patent.mappings
{
    public class PatEPOMailLogMap : IEntityTypeConfiguration<PatEPOMailLog>
    {
        public void Configure(EntityTypeBuilder<PatEPOMailLog> builder)
        {

            builder.ToTable("tblPatEPOMailLog");
            builder.Property(s => s.EntityId).ValueGeneratedOnAdd();
            builder.Property(m => m.EntityId).UseIdentityColumn();
        }
    }
}