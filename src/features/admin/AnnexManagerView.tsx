import React, { useState, useEffect } from 'react';
import {
  Building,
  Plus,
  Edit2,
  Trash2,
  Phone,
  Calendar,
  Users,
  MapPin,
  Search,
  CheckCircle,
  Save,
  X,
  UserCheck,
  Shield,
  Layers,
} from 'lucide-react';
import { ChurchAnexo } from '../../types';
import { churchService } from '../../services/church.service';
import { useAuth } from '../auth/context/AuthContext';

interface AnnexManagerViewProps {
  onToast?: (msg: string) => void;
  currentTheme?: 'light' | 'sepia' | 'dark';
}

export const AnnexManagerView: React.FC<AnnexManagerViewProps> = ({
  onToast,
  currentTheme = 'light',
}) => {
  const { activeChurchId, activeChurch } = useAuth();
  const [annexes, setAnnexes] = useState<ChurchAnexo[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingAnnex, setEditingAnnex] = useState<Partial<ChurchAnexo> | null>(null);

  const isDark = currentTheme === 'dark';
  const isSepia = currentTheme === 'sepia';

  useEffect(() => {
    loadAnnexes();
  }, [activeChurchId]);

  const loadAnnexes = async () => {
    try {
      const data = await churchService.getAnnexes(activeChurchId);
      setAnnexes(data);
    } catch {
      onToast?.('Error al cargar la lista de anexos');
    }
  };

  const handleOpenCreate = () => {
    setEditingAnnex({
      name: '',
      sedeId: 'sede_central',
      sedeName: 'Templo Principal - Sede Central',
      address: '',
      leaderInCharge: '',
      phone: '+56 9 ',
      meetingDays: 'Jueves 19:30 & Domingos 10:00',
      activeMembersCount: 30,
    });
    setIsModalOpen(true);
  };

  const handleOpenEdit = (annex: ChurchAnexo) => {
    setEditingAnnex({ ...annex });
    setIsModalOpen(true);
  };

  const handleDelete = async (id: string, name: string) => {
    if (!window.confirm(`¿Estás seguro de eliminar el anexo filial "${name}"?`)) return;
    await churchService.deleteAnnex(id);
    setAnnexes((prev) => prev.filter((a) => a.id !== id));
    onToast?.(`Anexo filial "${name}" eliminado.`);
  };

  const handleSaveAnnex = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingAnnex || !editingAnnex.name || !editingAnnex.address) {
      onToast?.('Por favor completa el nombre y la dirección del anexo.');
      return;
    }

    const saved = await churchService.saveAnnex(editingAnnex);
    setAnnexes((prev) => {
      const idx = prev.findIndex((a) => a.id === saved.id);
      if (idx >= 0) {
        const next = [...prev];
        next[idx] = saved;
        return next;
      }
      return [saved, ...prev];
    });

    setIsModalOpen(false);
    setEditingAnnex(null);
    onToast?.(`Anexo filial "${saved.name}" guardado exitosamente.`);
  };

  const filteredAnnexes = annexes.filter(
    (a) =>
      a.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
      a.address.toLowerCase().includes(searchQuery.toLowerCase()) ||
      a.leaderInCharge.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const cardBg = isDark
    ? 'bg-[#161922] border-white/10 text-white'
    : isSepia
    ? 'bg-[#FAF6EF] border-[#705335]/20 text-[#2D2319]'
    : 'bg-white border-[#002147]/15 text-[#1B1C19]';

  return (
    <div className="space-y-6 w-full">
      {/* Top Banner */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 p-5 rounded-2xl bg-gradient-to-r from-[#002147] to-[#0B2B68] text-white shadow-md">
        <div>
          <span className="text-[11px] uppercase tracking-wider text-[#FED65B] font-bold flex items-center gap-1.5 mb-1">
            <Building className="w-3.5 h-3.5" />
            Estructura Territorial • {activeChurch?.name}
          </span>
          <h2 className="text-xl font-bold font-serif">
            Gestión de Sedes y Anexos Filiales
          </h2>
          <p className="text-xs text-blue-100/80 mt-0.5">
            Crea sedes, define direcciones geográficas y designa pastores o líderes locales (<code className="text-[#FED65B]">annex_pastor_leader</code>).
          </p>
        </div>

        <button
          type="button"
          onClick={handleOpenCreate}
          className="px-4 py-2.5 rounded-xl bg-[#F47B20] hover:bg-[#FF882E] text-white text-xs font-bold shadow-md flex items-center gap-2 cursor-pointer transition-all flex-shrink-0"
        >
          <Plus className="w-4 h-4" />
          <span>Nuevo Anexo Filial</span>
        </button>
      </div>

      {/* Filter and Stats Bar */}
      <div className="flex flex-col sm:flex-row items-center justify-between gap-3">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 absolute left-3.5 top-3 text-slate-400" />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Buscar por anexo, pastor o dirección..."
            className="w-full pl-9 pr-4 py-2 rounded-xl border text-xs focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden bg-white dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
          />
        </div>

        <div className="flex items-center gap-2 text-xs text-slate-500 dark:text-slate-400 self-end sm:self-center">
          <span className="font-semibold text-slate-700 dark:text-slate-200">
            Total Anexos Activos:
          </span>
          <span className="px-2 py-0.5 rounded-md bg-[#002147]/10 dark:bg-white/10 font-bold text-[#002147] dark:text-[#FED65B]">
            {filteredAnnexes.length}
          </span>
        </div>
      </div>

      {/* Annex Cards Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {filteredAnnexes.map((annex) => (
          <div
            key={annex.id}
            className={`p-5 rounded-2xl border shadow-sm flex flex-col justify-between transition-all hover:shadow-md ${cardBg}`}
          >
            <div className="space-y-3">
              <div className="flex items-start justify-between gap-2">
                <div className="flex items-center gap-2">
                  <div className="w-9 h-9 rounded-xl bg-[#002147]/10 dark:bg-white/10 flex items-center justify-center text-[#002147] dark:text-[#FED65B] flex-shrink-0">
                    <Building className="w-5 h-5" />
                  </div>
                  <div>
                    <h3 className="text-sm font-bold leading-tight">{annex.name}</h3>
                    <span className="text-[10px] text-slate-400 uppercase tracking-wide">
                      {annex.sedeName || 'Sede Principal'}
                    </span>
                  </div>
                </div>

                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    onClick={() => handleOpenEdit(annex)}
                    className="p-1.5 rounded-lg hover:bg-slate-100 dark:hover:bg-white/10 text-slate-500 hover:text-[#F47B20] transition-colors cursor-pointer"
                    title="Editar anexo"
                  >
                    <Edit2 className="w-3.5 h-3.5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDelete(annex.id, annex.name)}
                    className="p-1.5 rounded-lg hover:bg-rose-50 dark:hover:bg-rose-950/40 text-slate-400 hover:text-rose-500 transition-colors cursor-pointer"
                    title="Eliminar anexo"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                </div>
              </div>

              <div className="space-y-2 text-xs text-slate-600 dark:text-slate-300 pt-1">
                <div className="flex items-start gap-2">
                  <MapPin className="w-4 h-4 text-[#F47B20] flex-shrink-0 mt-0.5" />
                  <span className="line-clamp-2">{annex.address}</span>
                </div>

                <div className="flex items-center gap-2">
                  <UserCheck className="w-4 h-4 text-emerald-500 flex-shrink-0" />
                  <span>
                    <strong>Pastor/Líder:</strong> {annex.leaderInCharge}
                  </span>
                </div>

                <div className="flex items-center gap-2">
                  <Phone className="w-4 h-4 text-sky-500 flex-shrink-0" />
                  <span>{annex.phone || 'Sin teléfono registrado'}</span>
                </div>

                <div className="flex items-center gap-2">
                  <Calendar className="w-4 h-4 text-amber-500 flex-shrink-0" />
                  <span className="truncate">{annex.meetingDays || 'Domingos 10:00'}</span>
                </div>
              </div>
            </div>

            <div className="mt-4 pt-3 border-t border-slate-200/60 dark:border-white/5 flex items-center justify-between text-xs">
              <span className="text-slate-500 dark:text-slate-400 flex items-center gap-1">
                <Users className="w-3.5 h-3.5" />
                {annex.activeMembersCount || 0} miembros activos
              </span>

              <span className="px-2 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-100 dark:bg-emerald-950/50 text-emerald-700 dark:text-emerald-300 border border-emerald-300 dark:border-emerald-800">
                Operativo
              </span>
            </div>
          </div>
        ))}
      </div>

      {/* Modal: Create/Edit Annex */}
      {isModalOpen && editingAnnex && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs">
          <div
            className={`w-full max-w-lg rounded-2xl overflow-hidden shadow-2xl border ${cardBg}`}
          >
            <div className="flex items-center justify-between p-5 bg-[#002147] text-white">
              <div className="flex items-center gap-2">
                <Building className="w-5 h-5 text-[#FED65B]" />
                <h3 className="text-base font-bold font-serif">
                  {editingAnnex.id ? 'Editar Anexo Filial' : 'Nuevo Anexo Filial'}
                </h3>
              </div>
              <button
                onClick={() => setIsModalOpen(false)}
                className="p-1.5 rounded-full hover:bg-white/10 text-white"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleSaveAnnex} className="p-5 space-y-4 text-xs">
              <div>
                <label className="block font-semibold mb-1">Nombre del Anexo Filial *</label>
                <input
                  type="text"
                  required
                  value={editingAnnex.name || ''}
                  onChange={(e) => setEditingAnnex({ ...editingAnnex, name: e.target.value })}
                  placeholder="ej. Anexo Sector San Pedro"
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div>
                <label className="block font-semibold mb-1">Dirección Física Completa *</label>
                <input
                  type="text"
                  required
                  value={editingAnnex.address || ''}
                  onChange={(e) => setEditingAnnex({ ...editingAnnex, address: e.target.value })}
                  placeholder="ej. Calle San Pedro 55, Recoleta Norte"
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-semibold mb-1">Pastor / Encargado Asignado *</label>
                  <input
                    type="text"
                    required
                    value={editingAnnex.leaderInCharge || ''}
                    onChange={(e) =>
                      setEditingAnnex({ ...editingAnnex, leaderInCharge: e.target.value })
                    }
                    placeholder="ej. Pastor Gabriel Morales"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>

                <div>
                  <label className="block font-semibold mb-1">Teléfono / Contacto</label>
                  <input
                    type="text"
                    value={editingAnnex.phone || ''}
                    onChange={(e) => setEditingAnnex({ ...editingAnnex, phone: e.target.value })}
                    placeholder="+56 9 8765 4321"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-semibold mb-1">Días y Horarios de Cultos</label>
                  <input
                    type="text"
                    value={editingAnnex.meetingDays || ''}
                    onChange={(e) =>
                      setEditingAnnex({ ...editingAnnex, meetingDays: e.target.value })
                    }
                    placeholder="Jueves 19:30 & Domingos 10:00"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>

                <div>
                  <label className="block font-semibold mb-1">Miembros Estimados</label>
                  <input
                    type="number"
                    value={editingAnnex.activeMembersCount || 0}
                    onChange={(e) =>
                      setEditingAnnex({
                        ...editingAnnex,
                        activeMembersCount: parseInt(e.target.value, 10) || 0,
                      })
                    }
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
              </div>

              <div className="pt-3 border-t border-slate-200 dark:border-white/10 flex items-center justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setIsModalOpen(false)}
                  className="px-4 py-2 rounded-xl border text-xs font-semibold cursor-pointer"
                >
                  Cancelar
                </button>
                <button
                  type="submit"
                  className="px-5 py-2 rounded-xl bg-[#F47B20] text-white font-bold text-xs shadow-md hover:bg-[#FF882E] cursor-pointer flex items-center gap-1.5"
                >
                  <Save className="w-3.5 h-3.5" />
                  <span>Guardar Anexo</span>
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
