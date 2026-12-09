import React, { useState, useEffect } from 'react';
import {
  Flame,
  Plus,
  Edit2,
  Trash2,
  Users,
  MapPin,
  Calendar,
  Clock,
  Search,
  CheckCircle2,
  UserCheck,
  Save,
  X,
  ClipboardList,
  Home,
  Tag,
} from 'lucide-react';
import { ChurchCelula } from '../../types';
import { churchService } from '../../services/church.service';
import { useAuth } from '../auth/context/AuthContext';

interface CellManagerViewProps {
  onToast?: (msg: string) => void;
  currentTheme?: 'light' | 'sepia' | 'dark';
}

export const CellManagerView: React.FC<CellManagerViewProps> = ({
  onToast,
  currentTheme = 'light',
}) => {
  const { activeChurchId, activeChurch } = useAuth();
  const [cells, setCells] = useState<ChurchCelula[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedAudience, setSelectedAudience] = useState<string>('all');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [isAttendanceModalOpen, setIsAttendanceModalOpen] = useState(false);
  const [activeCellForAttendance, setActiveCellForAttendance] = useState<ChurchCelula | null>(null);
  const [attendanceCount, setAttendanceCount] = useState<number>(10);
  const [attendanceNote, setAttendanceNote] = useState<string>('');
  const [editingCell, setEditingCell] = useState<Partial<ChurchCelula> | null>(null);

  const isDark = currentTheme === 'dark';
  const isSepia = currentTheme === 'sepia';

  useEffect(() => {
    loadCells();
  }, [activeChurchId]);

  const loadCells = async () => {
    try {
      const data = await churchService.getCells(activeChurchId);
      setCells(data);
    } catch {
      onToast?.('Error al cargar células de la iglesia');
    }
  };

  const handleOpenCreate = () => {
    setEditingCell({
      code: `CEL-${Math.floor(100 + Math.random() * 900)}`,
      name: '',
      leaderName: '',
      hostName: '',
      address: '',
      neighborhood: 'Sector Centro',
      dayOfWeek: 'Miércoles',
      meetingTime: '20:00',
      membersCount: 8,
      targetAudience: 'Familias',
      status: 'active',
      sedeId: 'sede_central',
      sedeName: 'Templo Principal',
    });
    setIsModalOpen(true);
  };

  const handleOpenEdit = (cell: ChurchCelula) => {
    setEditingCell({ ...cell });
    setIsModalOpen(true);
  };

  const handleDelete = async (id: string, name: string) => {
    if (!window.confirm(`¿Estás seguro de archivar la célula "${name}"?`)) return;
    await churchService.deleteCell(id);
    setCells((prev) => prev.filter((c) => c.id !== id));
    onToast?.(`Célula "${name}" archivada.`);
  };

  const handleSaveCell = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingCell || !editingCell.name || !editingCell.leaderName) {
      onToast?.('Por favor completa el nombre de la célula y el líder asignado.');
      return;
    }

    const saved = await churchService.saveCell(editingCell);
    setCells((prev) => {
      const idx = prev.findIndex((c) => c.id === saved.id);
      if (idx >= 0) {
        const next = [...prev];
        next[idx] = saved;
        return next;
      }
      return [saved, ...prev];
    });

    setIsModalOpen(false);
    setEditingCell(null);
    onToast?.(`Célula "${saved.name}" guardada con éxito.`);
  };

  const handleOpenAttendance = (cell: ChurchCelula) => {
    setActiveCellForAttendance(cell);
    setAttendanceCount(cell.membersCount || 10);
    setAttendanceNote('');
    setIsAttendanceModalOpen(true);
  };

  const handleSaveAttendance = () => {
    if (!activeCellForAttendance) return;
    setCells((prev) =>
      prev.map((c) =>
        c.id === activeCellForAttendance.id
          ? { ...c, membersCount: attendanceCount }
          : c
      )
    );
    onToast?.(
      `Asistencia registrada: ${attendanceCount} personas en "${activeCellForAttendance.name}".`
    );
    setIsAttendanceModalOpen(false);
    setActiveCellForAttendance(null);
  };

  const filteredCells = cells.filter((c) => {
    const matchesSearch =
      c.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
      c.leaderName.toLowerCase().includes(searchQuery.toLowerCase()) ||
      c.code.toLowerCase().includes(searchQuery.toLowerCase()) ||
      c.address.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesAudience = selectedAudience === 'all' || c.targetAudience === selectedAudience;
    return matchesSearch && matchesAudience;
  });

  const totalMembers = cells.reduce((acc, c) => acc + (c.membersCount || 0), 0);

  const cardBg = isDark
    ? 'bg-[#161922] border-white/10 text-white'
    : isSepia
    ? 'bg-[#FAF6EF] border-[#705335]/20 text-[#2D2319]'
    : 'bg-white border-[#002147]/15 text-[#1B1C19]';

  return (
    <div className="space-y-6 w-full">
      {/* Top Banner */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 p-5 rounded-2xl bg-gradient-to-r from-[#047857] via-[#059669] to-[#0D9488] text-white shadow-md">
        <div>
          <span className="text-[11px] uppercase tracking-wider text-[#FED65B] font-bold flex items-center gap-1.5 mb-1">
            <Flame className="w-3.5 h-3.5" />
            Red Celular en Hogares • {activeChurch?.name}
          </span>
          <h2 className="text-xl font-bold font-serif">
            Gestión de Células & Grupos Pequeños
          </h2>
          <p className="text-xs text-emerald-100/90 mt-0.5">
            Coordina grupos en hogares, asigna líderes celulares (<code className="text-[#FED65B]">cell_leader</code>), horarios y controla la asistencia semanal.
          </p>
        </div>

        <button
          type="button"
          onClick={handleOpenCreate}
          className="px-4 py-2.5 rounded-xl bg-[#F47B20] hover:bg-[#FF882E] text-white text-xs font-bold shadow-md flex items-center gap-2 cursor-pointer transition-all flex-shrink-0"
        >
          <Plus className="w-4 h-4" />
          <span>Nueva Célula</span>
        </button>
      </div>

      {/* KPI Stats */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
        <div className={`p-4 rounded-2xl border ${cardBg}`}>
          <p className="text-[11px] text-slate-400 font-medium">Células Activas</p>
          <p className="text-2xl font-bold text-emerald-600 dark:text-emerald-400 mt-1">
            {cells.length}
          </p>
        </div>
        <div className={`p-4 rounded-2xl border ${cardBg}`}>
          <p className="text-[11px] text-slate-400 font-medium">Discípulos en Células</p>
          <p className="text-2xl font-bold text-[#F47B20] mt-1">{totalMembers}</p>
        </div>
        <div className={`p-4 rounded-2xl border ${cardBg}`}>
          <p className="text-[11px] text-slate-400 font-medium">Promedio por Célula</p>
          <p className="text-2xl font-bold text-[#00A3E0] mt-1">
            {cells.length ? Math.round(totalMembers / cells.length) : 0} pers.
          </p>
        </div>
        <div className={`p-4 rounded-2xl border ${cardBg}`}>
          <p className="text-[11px] text-slate-400 font-medium">Líderes Activos</p>
          <p className="text-2xl font-bold text-purple-600 dark:text-purple-400 mt-1">
            {new Set(cells.map((c) => c.leaderName)).size}
          </p>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col sm:flex-row items-center justify-between gap-3">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 absolute left-3.5 top-3 text-slate-400" />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Buscar por código, líder o calle..."
            className="w-full pl-9 pr-4 py-2 rounded-xl border text-xs focus:ring-2 focus:ring-[#059669] focus:outline-hidden bg-white dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
          />
        </div>

        {/* Audience Pill Filter */}
        <div className="flex flex-wrap gap-1.5 self-start sm:self-center">
          {['all', 'Familias', 'Jóvenes', 'Mujeres', 'Varones', 'Mixto'].map((aud) => (
            <button
              key={aud}
              type="button"
              onClick={() => setSelectedAudience(aud)}
              className={`px-3 py-1 rounded-lg text-xs font-semibold cursor-pointer transition-all ${
                selectedAudience === aud
                  ? 'bg-[#059669] text-white shadow-xs'
                  : 'bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-slate-300 hover:bg-slate-200'
              }`}
            >
              {aud === 'all' ? 'Todas' : aud}
            </button>
          ))}
        </div>
      </div>

      {/* Cells Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {filteredCells.map((cell) => (
          <div
            key={cell.id}
            className={`p-5 rounded-2xl border shadow-sm flex flex-col justify-between transition-all hover:shadow-md ${cardBg}`}
          >
            <div className="space-y-3">
              <div className="flex items-start justify-between gap-2">
                <div>
                  <div className="flex items-center gap-1.5 mb-1">
                    <span className="px-2 py-0.5 rounded-md text-[10px] font-bold bg-[#047857]/10 dark:bg-[#34D399]/20 text-[#047857] dark:text-[#34D399] border border-[#34D399]/30">
                      {cell.code}
                    </span>
                    <span className="text-[11px] font-semibold text-slate-400">
                      {cell.targetAudience}
                    </span>
                  </div>
                  <h3 className="text-sm font-bold leading-tight">{cell.name}</h3>
                </div>

                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    onClick={() => handleOpenAttendance(cell)}
                    className="p-1.5 rounded-lg hover:bg-emerald-50 dark:hover:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 transition-colors cursor-pointer"
                    title="Registrar asistencia"
                  >
                    <ClipboardList className="w-4 h-4" />
                  </button>
                  <button
                    type="button"
                    onClick={() => handleOpenEdit(cell)}
                    className="p-1.5 rounded-lg hover:bg-slate-100 dark:hover:bg-white/10 text-slate-500 hover:text-[#059669] transition-colors cursor-pointer"
                    title="Editar célula"
                  >
                    <Edit2 className="w-3.5 h-3.5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDelete(cell.id, cell.name)}
                    className="p-1.5 rounded-lg hover:bg-rose-50 dark:hover:bg-rose-950/40 text-slate-400 hover:text-rose-500 transition-colors cursor-pointer"
                    title="Eliminar célula"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                </div>
              </div>

              <div className="space-y-1.5 text-xs text-slate-600 dark:text-slate-300 pt-1">
                <div className="flex items-center gap-2">
                  <UserCheck className="w-4 h-4 text-emerald-500 flex-shrink-0" />
                  <span>
                    <strong>Líder:</strong> {cell.leaderName}
                  </span>
                </div>

                <div className="flex items-center gap-2">
                  <Home className="w-4 h-4 text-sky-500 flex-shrink-0" />
                  <span>
                    <strong>Hogar Anfitrión:</strong> {cell.hostName}
                  </span>
                </div>

                <div className="flex items-start gap-2">
                  <MapPin className="w-4 h-4 text-[#F47B20] flex-shrink-0 mt-0.5" />
                  <span className="line-clamp-2">
                    {cell.address} ({cell.neighborhood})
                  </span>
                </div>

                <div className="flex items-center gap-2">
                  <Clock className="w-4 h-4 text-amber-500 flex-shrink-0" />
                  <span>
                    {cell.dayOfWeek} a las {cell.meetingTime} hrs
                  </span>
                </div>
              </div>
            </div>

            <div className="mt-4 pt-3 border-t border-slate-200/60 dark:border-white/5 flex items-center justify-between text-xs">
              <span className="text-slate-500 dark:text-slate-400 flex items-center gap-1 font-semibold">
                <Users className="w-3.5 h-3.5 text-emerald-500" />
                {cell.membersCount} asistentes
              </span>

              <button
                type="button"
                onClick={() => handleOpenAttendance(cell)}
                className="px-2.5 py-1 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 hover:bg-emerald-100 text-emerald-700 dark:text-emerald-300 font-bold text-[11px] border border-emerald-300 dark:border-emerald-800 cursor-pointer flex items-center gap-1"
              >
                <ClipboardList className="w-3 h-3" />
                <span>Asistencia</span>
              </button>
            </div>
          </div>
        ))}
      </div>

      {/* Modal: Create/Edit Cell */}
      {isModalOpen && editingCell && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs">
          <div
            className={`w-full max-w-lg rounded-2xl overflow-hidden shadow-2xl border ${cardBg}`}
          >
            <div className="flex items-center justify-between p-5 bg-[#047857] text-white">
              <div className="flex items-center gap-2">
                <Flame className="w-5 h-5 text-[#FED65B]" />
                <h3 className="text-base font-bold font-serif">
                  {editingCell.id ? 'Editar Célula en Hogar' : 'Nueva Célula de Comunión'}
                </h3>
              </div>
              <button
                onClick={() => setIsModalOpen(false)}
                className="p-1.5 rounded-full hover:bg-white/10 text-white"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleSaveCell} className="p-5 space-y-4 text-xs">
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div className="sm:col-span-1">
                  <label className="block font-semibold mb-1">Código Célula *</label>
                  <input
                    type="text"
                    required
                    value={editingCell.code || ''}
                    onChange={(e) => setEditingCell({ ...editingCell, code: e.target.value })}
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
                <div className="sm:col-span-2">
                  <label className="block font-semibold mb-1">Nombre de la Célula *</label>
                  <input
                    type="text"
                    required
                    value={editingCell.name || ''}
                    onChange={(e) => setEditingCell({ ...editingCell, name: e.target.value })}
                    placeholder="ej. Célula Betel - Familias en Victoria"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-semibold mb-1">Líder Celular Asignado *</label>
                  <input
                    type="text"
                    required
                    value={editingCell.leaderName || ''}
                    onChange={(e) =>
                      setEditingCell({ ...editingCell, leaderName: e.target.value })
                    }
                    placeholder="ej. Roberto Carrizo"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
                <div>
                  <label className="block font-semibold mb-1">Hogar Anfitrión *</label>
                  <input
                    type="text"
                    required
                    value={editingCell.hostName || ''}
                    onChange={(e) =>
                      setEditingCell({ ...editingCell, hostName: e.target.value })
                    }
                    placeholder="ej. Familia Carrizo Gómez"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
              </div>

              <div>
                <label className="block font-semibold mb-1">Dirección del Hogar y Sector *</label>
                <input
                  type="text"
                  required
                  value={editingCell.address || ''}
                  onChange={(e) => setEditingCell({ ...editingCell, address: e.target.value })}
                  placeholder="ej. Pasaje de la Fe 340, Depto 4"
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div>
                  <label className="block font-semibold mb-1">Día de Reunión</label>
                  <select
                    value={editingCell.dayOfWeek || 'Miércoles'}
                    onChange={(e: any) =>
                      setEditingCell({ ...editingCell, dayOfWeek: e.target.value })
                    }
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  >
                    {['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'].map(
                      (d) => (
                        <option key={d} value={d}>
                          {d}
                        </option>
                      )
                    )}
                  </select>
                </div>

                <div>
                  <label className="block font-semibold mb-1">Horario</label>
                  <input
                    type="text"
                    value={editingCell.meetingTime || '20:00'}
                    onChange={(e) =>
                      setEditingCell({ ...editingCell, meetingTime: e.target.value })
                    }
                    placeholder="20:00"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>

                <div>
                  <label className="block font-semibold mb-1">Público Enfoque</label>
                  <select
                    value={editingCell.targetAudience || 'Familias'}
                    onChange={(e: any) =>
                      setEditingCell({ ...editingCell, targetAudience: e.target.value })
                    }
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  >
                    {['Familias', 'Jóvenes', 'Mujeres', 'Varones', 'Mixto'].map((a) => (
                      <option key={a} value={a}>
                        {a}
                      </option>
                    ))}
                  </select>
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
                  className="px-5 py-2 rounded-xl bg-[#047857] text-white font-bold text-xs shadow-md hover:bg-[#059669] cursor-pointer flex items-center gap-1.5"
                >
                  <Save className="w-3.5 h-3.5" />
                  <span>Guardar Célula</span>
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Modal: Weekly Attendance Tracker */}
      {isAttendanceModalOpen && activeCellForAttendance && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs">
          <div
            className={`w-full max-w-md rounded-2xl overflow-hidden shadow-2xl border ${cardBg}`}
          >
            <div className="flex items-center justify-between p-5 bg-[#059669] text-white">
              <div className="flex items-center gap-2">
                <ClipboardList className="w-5 h-5 text-[#FED65B]" />
                <div>
                  <h3 className="text-sm font-bold">Control Semanal de Asistencia</h3>
                  <p className="text-[11px] text-emerald-100">{activeCellForAttendance.name}</p>
                </div>
              </div>
              <button
                onClick={() => setIsAttendanceModalOpen(false)}
                className="p-1.5 rounded-full hover:bg-white/10 text-white"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="p-6 space-y-4 text-xs">
              <div className="text-center space-y-2">
                <label className="text-xs font-bold text-slate-600 dark:text-slate-300">
                  Número de Asistentes en la Reunión:
                </label>
                <div className="flex items-center justify-center gap-4">
                  <button
                    type="button"
                    onClick={() => setAttendanceCount((prev) => Math.max(0, prev - 1))}
                    className="w-10 h-10 rounded-xl bg-slate-100 dark:bg-white/10 font-bold text-lg hover:bg-slate-200 cursor-pointer"
                  >
                    -
                  </button>
                  <span className="text-3xl font-extrabold text-[#059669] w-16 text-center">
                    {attendanceCount}
                  </span>
                  <button
                    type="button"
                    onClick={() => setAttendanceCount((prev) => prev + 1)}
                    className="w-10 h-10 rounded-xl bg-slate-100 dark:bg-white/10 font-bold text-lg hover:bg-slate-200 cursor-pointer"
                  >
                    +
                  </button>
                </div>
              </div>

              <div>
                <label className="block font-semibold mb-1">Notas Pastorales / Peticiones de Oración</label>
                <textarea
                  rows={3}
                  value={attendanceNote}
                  onChange={(e) => setAttendanceNote(e.target.value)}
                  placeholder="ej. Tuvimos 2 visitas nuevas. Orar por la salud del hermano Carlos..."
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div className="pt-2 flex items-center justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setIsAttendanceModalOpen(false)}
                  className="px-4 py-2 rounded-xl border text-xs font-semibold cursor-pointer"
                >
                  Cancelar
                </button>
                <button
                  type="button"
                  onClick={handleSaveAttendance}
                  className="px-5 py-2 rounded-xl bg-[#059669] text-white font-bold text-xs shadow-md hover:bg-[#047857] cursor-pointer flex items-center gap-1.5"
                >
                  <CheckCircle2 className="w-3.5 h-3.5" />
                  <span>Guardar Asistencia</span>
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
